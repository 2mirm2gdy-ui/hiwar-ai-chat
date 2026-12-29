import 'chat_message.dart';

/// محادثة كاملة تحتوي على سجل الرسائل وإعدادات اختيارية خاصة بها.
class Conversation {
  final String id;
  final String title;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? customSystemPrompt;

  const Conversation({
    required this.id,
    required this.title,
    required this.messages,
    required this.createdAt,
    required this.updatedAt,
    this.customSystemPrompt,
  });

  Conversation copyWith({
    String? id,
    String? title,
    List<ChatMessage>? messages,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? customSystemPrompt,
    bool clearCustomSystemPrompt = false,
  }) {
    return Conversation(
      id: id ?? this.id,
      title: title ?? this.title,
      messages: messages ?? this.messages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      customSystemPrompt: clearCustomSystemPrompt
          ? null
          : (customSystemPrompt ?? this.customSystemPrompt),
    );
  }

  /// توليد عنوان تلقائي مختصر من أول رسالة للمستخدم.
  static String deriveTitle(String firstMessage) {
    final cleaned = firstMessage.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return 'محادثة جديدة';
    if (cleaned.length <= 42) return cleaned;
    return '${cleaned.substring(0, 42).trim()}…';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'messages': messages.map((m) => m.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    if (customSystemPrompt != null) 'customSystemPrompt': customSystemPrompt,
  };

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] as List<dynamic>? ?? const [];
    return Conversation(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title'] as String? ?? 'محادثة جديدة',
      messages: rawMessages
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      customSystemPrompt: json['customSystemPrompt'] as String?,
    );
  }
}
