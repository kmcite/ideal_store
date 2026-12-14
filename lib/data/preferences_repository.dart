import 'dart:convert';

import 'package:shared_database/shared_database.dart';

import 'collections.dart';
import 'models.dart';

final preferencesRepository = PreferencesRepository();

/// Typed reads/writes for [SharedDatabase] preferences.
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

  Future<String?> _migrateLegacyStoreProfile() async {
    final legacy =
        await SharedDatabase.get(_legacyCollection, _legacyRecordId) ??
        (await SharedDatabase.getAll(_legacyCollection, limit: 1)).firstOrNull;
    if (legacy == null) return null;

    final copy = Map<String, dynamic>.from(legacy)..remove('id');
    final json = jsonEncode(copy);
    await set(Preference.storeProfile, json);
    return json;
  }
}