import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiwar_chat/main.dart';
import 'package:hiwar_chat/models/app_settings.dart';
import 'package:hiwar_chat/models/chat_message.dart';
import 'package:hiwar_chat/models/conversation.dart';
import 'package:hiwar_chat/models/provider_config.dart';
import 'package:hiwar_chat/services/export_service.dart';
import 'package:hiwar_chat/services/storage_service.dart';
import 'package:hiwar_chat/state/chat_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Models & Export', () {
    test('Conversation and ChatMessage JSON round-trip', () {
      final now = DateTime(2026, 12, 29, 10, 30);
      final conv = Conversation(
        id: 'c1',
        title: 'اختبار',
        customSystemPrompt: 'كن مختصراً',
        createdAt: now,
        updatedAt: now,
        messages: [
          ChatMessage(
            id: 'm1',
            role: MessageRole.user,
            content: 'مرحباً',
            timestamp: now,
          ),
          ChatMessage(
            id: 'm2',
            role: MessageRole.assistant,
            content: 'أهلاً بك!',
            timestamp: now,
            modelId: 'openrouter/free',
          ),
        ],
      );

      final restored = Conversation.fromJson(conv.toJson());
      expect(restored.id, 'c1');
      expect(restored.title, 'اختبار');
      expect(restored.customSystemPrompt, 'كن مختصراً');
      expect(restored.messages.length, 2);
      expect(restored.messages.last.modelId, 'openrouter/free');

      final md = ExportService.toMarkdown(restored);
      expect(md, contains('# اختبار'));
      expect(md, contains('مرحباً'));
      expect(md, contains('أهلاً بك!'));

      final jsonStr = ExportService.toJsonString(restored);
      final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(parsed['id'], 'c1');
    });

    test('AppSettings preserves open-source provider config', () {
      final settings = AppSettings.defaults();
      final updated = settings.copyWith(
        activeProviderId: AiProviderPreset.openRouterId,
        temperature: 0.4,
        themeMode: ThemeMode.dark,
      );
      final restored = AppSettings.fromJson(updated.toJson());
      expect(restored.activeProviderId, AiProviderPreset.openRouterId);
      expect(restored.temperature, closeTo(0.4, 0.001));
      expect(restored.themeMode, ThemeMode.dark);
    });
  });

  group('ChatController', () {
    test('creates, renames, searches, and clears conversations', () async {
      final storage = await StorageService.create();
      final controller = ChatController(storage: storage);

      expect(controller.conversations.length, 1);
      final firstId = controller.activeConversation.id;

      await controller.renameConversation(firstId, 'مشروع Flutter');
      expect(controller.activeConversation.title, 'مشروع Flutter');

      controller.setDrawerSearchQuery('Flutter');
      expect(controller.filteredConversations.length, 1);

      controller.setDrawerSearchQuery('غير موجود');
      expect(controller.filteredConversations, isEmpty);

      controller.setDrawerSearchQuery('');
      await controller.cycleThemeMode();
      expect(controller.settings.themeMode, ThemeMode.dark);
    });
  });

  group('Widget UI', () {
    testWidgets('renders Arabic RTL welcome screen and opens settings', (
      WidgetTester tester,
    ) async {
      final storage = await StorageService.create();
      final controller = ChatController(storage: storage);

      await tester.pumpWidget(HiwarChatApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('أهلاً بك في حوار AI'), findsOneWidget);
      expect(find.text('مثال برمجي بـ Python'), findsOneWidget);

      // الضغط على شريط وضع التجربة يفتح شاشة الإعدادات
      await tester.tap(
        find.text(
          'وضع التجربة نشط — اضغط هنا لربط نموذج مفتوح المصدر مجاني من الإنترنت',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الإعدادات والنماذج'), findsOneWidget);
      expect(
        find.text('مزود الذكاء الاصطناعي مفتوح المصدر'),
        findsOneWidget,
      );
    });
  });
}
