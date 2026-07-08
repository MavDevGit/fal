import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _falKey = 'fal_api_key';
  static const String _geminiKey = 'gemini_api_key';
  static const String _themeMode = 'theme_mode';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return StorageService(prefs);
    } catch (e) {
      debugPrint('Error leyendo SharedPreferences ($e). Intentando auto-reparar...');
      try {
        if (!kIsWeb && Platform.isWindows) {
          final appData = Platform.environment['APPDATA'] ?? '';
          if (appData.isNotEmpty) {
            final file = File('$appData\\com.mavdev.falstudio\\fal_studio\\shared_preferences.json');
            if (await file.exists()) {
              await file.writeAsString('{}');
            }
          }
        }
      } catch (_) {}
      final prefs = await SharedPreferences.getInstance();
      return StorageService(prefs);
    }
  }

  String get falApiKey => _prefs.getString(_falKey) ?? '';
  Future<void> setFalApiKey(String key) async => _prefs.setString(_falKey, key);

  String get geminiApiKey => _prefs.getString(_geminiKey) ?? '';
  Future<void> setGeminiApiKey(String key) async => _prefs.setString(_geminiKey, key);

  String get themeMode => _prefs.getString(_themeMode) ?? 'dark';
  Future<void> setThemeMode(String mode) async => _prefs.setString(_themeMode, mode);

  static const String _historyKey = 'processed_history';
  List<String> get historyList => _prefs.getStringList(_historyKey) ?? [];
  Future<void> setHistoryList(List<String> list) async => _prefs.setStringList(_historyKey, list);
}
