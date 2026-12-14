import 'package:material_ui/material_ui.dart' show ThemeMode;

enum SaleType { cash, customer }

enum BulkStatus { ordered, received, listed }

enum StoreCity {
  abbottabad('Abbottabad'),
  bajaur('Bajaur'),
  bannu('Bannu'),
  batagram('Batagram'),
  buner('Buner'),
  charsadda('Charsadda'),
  deraIsmailKhan('Dera Ismail Khan'),
  hangu('Hangu'),
  haripur('Haripur'),
  karak('Karak'),
  khyber('Khyber'),
  kohat('Kohat'),
  kolaiPallas('Kolai Pallas'),
  kurram('Kurram'),
  lakkiMarwat('Lakki Marwat'),
  lowerChitral('Lower Chitral'),
  lowerDir('Lower Dir'),
  lowerKohistan('Lower Kohistan'),
  malakand('Malakand'),
  mansehra('Mansehra'),
  mardan('Mardan'),
  mohmand('Mohmand'),
  northWaziristan('North Waziristan'),
  nowshera('Nowshera'),
  orakzai('Orakzai'),
  peshawar('Peshawar'),
  shangla('Shangla'),
  southWaziristan('South Waziristan'),
  swabi('Swabi'),
  swat('Swat'),
  tank('Tank'),
  torGhar('Tor Ghar'),
  upperChitral('Upper Chitral'),
  upperDir('Upper Dir'),
  upperKohistan('Upper Kohistan');

  const StoreCity(this.displayName);
  final String displayName;

  static StoreCity fromKey(String? key) {
    if (key == null) return StoreCity.swabi;
    return StoreCity.values.firstWhere(
      (c) => c.name == key,
      orElse: () => StoreCity.swabi,
    );
  }
}

class Product {
  const Product({
    this.id = '',
    this.sku = '',
    this.name = 'name',
    this.model = 'model',
    this.brand = 'brand',
    this.color = 0,
    this.price = 50,
    this.unitCost,
    this.stock = 50,
    this.image = '',
    this.appliedBulkLines = const [],
  });

  final String id;
  final String sku;
  final String name;
  final String model;
  final String brand;
  final int color;
  final double price;
  final double? unitCost;
  final int stock;
  final String image;
  final List<String> appliedBulkLines;

  Map<String, dynamic> toJson() => {
    if (sku.isNotEmpty) 'sku': sku,
    'name': name,
    'model': model,
    'brand': brand,
    'color': color,
    'price': price,
    if (unitCost != null) 'unitCost': unitCost,
    'stock': stock,
    'image': image,
    if (appliedBulkLines.isNotEmpty) 'appliedBulkLines': appliedBulkLines,
  };

  factory Product.fromRecord(String id, Map<String, dynamic> obj) {
    return Product(
      id: id,
      sku: obj['sku']?.toString() ?? '',
      name: obj['name']?.toString() ?? 'name',
      model: obj['model']?.toString() ?? 'model',
      brand: obj['brand']?.toString() ?? 'brand',
      color: (obj['color'] as num?)?.toInt() ?? 0,
      price: (obj['price'] as num?)?.toDouble() ?? 50,
      unitCost: (obj['unitCost'] as num?)?.toDouble(),
      stock: (obj['stock'] as num?)?.toInt() ?? 50,
      image: obj['image']?.toString() ?? '',
      appliedBulkLines:
          (obj['appliedBulkLines'] as List?)?.whereType<String>().toList() ??
          const [],
    );
  }

  Product copyWith({
    String? id,
    String? sku,
    String? name,
    String? model,
    String? brand,
    int? color,
    double? price,
    double? unitCost,
    int? stock,
    String? image,
    List<String>? appliedBulkLines,
  }) {
    return Product(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      model: model ?? this.model,
      brand: brand ?? this.brand,
      color: color ?? this.color,
      price: price ?? this.price,
      unitCost: unitCost ?? this.unitCost,
      stock: stock ?? this.stock,
      image: image ?? this.image,
      appliedBulkLines: appliedBulkLines ?? this.appliedBulkLines,
    );
  }
}

class SaleLineRequest {
  const SaleLineRequest(this.productId, this.quantity, {this.unitPrice});

  final String productId;
  final int quantity;
  final double? unitPrice;
}

class Customer {
  const Customer({
    this.id = '',
    this.name = '',
    this.password = '',
    this.email = '',
  });

  final String id;
  final String name;
  final String password;
  final String email;

  Map<String, dynamic> toJson() => {
    'name': name,
    'password': password,
    'email': email,
  };

  factory Customer.fromRecord(String id, Map<String, dynamic> obj) {
    return Customer(
      id: id,
      name: obj['name']?.toString() ?? '',
      password: obj['password']?.toString() ?? '',
      email: obj['email']?.toString() ?? '',
    );
  }

  Customer copyWith({
    String? id,
    String? name,
    String? password,
    String? email,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      password: password ?? this.password,
      email: email ?? this.email,
    );
  }
}

class CustomerPayment {
  const CustomerPayment({
    this.id = '',
    this.customerId = '',
    this.customerName = '',
    this.amount = 0,
    this.note = '',
    this.createdAt = 0,
  });

  final String id;
  final String customerId;
  final String customerName;
  final double amount;
  final String note;
  final int createdAt;

  Map<String, dynamic> toJson() => {
    'customerId': customerId,
    'customerName': customerName,
    'amount': amount,
    'note': note,
    'createdAt': createdAt,
  };

  factory CustomerPayment.fromRecord(String id, Map<String, dynamic> obj) {
    return CustomerPayment(
      id: id,
      customerId: obj['customerId']?.toString() ?? '',
      customerName: obj['customerName']?.toString() ?? '',
      amount: (obj['amount'] as num?)?.toDouble() ?? 0,
      note: obj['note']?.toString() ?? '',
      createdAt: (obj['createdAt'] as num?)?.toInt() ?? 0,
    );
  }
}

class OrderLine {
  const OrderLine({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'unitPrice': unitPrice,
  };

  factory OrderLine.fromJson(Map<String, dynamic> obj) {
    return OrderLine(
      productId: obj['productId']?.toString() ?? '',
      productName: obj['productName']?.toString() ?? '',
      quantity: (obj['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (obj['unitPrice'] as num?)?.toDouble() ?? 0,
    );
  }
}

class StoreOrder {
  const StoreOrder({
    this.id = '',
    this.saleType = SaleType.cash,
    this.customerId,
    this.customerName,
    this.lines = const [],
    this.total = 0,
    this.createdAt = 0,
  });

  final String id;
  final SaleType saleType;
  final String? customerId;
  final String? customerName;
  final List<OrderLine> lines;
  final double total;
  final int createdAt;

  bool get isCashSale =>
      saleType == SaleType.cash && (customerId == null || customerId!.isEmpty);

  bool get isAccountSale =>
      saleType == SaleType.customer ||
      (customerId != null && customerId!.isNotEmpty);

  Map<String, dynamic> toJson() => {
    'saleType': saleType.name.toUpperCase(),
    if (customerId != null) 'customerId': customerId,
    if (customerName != null) 'customerName': customerName,
    'total': total,
    'createdAt': createdAt,
    'lines': lines.map((l) => l.toJson()).toList(),
  };

  factory StoreOrder.fromRecord(String id, Map<String, dynamic> obj) {
    final customerId = obj['customerId']?.toString();
    SaleType saleType;
    final raw = obj['saleType']?.toString();
    if (raw != null) {
      saleType = SaleType.values.firstWhere(
        (s) => s.name.toUpperCase() == raw.toUpperCase(),
        orElse: () => customerId != null ? SaleType.customer : SaleType.cash,
      );
    } else {
      saleType = customerId != null ? SaleType.customer : SaleType.cash;
    }
    final lineList =
        (obj['lines'] as List?)
            ?.whereType<Map>()
            .map((e) => OrderLine.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        const <OrderLine>[];
    final total =
        (obj['total'] as num?)?.toDouble() ??
        lineList.fold<double>(0, (s, l) => s + l.quantity * l.unitPrice);
    return StoreOrder(
      id: id,
      saleType: saleType,
      customerId: customerId,
      customerName: obj['customerName']?.toString(),
      lines: lineList,
      total: total,
      createdAt: (obj['createdAt'] as num?)?.toInt() ?? 0,
    );
  }
}

class BulkLineItem {
  const BulkLineItem({
    required this.description,
    this.sku = '',
    required this.expectedCount,
    this.actualCount,
    this.listingPrice,
    this.surpriseNote = '',
    this.productId,
    this.allocatedUnitCost,
  });

  final String description;
  final String sku;
  final int expectedCount;
  final int? actualCount;
  final double? listingPrice;
  final String surpriseNote;
  final String? productId;
  final double? allocatedUnitCost;

  Map<String, dynamic> toJson() => {
    'description': description,
    if (sku.isNotEmpty) 'sku': sku,
    'expectedCount': expectedCount,
    if (actualCount != null) 'actualCount': actualCount,
    if (listingPrice != null) 'listingPrice': listingPrice,
    if (surpriseNote.isNotEmpty) 'surpriseNote': surpriseNote,
    if (productId != null) 'productId': productId,
    if (allocatedUnitCost != null) 'allocatedUnitCost': allocatedUnitCost,
  };

  factory BulkLineItem.fromJson(Map<String, dynamic> obj) {
    return BulkLineItem(
      description: obj['description']?.toString() ?? '',
      sku: obj['sku']?.toString() ?? '',
      expectedCount: (obj['expectedCount'] as num?)?.toInt() ?? 0,
      actualCount: (obj['actualCount'] as num?)?.toInt(),
      listingPrice: (obj['listingPrice'] as num?)?.toDouble(),
      surpriseNote: obj['surpriseNote']?.toString() ?? '',
      productId: obj['productId']?.toString(),
      allocatedUnitCost: (obj['allocatedUnitCost'] as num?)?.toDouble(),
    );
  }

  BulkLineItem copyWith({
    String? description,
    String? sku,
    int? expectedCount,
    int? actualCount,
    double? listingPrice,
    String? surpriseNote,
    String? productId,
    double? allocatedUnitCost,
  }) {
    return BulkLineItem(
      description: description ?? this.description,
      sku: sku ?? this.sku,
      expectedCount: expectedCount ?? this.expectedCount,
      actualCount: actualCount ?? this.actualCount,
      listingPrice: listingPrice ?? this.listingPrice,
      surpriseNote: surpriseNote ?? this.surpriseNote,
      productId: productId ?? this.productId,
      allocatedUnitCost: allocatedUnitCost ?? this.allocatedUnitCost,
    );
  }
}

class BulkPurchase {
  const BulkPurchase({
    this.id = '',
    this.title = '',
    this.supplierNote = '',
    this.bulkPrice = 0,
    this.deliveryCharge = 0,
    this.status = BulkStatus.ordered,
    this.lines = const [],
    this.receivedSurpriseNotes = '',
    this.createdAt = 0,
    this.receivedAt,
    this.listedAt,
  });

  final String id;
  final String title;
  final String supplierNote;
  final double bulkPrice;
  final double deliveryCharge;
  final BulkStatus status;
  final List<BulkLineItem> lines;
  final String receivedSurpriseNotes;
  final int createdAt;
  final int? receivedAt;
  final int? listedAt;

  double get landedCost => bulkPrice + deliveryCharge;

  int get expectedUnits => lines.fold(0, (s, l) => s + l.expectedCount);

  int get actualUnits => lines.fold(0, (s, l) => s + (l.actualCount ?? 0));

  double landedCostPerUnit([List<BulkLineItem>? useLines]) {
    final src = useLines ?? lines;
    final units = src.fold<int>(0, (s, l) => s + (l.actualCount ?? 0));
    if (units <= 0) return 0;
    return landedCost / units;
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'supplierNote': supplierNote,
    'bulkPrice': bulkPrice,
    'deliveryCharge': deliveryCharge,
    'status': status.name.toUpperCase(),
    'lines': lines.map((l) => l.toJson()).toList(),
    if (receivedSurpriseNotes.isNotEmpty)
      'receivedSurpriseNotes': receivedSurpriseNotes,
    'createdAt': createdAt,
    if (receivedAt != null) 'receivedAt': receivedAt,
    if (listedAt != null) 'listedAt': listedAt,
  };

  factory BulkPurchase.fromRecord(String id, Map<String, dynamic> obj) {
    final statusRaw = obj['status']?.toString();
    final status = BulkStatus.values.firstWhere(
      (s) => s.name.toUpperCase() == statusRaw?.toUpperCase(),
      orElse: () => BulkStatus.ordered,
    );
    final lineList =
        (obj['lines'] as List?)
            ?.whereType<Map>()
            .map((e) => BulkLineItem.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        const <BulkLineItem>[];
    return BulkPurchase(
      id: id,
      title: obj['title']?.toString() ?? '',
      supplierNote: obj['supplierNote']?.toString() ?? '',
      bulkPrice: (obj['bulkPrice'] as num?)?.toDouble() ?? 0,
      deliveryCharge: (obj['deliveryCharge'] as num?)?.toDouble() ?? 0,
      status: status,
      lines: lineList,
      receivedSurpriseNotes: obj['receivedSurpriseNotes']?.toString() ?? '',
      createdAt: (obj['createdAt'] as num?)?.toInt() ?? 0,
      receivedAt: (obj['receivedAt'] as num?)?.toInt(),
      listedAt: (obj['listedAt'] as num?)?.toInt(),
    );
  }

  BulkPurchase copyWith({
    String? id,
    String? title,
    String? supplierNote,
    double? bulkPrice,
    double? deliveryCharge,
    BulkStatus? status,
    List<BulkLineItem>? lines,
    String? receivedSurpriseNotes,
    int? createdAt,
    int? receivedAt,
    int? listedAt,
  }) {
    return BulkPurchase(
      id: id ?? this.id,
      title: title ?? this.title,
      supplierNote: supplierNote ?? this.supplierNote,
      bulkPrice: bulkPrice ?? this.bulkPrice,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      status: status ?? this.status,
      lines: lines ?? this.lines,
      receivedSurpriseNotes:
          receivedSurpriseNotes ?? this.receivedSurpriseNotes,
      createdAt: createdAt ?? this.createdAt,
      receivedAt: receivedAt ?? this.receivedAt,
      listedAt: listedAt ?? this.listedAt,
    );
  }
}

class StoreProfile {
  const StoreProfile({
    this.managerName = 'Manager',
    this.storeName = 'Ideal Store',
    this.city = StoreCity.swabi,
    this.themeMode = ThemeMode.system,
  });

  final String managerName;
  final String storeName;
  final StoreCity city;
  final ThemeMode themeMode;

  Map<String, dynamic> toJson() => {
    'managerName': managerName,
    'storeName': storeName,
    'city': city.name,
    'themeMode': themeMode.name,
  };

  factory StoreProfile.fromJson(Map<String, dynamic> obj) {
    final themeRaw = obj['themeMode']?.toString();
    ThemeMode theme;
    if (themeRaw != null) {
      theme = ThemeMode.values.firstWhere(
        (t) => t.name == themeRaw,
        orElse: () => ThemeMode.system,
      );
    } else if (obj['darkTheme'] == true) {
      theme = ThemeMode.dark;
    } else {
      theme = ThemeMode.system;
    }
    return StoreProfile(
      managerName:
          obj['managerName']?.toString() ??
          obj['name']?.toString() ??
          'Manager',
      storeName: obj['storeName']?.toString() ?? 'Ideal Store',
      city: StoreCity.fromKey(obj['city']?.toString()),
      themeMode: theme,
    );
  }

  StoreProfile copyWith({
    String? managerName,
    String? storeName,
    StoreCity? city,
    ThemeMode? themeMode,
  }) {
    return StoreProfile(
      managerName: managerName ?? this.managerName,
      storeName: storeName ?? this.storeName,
      city: city ?? this.city,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
