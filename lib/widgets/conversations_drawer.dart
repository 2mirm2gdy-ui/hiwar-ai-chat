import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../models/conversation.dart';
import '../state/chat_controller.dart';

/// القائمة الجانبية لإدارة المحادثات المتعددة والبحث فيها والتبديل بين الوضع الليلي والنهاري.
class ConversationsDrawer extends StatelessWidget {
  final ChatController controller;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenPersona;
  final Future<void> Function(Conversation conv) onExportConversation;

  const ConversationsDrawer({
    super.key,
    required this.controller,
    required this.onOpenSettings,
    required this.onOpenPersona,
    required this.onExportConversation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final items = controller.filteredConversations;
    final activeId = controller.activeConversation.id;
    final isDark = theme.brightness == Brightness.dark;

    return Drawer(
      width: 310,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.forum_rounded,
                      color: colors.onPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'حوار AI',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'شات بوت مفتوح المصدر',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                    icon: Icon(
                      isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    ),
                    onPressed: controller.cycleThemeMode,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    controller.newConversation();
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.add_comment_rounded, size: 19),
                  label: const Text('محادثة جديدة'),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: TextField(
                onChanged: controller.setDrawerSearchQuery,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'ابحث في المحادثات…',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const Divider(),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'لا توجد محادثات مطابقة للبحث.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final conv = items[index];
                        final selected = conv.id == activeId;
                        final dateStr = DateFormat('MM/dd HH:mm')
                            .format(conv.updatedAt);

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: ListTile(
                            selected: selected,
                            selectedTileColor:
                                colors.primaryContainer.withValues(alpha: 0.55),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: Icon(
                              selected
                                  ? Icons.chat_bubble_rounded
                                  : Icons.chat_bubble_outline_rounded,
                              size: 19,
                              color: selected
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            title: Text(
                              conv.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              '${conv.messages.length} رسالة • $dateStr',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded, size: 18),
                              tooltip: 'خيارات المحادثة',
                              onSelected: (action) {
                                switch (action) {
                                  case 'rename':
                                    _showRenameDialog(context, conv);
                                    break;
                                  case 'export':
                                    onExportConversation(conv);
                                    break;
                                  case 'delete':
                                    _confirmDelete(context, conv);
                                    break;
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'rename',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined, size: 18),
                                      SizedBox(width: 8),
                                      Text('إعادة تسمية'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'export',
                                  child: Row(
                                    children: [
                                      Icon(Icons.ios_share_rounded, size: 18),
                                      SizedBox(width: 8),
                                      Text('تصدير'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_outline_rounded, size: 18),
                                      SizedBox(width: 8),
                                      Text('حذف'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              controller.selectConversation(conv.id);
                              Navigator.pop(context);
                            },
                          ),
                        );
                      },
                    ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.psychology_alt_rounded),
              title: const Text('شخصية البوت لهذه المحادثة'),
              onTap: () {
                Navigator.pop(context);
                onOpenPersona();
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_rounded),
              title: const Text('الإعدادات والنماذج مفتوحة المصدر'),
              onTap: () {
                Navigator.pop(context);
                onOpenSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    Conversation conv,
  ) async {
    final textController = TextEditingController(text: conv.title);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة تسمية المحادثة'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'اكتب العنوان الجديد'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textController.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (result != null && result.trim().isNotEmpty) {
      await controller.renameConversation(conv.id, result);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Conversation conv) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المحادثة'),
        content: Text('هل تريد حذف "${conv.title}" نهائياً؟'),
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
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.deleteConversation(conv.id);
    }
  }
}
