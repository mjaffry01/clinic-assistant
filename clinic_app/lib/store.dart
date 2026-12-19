import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Where records are kept: one JSON document per id in each collection. The app
/// talks only to this, so the encrypted database can replace it without other changes.
abstract class RecordStore {
  Future<Map<String, Map<String, dynamic>>> all(String collection);
  Future<void> put(String collection, String id, Map<String, dynamic> record);
  Future<void> remove(String collection, String id);
}

/// For tests.
class MemoryStore implements RecordStore {
  final _data = <String, Map<String, String>>{};

  @override
  Future<Map<String, Map<String, dynamic>>> all(String collection) async =>
      {for (final e in (_data[collection] ?? {}).entries) e.key: jsonDecode(e.value)};

  @override
  Future<void> put(String collection, String id, Map<String, dynamic> record) async =>
      (_data[collection] ??= {})[id] = jsonEncode(record);

  @override
  Future<void> remove(String collection, String id) async => _data[collection]?.remove(id);
}

/// NOT ENCRYPTED. Only for trying the app with sample patients. The encrypted
/// SQLite store from the plan must replace it before any real patient is entered.
class TrialStore implements RecordStore {
  final SharedPreferences _prefs;
  TrialStore(this._prefs);
  static Future<TrialStore> open() async => TrialStore(await SharedPreferences.getInstance());

  @override
  Future<Map<String, Map<String, dynamic>>> all(String collection) async => {
        for (final k in _prefs.getKeys())
          if (k.startsWith('$collection/')) k.substring(collection.length + 1): jsonDecode(_prefs.getString(k)!),
      };

  @override
  Future<void> put(String collection, String id, Map<String, dynamic> record) async {
    if (!await _prefs.setString('$collection/$id', jsonEncode(record))) throw StateError('Could not save');
  }

  @override
  Future<void> remove(String collection, String id) async {
    if (!await _prefs.remove('$collection/$id')) throw StateError('Could not delete');
  }
}
