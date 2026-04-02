import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:ideal_store/features/home/home_page.dart';
import 'package:ideal_store/main.dart';
import 'package:ideal_store/utils/navigator.dart';
import 'package:manager_client/manager_client.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';
import 'package:yaru/theme.dart';

export 'package:flutter/material.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Sets up a global client object that can be used to talk to the server from
/// anywhere in our app. The client is generated from your server code
/// and is set up to connect to a Serverpod running on a local server on
/// the default port. You will need to modify this to connect to staging or
/// production servers.
/// In a larger app, you may want to use the dependency injection of your choice
/// instead of using a global client object. This is just a simple example.

class AppConfig {
  final String? apiUrl;

  AppConfig({
    required this.apiUrl,
  });

  static Future<AppConfig> loadConfig() async {
    final config = await _loadJsonConfig();
    final String? apiUrl = config['apiUrl'];

    return AppConfig(apiUrl: apiUrl);
  }

  static Future<Map<String, dynamic>> _loadJsonConfig() async {
    final data = await rootBundle.loadString(
      'assets/config.json',
    );

    return jsonDecode(data);
  }
}

late final Client client;

const discoveryPort = 65300;
const discoveryTimeout = Duration(seconds: 5);
const maxDiscoveryRetries = 3;
const connectionCheckInterval = Duration(seconds: 30);
const serverAnnouncementTimeout = Duration(seconds: 15);

class ConnectionMonitor {
  String? _currentServerUrl;
  RawDatagramSocket? _listenerSocket;
  Timer? _connectionCheckTimer;
  DateTime? _lastServerContact;
  final Function(String) onServerUrlChanged;
  bool _isMonitoring = false;

  ConnectionMonitor({required this.onServerUrlChanged});

  String? get currentServerUrl => _currentServerUrl;
  bool get isConnected =>
      _lastServerContact != null &&
      DateTime.now().difference(_lastServerContact!) <
          serverAnnouncementTimeout;

  Future<void> startMonitoring(String initialUrl) async {
    _currentServerUrl = initialUrl;
    _lastServerContact = DateTime.now();
    _isMonitoring = true;

    // Start listening for server announcements
    await _startAnnouncementListener();

    // Periodic connection health check
    _connectionCheckTimer = Timer.periodic(connectionCheckInterval, (_) {
      _checkConnectionHealth();
    });

    print('[ConnectionMonitor] Started monitoring server connection');
  }

  Future<void> _startAnnouncementListener() async {
    try {
      _listenerSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        discoveryPort,
      );
      _listenerSocket!.broadcastEnabled = true;

      _listenerSocket!.listen((event) {
        if (event != RawSocketEvent.read) return;

        final d = _listenerSocket?.receive();
        if (d == null) return;

        try {
          final msg = utf8.decode(d.data);

          // Handle server announcements
          if (msg.startsWith('SERVER_ANNOUNCE:')) {
            final parts = msg.split(':');
            if (parts.length >= 3) {
              final ip = parts[1];
              final port = parts[2];
              final newUrl = 'http://$ip:$port/';

              _lastServerContact = DateTime.now();

              if (_currentServerUrl != newUrl) {
                print(
                    '[ConnectionMonitor] Server URL changed: $_currentServerUrl -> $newUrl');
                _currentServerUrl = newUrl;
                onServerUrlChanged(newUrl);
              } else {
                print(
                    '[ConnectionMonitor] Server heartbeat received from $newUrl');
              }
            }
          }
        } catch (e) {
          print('[ConnectionMonitor] Error processing announcement: $e');
        }
      });
    } catch (e) {
      print('[ConnectionMonitor] Error starting announcement listener: $e');
    }
  }

  Future<void> _checkConnectionHealth() async {
    if (!_isMonitoring) return;

    final timeSinceLastContact = _lastServerContact != null
        ? DateTime.now().difference(_lastServerContact!)
        : null;

    if (timeSinceLastContact == null ||
        timeSinceLastContact > serverAnnouncementTimeout) {
      print(
          '[ConnectionMonitor] Server connection lost. Attempting rediscovery...');
      await _attemptReconnect();
    }
  }

  Future<void> _attemptReconnect() async {
    final discoveryResponse = await discoverServerUdp();
    final newUrl = _parseServerUrl(discoveryResponse);

    if (newUrl != null) {
      print('[ConnectionMonitor] Server rediscovered at: $newUrl');
      _currentServerUrl = newUrl;
      _lastServerContact = DateTime.now();
      onServerUrlChanged(newUrl);
    } else {
      print('[ConnectionMonitor] Failed to rediscover server');
    }
  }

  void stop() {
    _isMonitoring = false;
    _connectionCheckTimer?.cancel();
    _listenerSocket?.close();
    print('[ConnectionMonitor] Stopped monitoring');
  }
}

ConnectionMonitor? _connectionMonitor;

Future<String?> discoverServerUdp() async {
  // Try discovery multiple times with increasing timeouts
  for (int attempt = 1; attempt <= maxDiscoveryRetries; attempt++) {
    print('Discovery attempt $attempt/$maxDiscoveryRetries...');

    final result = await _attemptDiscovery();
    if (result != null) {
      return result;
    }

    if (attempt < maxDiscoveryRetries) {
      // Wait before retrying
      await Future.delayed(Duration(milliseconds: 500 * attempt));
    }
  }

  print('Discovery failed after $maxDiscoveryRetries attempts');
  return null;
}

Future<String?> _attemptDiscovery() async {
  RawDatagramSocket? socket;

  try {
    // Bind to any available port
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.broadcastEnabled = true;

    print('Discovery socket bound to port ${socket.port}');

    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );

    if (interfaces.isEmpty) {
      print('No network interfaces found');
      return null;
    }

    // Collect all broadcast addresses
    final broadcastAddresses = <InternetAddress>[];

    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        final parts = addr.address.split('.');
        if (parts.length != 4) continue;

        // Calculate broadcast address for this subnet
        parts[3] = '255';
        final broadcast = InternetAddress(parts.join('.'));
        broadcastAddresses.add(broadcast);

        print(
            'Sending discovery to ${iface.name} (${addr.address}) via $broadcast');
      }
    }

    if (broadcastAddresses.isEmpty) {
      print('No valid broadcast addresses found');
      return null;
    }

    final completer = Completer<String?>();
    final receivedResponses = <String>{};

    // Listen for responses
    socket.listen((event) {
      if (event != RawSocketEvent.read) return;

      final d = socket?.receive();
      if (d == null) return;

      try {
        final msg = utf8.decode(d.data);
        if (!msg.startsWith('SERVER_V1:')) return;

        print('Received response: $msg from ${d.address.address}');
        receivedResponses.add(msg);

        // Complete with first valid response
        if (!completer.isCompleted) {
          completer.complete(msg);
        }
      } catch (e) {
        print('Error decoding response: $e');
      }
    });

    // Send discovery packets to all broadcast addresses
    // Send multiple times to increase reliability
    for (int i = 0; i < 3; i++) {
      for (final broadcast in broadcastAddresses) {
        try {
          socket.send(
            utf8.encode('DISCOVER_V1'),
            broadcast,
            discoveryPort,
          );
        } catch (e) {
          print('Error sending to $broadcast: $e');
        }
      }

      // Small delay between bursts
      if (i < 2) {
        await Future.delayed(Duration(milliseconds: 100));
      }
    }

    // Wait for response with timeout
    final result = await completer.future.timeout(
      discoveryTimeout,
      onTimeout: () {
        print('Discovery timeout - no server found');
        if (receivedResponses.isNotEmpty) {
          print('Late responses received: $receivedResponses');
          return receivedResponses.first;
        }
        return null;
      },
    );

    socket.close();
    return result;
  } catch (e) {
    print('Discovery error: $e');
    socket?.close();
    return null;
  }
}

String? _parseServerUrl(String? discoveryResponse) {
  if (discoveryResponse == null) return null;

  try {
    // Parse format: SERVER_V1:ip:port
    final parts = discoveryResponse.split(':');
    if (parts.length < 3) {
      print('Invalid server response format: $discoveryResponse');
      return null;
    }

    final ip = parts[1];
    final port = parts[2];

    // Validate IP format
    if (!_isValidIP(ip)) {
      print('Invalid IP address in response: $ip');
      return null;
    }

    final url = 'http://$ip:$port/';
    print('Parsed server URL: $url');
    return url;
  } catch (e) {
    print('Error parsing server response: $e');
    return null;
  }
}

bool _isValidIP(String ip) {
  final parts = ip.split('.');
  if (parts.length != 4) return false;

  for (final part in parts) {
    final num = int.tryParse(part);
    if (num == null || num < 0 || num > 255) return false;
  }

  return true;
}

void main() async {
  FlutterNativeSplash.preserve(
    widgetsBinding: WidgetsFlutterBinding.ensureInitialized(),
  );

  // Attempt UDP discovery
  String? serverUrl;
  final discoveryResponse = await discoverServerUdp();
  serverUrl = _parseServerUrl(discoveryResponse);

  if (serverUrl != null) {
    print('Server discovered at: $serverUrl');
  } else {
    // Fallback to config file
    final config = await AppConfig.loadConfig();
    serverUrl = config.apiUrl ?? 'http://localhost:8080/';
    print('Using fallback server URL: $serverUrl');
  }

  client = Client(serverUrl)
    ..connectivityMonitor = FlutterConnectivityMonitor();

  // Initialize connection monitor
  _connectionMonitor = ConnectionMonitor(
    onServerUrlChanged: (newUrl) {
      print('[Main] Server URL changed to: $newUrl');
      // Recreate client with new URL
      client = Client(newUrl)
        ..connectivityMonitor = FlutterConnectivityMonitor()
        ..authSessionManager = FlutterAuthSessionManager();
      client.auth.initialize();
    },
  );

  // Start monitoring the connection
  await _connectionMonitor!.startMonitoring(serverUrl);

  client.authSessionManager = FlutterAuthSessionManager();
  client.auth.initialize();

  runApp(const IdealStore());
}

class IdealStore extends StatelessWidget {
  const IdealStore({super.key});

  @override
  Widget build(BuildContext context) {
    FlutterNativeSplash.remove();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigator.navigatorKey,
      theme: yaruLight,
      darkTheme: yaruDark,
      home: HomePage(),
    );
  }
}
