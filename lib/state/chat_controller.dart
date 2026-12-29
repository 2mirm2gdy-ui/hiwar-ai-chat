import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/provider_config.dart';
import '../services/chat_api_service.dart';
import '../services/storage_service.dart';

/// وحدة التحكم الرئيسية في حالة التطبيق والمحادثات والإعدادات.
class ChatController extends ChangeNotifier {
  final StorageService _storage;
  final ChatApiService _apiService;

  late AppSettings _settings;
  late List<Conversation> _conversations;
  String? _activeConversationId;
  bool _isGenerating = false;
  bool _isFetchingModels = false;
  String _drawerSearchQuery = '';
  String _inChatSearchQuery = '';

  ChatController({
    required this._storage,
    ChatApiService? apiService,
  }) : _apiService = apiService ?? ChatApiService() {
    _settings = _storage.loadSettings();
    _conversations = _storage.loadConversations();
    final savedActiveId = _storage.loadActiveConversationId();

    if (_conversations.isEmpty) {
      final first = _createEmptyConversation();
      _conversations = [first];
      _activeConversationId = first.id;
    } else if (savedActiveId != null &&
        _conversations.any((c) => c.id == savedActiveId)) {
      _activeConversationId = savedActiveId;
    } else {
      _activeConversationId = _conversations.first.id;
    }
  }

  AppSettings get settings => _settings;
  List<Conversation> get conversations => List.unmodifiable(_conversations);
  bool get isGenerating => _isGenerating;
  bool get isFetchingModels => _isFetchingModels;
  String get drawerSearchQuery => _drawerSearchQuery;
  String get inChatSearchQuery => _inChatSearchQuery;

  Conversation get activeConversation {
    return _conversations.firstWhere(
      (c) => c.id == _activeConversationId,
      orElse: () => _conversations.first,
    );
  }

  List<Conversation> get filteredConversations {
    final q = _drawerSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return _conversations;
    return _conversations.where((conv) {
      if (conv.title.toLowerCase().contains(q)) return true;
      return conv.messages.any((m) => m.content.toLowerCase().contains(q));
    }).toList();
  }

  List<ChatMessage> get visibleMessages {
    final q = _inChatSearchQuery.trim().toLowerCase();
    final msgs = activeConversation.messages;
    if (q.isEmpty) return msgs;
    return msgs.where((m) => m.content.toLowerCase().contains(q)).toList();
  }

  String get effectiveSystemPrompt {
    final custom = activeConversation.customSystemPrompt?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return _settings.defaultSystemPrompt;
  }

  void setDrawerSearchQuery(String query) {
    _drawerSearchQuery = query;
    notifyListeners();
  }

  void setInChatSearchQuery(String query) {
    _inChatSearchQuery = query;
    notifyListeners();
  }

  Conversation _createEmptyConversation() {
    final now = DateTime.now();
    return Conversation(
      id: '${now.microsecondsSinceEpoch}',
      title: 'محادثة جديدة',
      messages: const [],
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> newConversation() async {
    stopGeneration();
    // إذا كانت المحادثة الحالية فارغة، لا داعي لإنشاء نسخة مكررة فارغة.
    if (activeConversation.messages.isEmpty) {
      _inChatSearchQuery = '';
      notifyListeners();
      return;
    }
    final conv = _createEmptyConversation();
    _conversations = [conv, ..._conversations];
    _activeConversationId = conv.id;
    _inChatSearchQuery = '';
    notifyListeners();
    await _persistConversations();
  }

  Future<void> selectConversation(String id) async {
    if (_activeConversationId == id) return;
    stopGeneration();
    _activeConversationId = id;
    _inChatSearchQuery = '';
    notifyListeners();
    await _storage.saveActiveConversationId(id);
  }

  Future<void> renameConversation(String id, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    _updateConversationById(
      id,
      (c) => c.copyWith(title: trimmed, updatedAt: DateTime.now()),
    );
    notifyListeners();
    await _persistConversations();
  }

  Future<void> updateActiveSystemPrompt(String? prompt) async {
    final trimmed = prompt?.trim() ?? '';
    _updateConversationById(
      activeConversation.id,
      (c) => c.copyWith(
        customSystemPrompt: trimmed.isEmpty ? null : trimmed,
        clearCustomSystemPrompt: trimmed.isEmpty,
        updatedAt: DateTime.now(),
      ),
    );
    notifyListeners();
    await _persistConversations();
  }

  Future<void> deleteConversation(String id) async {
    if (_activeConversationId == id) {
      stopGeneration();
    }
    _conversations = _conversations.where((c) => c.id != id).toList();
    if (_conversations.isEmpty) {
      final fresh = _createEmptyConversation();
      _conversations = [fresh];
      _activeConversationId = fresh.id;
    } else if (_activeConversationId == id) {
      _activeConversationId = _conversations.first.id;
    }
    notifyListeners();
    await _persistConversations();
  }

  Future<void> clearActiveConversationMessages() async {
    stopGeneration();
    _updateConversationById(
      activeConversation.id,
      (c) => c.copyWith(
        title: 'محادثة جديدة',
        messages: const [],
        updatedAt: DateTime.now(),
      ),
    );
    _inChatSearchQuery = '';
    notifyListeners();
    await _persistConversations();
  }

  Future<void> deleteMessage(String messageId) async {
    final conv = activeConversation;
    final updated = conv.messages.where((m) => m.id != messageId).toList();
    _updateConversationById(
      conv.id,
      (c) => c.copyWith(messages: updated, updatedAt: DateTime.now()),
    );
    notifyListeners();
    await _persistConversations();
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isGenerating) return;

    final conv = activeConversation;
    final now = DateTime.now();
    final userMsg = ChatMessage(
      id: 'u_${now.microsecondsSinceEpoch}',
      role: MessageRole.user,
      content: text,
      timestamp: now,
    );

    final isFirstUserMessage = conv.messages.every((m) => m.role != MessageRole.user);
    final updatedTitle = isFirstUserMessage ? Conversation.deriveTitle(text) : conv.title;
    final updatedMessages = [...conv.messages, userMsg];

    _updateConversationById(
      conv.id,
      (c) => c.copyWith(
        title: updatedTitle,
        messages: updatedMessages,
        updatedAt: now,
      ),
      moveToTop: true,
    );
    _inChatSearchQuery = '';
    notifyListeners();
    await _persistConversations();

    await _generateAssistantReply(conv.id);
  }

  Future<void> regenerateFromMessage(String assistantMessageId) async {
    if (_isGenerating) return;
    final conv = activeConversation;
    final index = conv.messages.indexWhere((m) => m.id == assistantMessageId);
    if (index == -1) return;

    final truncated = conv.messages.sublist(0, index);
    if (truncated.isEmpty) return;

    _updateConversationById(
      conv.id,
      (c) => c.copyWith(messages: truncated, updatedAt: DateTime.now()),
    );
    notifyListeners();
    await _generateAssistantReply(conv.id);
  }

  Future<void> _generateAssistantReply(String convId) async {
    final preset = _settings.activePreset;
    final config = _settings.activeConfig;
    final conv = _conversations.firstWhere(
      (c) => c.id == convId,
      orElse: () => activeConversation,
    );

    final assistantMsgId = 'a_${DateTime.now().microsecondsSinceEpoch}';
    final placeholder = ChatMessage(
      id: assistantMsgId,
      role: MessageRole.assistant,
      content: '',
      timestamp: DateTime.now(),
      modelId: config.selectedModel,
      isStreaming: true,
    );

    _isGenerating = true;
    _updateConversationById(
      convId,
      (c) => c.copyWith(
        messages: [...c.messages, placeholder],
        updatedAt: DateTime.now(),
      ),
    );
    notifyListeners();

    final buffer = StringBuffer();

    try {
      final stream = _apiService.streamChatCompletion(
        preset: preset,
        config: config,
        history: conv.messages,
        systemPrompt: effectiveSystemPrompt,
        temperature: _settings.temperature,
        maxTokens: _settings.maxTokens,
        streaming: _settings.streamingEnabled,
      );

      await for (final chunk in stream) {
        buffer.write(chunk);
        _replaceMessage(
          convId,
          assistantMsgId,
          (m) => m.copyWith(content: buffer.toString(), isStreaming: true),
        );
        notifyListeners();
      }

      if (buffer.isEmpty) {
        _replaceMessage(
          convId,
          assistantMsgId,
          (m) => m.copyWith(
            content: 'تم إيقاف توليد الرد.',
            isStreaming: false,
          ),
        );
      } else {
        _replaceMessage(
          convId,
          assistantMsgId,
          (m) => m.copyWith(content: buffer.toString(), isStreaming: false),
        );
      }
    } catch (e) {
      final existing = buffer.toString();
      final errorText = existing.isNotEmpty
          ? '$existing\n\n⚠️ ${e.toString()}'
          : e.toString();
      _replaceMessage(
        convId,
        assistantMsgId,
        (m) => m.copyWith(
          content: errorText,
          isError: true,
          isStreaming: false,
        ),
      );
    } finally {
      _isGenerating = false;
      notifyListeners();
      await _persistConversations();
    }
  }

  void stopGeneration() {
    if (!_isGenerating) return;
    _apiService.cancelActiveRequest();
    _isGenerating = false;
    final conv = activeConversation;
    final updated = conv.messages.map((m) {
      if (m.isStreaming) {
        return m.copyWith(
          content: m.content.isEmpty ? 'تم إيقاف توليد الرد.' : m.content,
          isStreaming: false,
        );
      }
      return m;
    }).toList();
    _updateConversationById(conv.id, (c) => c.copyWith(messages: updated));
    notifyListeners();
    unawaited(_persistConversations());
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  Future<void> cycleThemeMode() async {
    final next = switch (_settings.themeMode) {
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.system => ThemeMode.dark,
    };
    await setThemeMode(next);
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  Future<void> setActiveProvider(String providerId) async {
    _settings = _settings.copyWith(activeProviderId: providerId);
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  Future<void> updateProviderConfig(ProviderConfig config) async {
    final updatedMap = Map<String, ProviderConfig>.from(_settings.providerConfigs);
    updatedMap[config.providerId] = config;
    _settings = _settings.copyWith(providerConfigs: updatedMap);
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  Future<List<AiModelOption>> fetchModelsForProvider(String providerId) async {
    _isFetchingModels = true;
    notifyListeners();
    try {
      final preset = AiProviderPreset.byId(providerId);
      final config = _settings.configFor(providerId);
      final models = await _apiService.fetchModels(preset: preset, config: config);
      final updatedConfig = config.copyWith(
        discoveredModels: models,
        selectedModel: models.any((m) => m.id == config.selectedModel)
            ? config.selectedModel
            : models.first.id,
      );
      await updateProviderConfig(updatedConfig);
      return models;
    } finally {
      _isFetchingModels = false;
      notifyListeners();
    }
  }

  Future<void> clearAllData() async {
    stopGeneration();
    await _storage.clearAll();
    _settings = AppSettings.defaults();
    final fresh = _createEmptyConversation();
    _conversations = [fresh];
    _activeConversationId = fresh.id;
    _drawerSearchQuery = '';
    _inChatSearchQuery = '';
    notifyListeners();
  }

  void _updateConversationById(
    String id,
    Conversation Function(Conversation) updater, {
    bool moveToTop = false,
  }) {
    final list = [..._conversations];
    final idx = list.indexWhere((c) => c.id == id);
    if (idx == -1) return;
    final updated = updater(list[idx]);
    if (moveToTop && idx > 0) {
      list.removeAt(idx);
      list.insert(0, updated);
    } else {
      list[idx] = updated;
    }
    _conversations = list;
  }

  void _replaceMessage(
    String convId,
    String messageId,
    ChatMessage Function(ChatMessage) updater,
  ) {
    _updateConversationById(convId, (conv) {
      final updated = conv.messages
          .map((m) => m.id == messageId ? updater(m) : m)
          .toList();
      return conv.copyWith(messages: updated, updatedAt: DateTime.now());
    });
  }

  Future<void> _persistConversations() async {
    await _storage.saveConversations(_conversations);
    await _storage.saveActiveConversationId(_activeConversationId);
  }
}
