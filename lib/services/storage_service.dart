import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/conversation.dart';

/// خدمة التخزين المحلي لحفظ المحادثات والإعدادات على الجهاز.
class StorageService {
  static const String _settingsKey = 'hiwar_app_settings_v1';
  static const String _conversationsKey = 'hiwar_conversations_v1';
  static const String _activeConversationIdKey = 'hiwar_active_conversation_id_v1';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return AppSettings.defaults();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(map);
    } catch (_) {
      return AppSettings.defaults();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  List<Conversation> loadConversations() {
    final raw = _prefs.getString(_conversationsKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(Conversation.fromJson)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveConversations(List<Conversation> conversations) async {
    final encoded = jsonEncode(conversations.map((c) => c.toJson()).toList());
    await _prefs.setString(_conversationsKey, encoded);
  }

  String? loadActiveConversationId() {
    return _prefs.getString(_activeConversationIdKey);
  }

  Future<void> saveActiveConversationId(String? id) async {
    if (id == null) {
      await _prefs.remove(_activeConversationIdKey);
    } else {
      await _prefs.setString(_activeConversationIdKey, id);
    }
  }

  Future<void> clearAll() async {
    await _prefs.remove(_settingsKey);
    await _prefs.remove(_conversationsKey);
    await _prefs.remove(_activeConversationIdKey);
  }
}
