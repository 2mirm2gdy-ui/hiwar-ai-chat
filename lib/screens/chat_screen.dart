import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/conversation.dart';
import '../services/export_service.dart';
import '../state/chat_controller.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/conversations_drawer.dart';
import '../widgets/message_composer.dart';
import 'settings_screen.dart';

/// الشاشة الرئيسية للمحادثة مع بحث داخلي وتصدير وشريط علوي ذكي وحالة ترحيب جذابة.
class ChatScreen extends StatefulWidget {
  final ChatController controller;

  const ChatScreen({super.key, required this.controller});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _showScrollDown = false;
  int _lastMessageCount = 0;
  int _lastContentLength = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    widget.controller.addListener(_onControllerUpdated);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final distanceFromBottom = _scrollController.position.maxScrollExtent -
        _scrollController.position.pixels;
    final shouldShow = distanceFromBottom > 160;
    if (shouldShow != _showScrollDown) {
      setState(() => _showScrollDown = shouldShow);
    }
  }

  void _onControllerUpdated() {
    final msgs = widget.controller.visibleMessages;
    final count = msgs.length;
    final lastLen = msgs.isNotEmpty ? msgs.last.content.length : 0;

    if (count != _lastMessageCount ||
        (widget.controller.isGenerating && lastLen != _lastContentLength)) {
      _lastMessageCount = count;
      _lastContentLength = lastLen;
      if (!_showScrollDown) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    }
  }

  void _scrollToBottom({bool animated = false}) {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (animated) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdated);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _showExportSheet(Conversation conv) async {
    if (conv.messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('المحادثة فارغة، لا يوجد محتوى للتصدير.')),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'تصدير المحادثة',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('مشاركة بصيغة Markdown'),
                subtitle: const Text('مناسبة للقراءة والملاحظات'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await ExportService.shareConversation(conv, asJson: false);
                  } catch (_) {
                    await ExportService.copyToClipboard(
                      ExportService.toMarkdown(conv),
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم نسخ المحادثة بصيغة Markdown'),
                        ),
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_rounded),
                title: const Text('نسخ المحادثة بصيغة Markdown'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ExportService.copyToClipboard(
                    ExportService.toMarkdown(conv),
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم نسخ المحادثة بصيغة Markdown'),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.data_object_rounded),
                title: const Text('نسخ / مشاركة بصيغة JSON'),
                subtitle: const Text('للاحتفاظ بنسخة احتياطية كاملة'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await ExportService.shareConversation(conv, asJson: true);
                  } catch (_) {
                    await ExportService.copyToClipboard(
                      ExportService.toJsonString(conv),
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم نسخ المحادثة بصيغة JSON'),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPersonaSheet() async {
    final conv = widget.controller.activeConversation;
    final textController = TextEditingController(
      text: conv.customSystemPrompt ??
          widget.controller.settings.defaultSystemPrompt,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'تخصيص شخصية البوت لهذه المحادثة',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PersonaPreset.all.map((p) {
                return ActionChip(
                  avatar: Icon(p.icon, size: 17),
                  label: Text(p.name),
                  onPressed: () {
                    textController.text = p.prompt;
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'تعليمات النظام (System Prompt)',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await widget.controller.updateActiveSystemPrompt(null);
                  },
                  child: const Text('استخدام الافتراضي'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await widget.controller
                        .updateActiveSystemPrompt(textController.text);
                  },
                  child: const Text('حفظ'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    textController.dispose();
  }

  Future<void> _confirmClearChat() async {
    if (widget.controller.activeConversation.messages.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح رسائل المحادثة'),
        content: const Text('هل تريد مسح جميع الرسائل في هذه المحادثة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('مسح'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.clearActiveConversationMessages();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final conv = widget.controller.activeConversation;
        final messages = widget.controller.visibleMessages;
        final settings = widget.controller.settings;
        final preset = settings.activePreset;
        final config = settings.activeConfig;
        final isDark = theme.brightness == Brightness.dark;

        return Scaffold(
          drawer: ConversationsDrawer(
            controller: widget.controller,
            onOpenSettings: _openSettings,
            onOpenPersona: _showPersonaSheet,
            onExportConversation: _showExportSheet,
          ),
          appBar: AppBar(
            titleSpacing: 4,
            title: _isSearching
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: widget.controller.setInChatSearchQuery,
                    decoration: const InputDecoration(
                      hintText: 'ابحث داخل هذه المحادثة…',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        conv.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        preset.isDemo
                            ? 'وضع التجربة المحلي'
                            : '${preset.name} • ${_compactModel(config.selectedModel)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
            actions: [
              IconButton(
                tooltip: _isSearching ? 'إغلاق البحث' : 'بحث في الرسائل',
                icon: Icon(
                  _isSearching ? Icons.close_rounded : Icons.search_rounded,
                ),
                onPressed: () {
                  setState(() {
                    _isSearching = !_isSearching;
                    if (!_isSearching) {
                      _searchController.clear();
                      widget.controller.setInChatSearchQuery('');
                    }
                  });
                },
              ),
              IconButton(
                tooltip: 'محادثة جديدة',
                icon: const Icon(Icons.add_comment_outlined),
                onPressed: widget.controller.newConversation,
              ),
              PopupMenuButton<String>(
                tooltip: 'المزيد',
                onSelected: (action) {
                  switch (action) {
                    case 'persona':
                      _showPersonaSheet();
                      break;
                    case 'export':
                      _showExportSheet(conv);
                      break;
                    case 'theme':
                      widget.controller.cycleThemeMode();
                      break;
                    case 'clear':
                      _confirmClearChat();
                      break;
                    case 'settings':
                      _openSettings();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'persona',
                    child: Row(
                      children: [
                        Icon(Icons.psychology_alt_rounded, size: 19),
                        SizedBox(width: 10),
                        Text('شخصية البوت'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'export',
                    child: Row(
                      children: [
                        Icon(Icons.ios_share_rounded, size: 19),
                        SizedBox(width: 10),
                        Text('تصدير المحادثة'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'theme',
                    child: Row(
                      children: [
                        Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Text(isDark ? 'الوضع النهاري' : 'الوضع الليلي'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'clear',
                    child: Row(
                      children: [
                        Icon(Icons.cleaning_services_outlined, size: 19),
                        SizedBox(width: 10),
                        Text('مسح المحادثة'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'settings',
                    child: Row(
                      children: [
                        Icon(Icons.settings_rounded, size: 19),
                        SizedBox(width: 10),
                        Text('الإعدادات والنماذج'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              if (preset.isDemo)
                Material(
                  color: colors.primaryContainer.withValues(alpha: 0.45),
                  child: InkWell(
                    onTap: _openSettings,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.offline_bolt_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'وضع التجربة نشط — اضغط هنا لربط نموذج مفتوح المصدر مجاني من الإنترنت',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onPrimaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: colors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    messages.isEmpty
                        ? (_isSearching &&
                                widget.controller.inChatSearchQuery
                                    .trim()
                                    .isNotEmpty
                            ? Center(
                                child: Text(
                                  'لا توجد رسائل تطابق "${widget.controller.inChatSearchQuery}".',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : _WelcomeView(
                                onPickPrompt: widget.controller.sendMessage,
                                onOpenSettings: _openSettings,
                              ))
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.only(top: 12, bottom: 24),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msg = messages[index];
                              return ChatBubble(
                                key: ValueKey(msg.id),
                                message: msg,
                                highlightQuery:
                                    widget.controller.inChatSearchQuery,
                                onRegenerate: msg.role.name == 'assistant'
                                    ? () => widget.controller
                                        .regenerateFromMessage(msg.id)
                                    : null,
                                onDelete: () =>
                                    widget.controller.deleteMessage(msg.id),
                                onOpenSettings: _openSettings,
                              );
                            },
                          ),
                    if (_showScrollDown && messages.isNotEmpty)
                      Positioned(
                        bottom: 12,
                        left: 16,
                        child: FloatingActionButton.small(
                          tooltip: 'الانتقال إلى آخر رسالة',
                          onPressed: () => _scrollToBottom(animated: true),
                          child: const Icon(Icons.keyboard_arrow_down_rounded),
                        ),
                      ),
                  ],
                ),
              ),
              MessageComposer(
                isGenerating: widget.controller.isGenerating,
                activeProviderLabel: preset.isDemo
                    ? 'وضع التجربة المحلي • ردود توضيحية بدون إنترنت'
                    : '${preset.name} • ${config.selectedModel}',
                onSend: widget.controller.sendMessage,
                onStop: widget.controller.stopGeneration,
              ),
            ],
          ),
        );
      },
    );
  }

  String _compactModel(String modelId) {
    final parts = modelId.split('/');
    return parts.isNotEmpty ? parts.last : modelId;
  }
}

class _WelcomeView extends StatelessWidget {
  final ValueChanged<String> onPickPrompt;
  final VoidCallback onOpenSettings;

  const _WelcomeView({
    required this.onPickPrompt,
    required this.onOpenSettings,
  });

  static const List<_StarterPrompt> _starters = [
    _StarterPrompt(
      icon: Icons.code_rounded,
      title: 'مثال برمجي بـ Python',
      prompt: 'اكتب لي مثال كود بايثون بسيط مع شرح طريقة عمله.',
    ),
    _StarterPrompt(
      icon: Icons.table_chart_outlined,
      title: 'خطة تعلم منظمة',
      prompt: 'اقترح عليّ خطة تعلم منظمة على شكل جدول لتطوير مهارات البرمجة.',
    ),
    _StarterPrompt(
      icon: Icons.auto_awesome_outlined,
      title: 'عرّفني بمميزاتك',
      prompt: 'ما أهم المميزات المتاحة حالياً في تطبيق حوار AI؟',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  Icons.forum_rounded,
                  size: 36,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'أهلاً بك في حوار AI',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'مساعدك الذكي الداعم للنماذج مفتوحة المصدر من الإنترنت والمحلية، مع حفظ كامل للمحادثات ودعم Markdown والأكواد.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.55,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              ..._starters.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      leading: Icon(s.icon, color: colors.primary),
                      title: Text(
                        s.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        s.prompt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => onPickPrompt(s.prompt),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onOpenSettings,
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('ربط نموذج مفتوح المصدر من الإعدادات'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarterPrompt {
  final IconData icon;
  final String title;
  final String prompt;

  const _StarterPrompt({
    required this.icon,
    required this.title,
    required this.prompt,
  });
}
