import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// A comprehensive SharedPreferences utility class for Flutter applications.
class SharedPreferencesUtil {
  static SharedPreferencesUtil? _instance;
  static SharedPreferences? _preferences;

  // Private constructor
  SharedPreferencesUtil._();

  /// Initializes the SharedPreferences instance.
  /// Call this once in `main()` before `runApp()`.
  static Future<SharedPreferencesUtil> getInstance() async {
    if (_instance == null) {
      _instance = SharedPreferencesUtil._();
      _preferences = await SharedPreferences.getInstance();
    }
    return _instance!;
  }

  /// Ensure initialization has happened if accessed directly via instance
  static SharedPreferences get _prefs {
    if (_preferences == null) {
      throw Exception(
        'SharedPreferencesUtil not initialized. Call SharedPreferencesUtil.getInstance() first.',
      );
    }
    return _preferences!;
  }

  // ===========================================================================
  // SETTERS (WRITE)
  // ===========================================================================

  /// Saves a [String] value.
  static Future<bool> setString(String key, String value) async {
    return await _prefs.setString(key, value);
  }

  /// Saves an [int] value.
  static Future<bool> setInt(String key, int value) async {
    return await _prefs.setInt(key, value);
  }

  /// Saves a [double] value.
  static Future<bool> setDouble(String key, double value) async {
    return await _prefs.setDouble(key, value);
  }

  /// Saves a [bool] value.
  static Future<bool> setBool(String key, bool value) async {
    return await _prefs.setBool(key, value);
  }

  /// Saves a [List<String>] value.
  static Future<bool> setStringList(String key, List<String> value) async {
    return await _prefs.setStringList(key, value);
  }

  /// Saves a [Map] or custom Object by serializing it to a JSON string.
  static Future<bool> setObject(String key, Object objectValue) async {
    try {
      final jsonString = jsonEncode(objectValue);
      return await _prefs.setString(key, jsonString);
    } catch (e) {
      return false;
    }
  }

  // ===========================================================================
  // GETTERS (READ)
  // ===========================================================================

  /// Retrieves a [String] value. Returns [defaultValue] if null.
  static String getString(String key, {String defaultValue = ''}) {
    return _prefs.getString(key) ?? defaultValue;
  }

  /// Retrieves an [int] value. Returns [defaultValue] if null.
  static int getInt(String key, {int defaultValue = 0}) {
    return _prefs.getInt(key) ?? defaultValue;
  }

  /// Retrieves a [double] value. Returns [defaultValue] if null.
  static double getDouble(String key, {double defaultValue = 0.0}) {
    return _prefs.getDouble(key) ?? defaultValue;
  }

  /// Retrieves a [bool] value. Returns [defaultValue] if null.
  static bool getBool(String key, {bool defaultValue = false}) {
    return _prefs.getBool(key) ?? defaultValue;
  }

  /// Retrieves a [List<String>] value. Returns [defaultValue] if null.
  static List<String> getStringList(
      String key, {
        List<String> defaultValue = const [],
      }) {
    return _prefs.getStringList(key) ?? defaultValue;
  }

  /// Retrieves a deserialized [Map<String, dynamic>] from a JSON string.
  static Map<String, dynamic>? getObject(String key) {
    final jsonString = _prefs.getString(key);
    if (jsonString == null || jsonString.isEmpty) return null;
    try {
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Retrieves a value as dynamic if the type is unknown ahead of time.
  static dynamic getDynamic(String key, {dynamic defaultValue}) {
    return _prefs.get(key) ?? defaultValue;
  }

  // ===========================================================================
  // UTILITY METHODS
  // ===========================================================================

  /// Checks whether a key exists in preferences.
  static bool containsKey(String key) {
    return _prefs.containsKey(key);
  }

  /// Gets all keys currently saved in preferences.
  static Set<String> getKeys() {
    return _prefs.getKeys();
  }

  /// Removes a specific key from preferences.
  static Future<bool> remove(String key) async {
    return await _prefs.remove(key);
  }

  /// Removes multiple specified keys from preferences.
  static Future<void> removeMultiple(List<String> keys) async {
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }

  /// Clears all stored key-value pairs from preferences.
  static Future<bool> clearAll() async {
    return await _prefs.clear();
  }

  /// Forces preferences to re-fetch values from disk.
  static Future<void> reload() async {
    await _prefs.reload();
  }
}