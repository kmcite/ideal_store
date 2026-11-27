import 'dart:convert';

import 'package:shared_database/shared_database.dart';

import 'collections.dart';
import 'models.dart';

final preferencesRepository = PreferencesRepository();

/// Typed reads/writes for [SharedDatabase] preferences (poll-based watch).
class PreferencesRepository {
  static const _legacyCollection = 'store_profile';
  static const _legacyRecordId = 'local';

  Future<String?> get(Preference preference) =>
      SharedDatabase.getPreference(preference.key);

  Future<void> set(Preference preference, String value) =>
      SharedDatabase.setPreference(preference.key, value);

  /// Current store profile; seeds defaults when nothing is stored yet.
  Future<StoreProfile> loadStoreProfile() async {
    final raw = await get(Preference.storeProfile);
    if (raw != null) {
      return StoreProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }

    final migrated = await _migrateLegacyStoreProfile();
    if (migrated != null) {
      return StoreProfile.fromJson(jsonDecode(migrated) as Map<String, dynamic>);
    }

    const defaults = StoreProfile();
    await saveStoreProfile(defaults);
    return defaults;
  }

  Future<void> saveStoreProfile(StoreProfile profile) => set(
        Preference.storeProfile,
        jsonEncode(profile.toJson()),
      );

  /// Emits whenever the store-profile preference changes ([SharedDatabase] polling).
  Stream<void> watchStoreProfile() =>
      SharedDatabase.watchPreference(Preference.storeProfile.key).map((_) {});

  Future<String?> _migrateLegacyStoreProfile() async {
    final legacy =
        await SharedDatabase.getById(_legacyCollection, _legacyRecordId) ??
        (await SharedDatabase.getAll(_legacyCollection, limit: 1)).firstOrNull;
    if (legacy == null) return null;

    final json = jsonEncode(legacy.data);
    await set(Preference.storeProfile, json);
    return json;
  }
}