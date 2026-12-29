import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';

/// خدمة تصدير المحادثات ومشاركتها أو نسخها كـ Markdown أو JSON.
class ExportService {
  static String toMarkdown(Conversation conversation) {
    final buffer = StringBuffer();
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');

    buffer.writeln('# ${conversation.title}');
    buffer.writeln();
    buffer.writeln('- **تاريخ الإنشاء:** ${dateFmt.format(conversation.createdAt)}');
    buffer.writeln('- **آخر تحديث:** ${dateFmt.format(conversation.updatedAt)}');
    buffer.writeln('- **عدد الرسائل:** ${conversation.messages.length}');
    if (conversation.customSystemPrompt?.trim().isNotEmpty == true) {
      buffer.writeln('- **شخصية البوت:** ${conversation.customSystemPrompt!.trim()}');
    }
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    for (final msg in conversation.messages) {
      final speaker = msg.role == MessageRole.user ? '👤 أنت' : '🤖 المساعد';
      final modelNote = msg.modelId != null && msg.role == MessageRole.assistant
          ? ' (`${msg.modelId}`)'
          : '';
      buffer.writeln('### $speaker$modelNote — ${dateFmt.format(msg.timestamp)}');
      buffer.writeln();
      buffer.writeln(msg.content);
      buffer.writeln();
      buffer.writeln('---');
      buffer.writeln();
    }

    return buffer.toString().trimRight();
  }

  static String toJsonString(Conversation conversation) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(conversation.toJson());
  }

  static Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  static Future<void> shareConversation(
    Conversation conversation, {
    required bool asJson,
  }) async {
    final content = asJson ? toJsonString(conversation) : toMarkdown(conversation);
    await SharePlus.instance.share(
      ShareParams(
        text: content,
        subject: conversation.title,
      ),
    );
  }
}
