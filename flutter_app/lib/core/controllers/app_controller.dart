import 'package:flutter/material.dart';
import '../models/history_item.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  final StorageService _storage;

  late String _falApiKey;
  late String _geminiApiKey;
  late ThemeMode _themeMode;
  final List<HistoryItem> _history = [];

  AppController(this._storage) {
    _falApiKey = _storage.falApiKey;
    _geminiApiKey = _storage.geminiApiKey;
    _themeMode = _storage.themeMode == 'light' ? ThemeMode.light : ThemeMode.dark;

    for (final str in _storage.historyList) {
      try {
        _history.add(HistoryItem.fromJson(str));
      } catch (_) {}
    }
  }

  String get falApiKey => _falApiKey;
  String get geminiApiKey => _geminiApiKey;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  List<HistoryItem> get history => List.unmodifiable(_history);

  Future<void> saveApiKeys(String falKey, String geminiKey) async {
    _falApiKey = falKey.trim();
    _geminiApiKey = geminiKey.trim();
    await _storage.setFalApiKey(_falApiKey);
    await _storage.setGeminiApiKey(_geminiApiKey);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.light) {
      _themeMode = ThemeMode.dark;
      await _storage.setThemeMode('dark');
    } else {
      _themeMode = ThemeMode.light;
      await _storage.setThemeMode('light');
    }
    notifyListeners();
  }

  Future<void> addHistoryItem(HistoryItem item) async {
    _history.insert(0, item);
    await _saveHistory();
    notifyListeners();
  }

  Future<void> removeHistoryItem(String id) async {
    _history.removeWhere((i) => i.id == id);
    await _saveHistory();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _history.clear();
    await _saveHistory();
    notifyListeners();
  }

  Future<void> _saveHistory() async {
    final list = _history.map((i) => i.toJson()).toList();
    await _storage.setHistoryList(list);
  }
}

