import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';

/// فقاعة رسالة تدعم Markdown والجداول وكتل الأكواد (LTR) مع أزرار النسخ وإعادة التوليد والحذف.
class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final String highlightQuery;
  final VoidCallback? onRegenerate;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenSettings;

  const ChatBubble({
    super.key,
    required this.message,
    this.highlightQuery = '',
    this.onRegenerate,
    this.onDelete,
    this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == MessageRole.user;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final timeLabel = DateFormat('HH:mm').format(message.timestamp);
    final isHighlighted = highlightQuery.trim().isNotEmpty &&
        message.content.toLowerCase().contains(highlightQuery.trim().toLowerCase());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: [
          if (isUser) ...[
            _AvatarBadge(
              icon: Icons.person_rounded,
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment:
                    isUser ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  Container(
                    width: isUser ? null : double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: isUser ? 14 : 16,
                      vertical: isUser ? 11 : 13,
                    ),
                    decoration: BoxDecoration(
                      color: message.isError
                          ? colors.errorContainer
                          : (isUser ? colors.primary : colors.surface),
                      borderRadius: BorderRadiusDirectional.only(
                        topStart: Radius.circular(isUser ? 4 : 18),
                        topEnd: Radius.circular(isUser ? 18 : 4),
                        bottomStart: const Radius.circular(18),
                        bottomEnd: const Radius.circular(18),
                      ),
                      border: isUser || message.isError
                          ? null
                          : Border.all(
                              color: isHighlighted
                                  ? colors.primary
                                  : colors.outlineVariant,
                              width: isHighlighted ? 1.8 : 1,
                            ),
                      boxShadow: isHighlighted
                          ? [
                              BoxShadow(
                                color: colors.primary.withValues(alpha: 0.16),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                    child: isUser
                        ? SelectableText(
                            message.content,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: colors.onPrimary,
                              height: 1.5,
                            ),
                          )
                        : _buildAssistantBody(context),
                  ),
                  const SizedBox(height: 4),
                  _buildFooter(context, isUser, timeLabel),
                ],
              ),
            ),
          ),
          if (!isUser) ...[
            const SizedBox(width: 8),
            _AvatarBadge(
              icon: message.isError
                  ? Icons.error_outline_rounded
                  : Icons.auto_awesome_rounded,
              backgroundColor: message.isError
                  ? colors.errorContainer
                  : colors.primaryContainer,
              foregroundColor: message.isError
                  ? colors.onErrorContainer
                  : colors.onPrimaryContainer,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAssistantBody(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (message.content.isEmpty && message.isStreaming) {
      return const _StreamingDots();
    }

    final textColor =
        message.isError ? colors.onErrorContainer : colors.onSurface;
    final styleSheet = _buildMarkdownStyleSheet(context, textColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MarkdownBody(
          data: message.content,
          selectable: true,
          styleSheet: styleSheet,
          builders: {
            'code': _CodeBlockBuilder(
              inlineBackground: colors.surfaceContainerHighest,
              inlineTextColor: textColor,
            ),
          },
          onTapLink: (text, href, title) {
            if (href == null || href.isEmpty) return;
            Clipboard.setData(ClipboardData(text: href));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('تم نسخ الرابط: $href')),
            );
          },
        ),
        if (message.isStreaming) ...[
          const SizedBox(height: 8),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: _StreamingDots(compact: true),
          ),
        ],
        if (message.isError && onOpenSettings != null) ...[
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_rounded, size: 18),
              label: const Text('فتح الإعدادات'),
            ),
          ),
        ],
      ],
    );
  }

  MarkdownStyleSheet _buildMarkdownStyleSheet(
    BuildContext context,
    Color textColor,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final baseBody = (theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 15))
        .copyWith(color: textColor, height: 1.62, fontSize: 15);

    return MarkdownStyleSheet(
      p: baseBody,
      h1: baseBody.copyWith(fontSize: 21, fontWeight: FontWeight.bold, height: 1.4),
      h2: baseBody.copyWith(fontSize: 18.5, fontWeight: FontWeight.bold, height: 1.4),
      h3: baseBody.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700, height: 1.4),
      strong: baseBody.copyWith(fontWeight: FontWeight.w700),
      em: baseBody.copyWith(fontStyle: FontStyle.italic),
      listBullet: baseBody.copyWith(color: colors.primary, fontWeight: FontWeight.bold),
      blockquote: baseBody.copyWith(
        color: textColor.withValues(alpha: 0.88),
        fontSize: 14,
      ),
      blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      blockquoteDecoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
        border: BorderDirectional(
          start: BorderSide(color: colors.primary, width: 3.5),
        ),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.outlineVariant, width: 1),
        ),
      ),
      tableHead: baseBody.copyWith(fontWeight: FontWeight.bold, fontSize: 13.5),
      tableBody: baseBody.copyWith(fontSize: 13.5),
      tableBorder: TableBorder.all(color: colors.outlineVariant, width: 1),
      tableCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      codeblockPadding: EdgeInsets.zero,
      codeblockDecoration: const BoxDecoration(),
      a: baseBody.copyWith(
        color: colors.primary,
        decoration: TextDecoration.underline,
      ),
      pPadding: const EdgeInsets.only(bottom: 4),
    );
  }

  Widget _buildFooter(BuildContext context, bool isUser, String timeLabel) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Wrap(
      spacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            timeLabel,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
        ),
        if (!isUser && message.modelId != null && !message.isError)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              _shortModelName(message.modelId!),
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (message.content.isNotEmpty && !message.isStreaming)
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: const EdgeInsets.all(4),
            iconSize: 15,
            tooltip: 'نسخ الرسالة',
            icon: Icon(Icons.copy_rounded, color: muted),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: message.content));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم نسخ نص الرسالة'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        if (!isUser && !message.isStreaming && onRegenerate != null)
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: const EdgeInsets.all(4),
            iconSize: 16,
            tooltip: 'إعادة توليد الرد',
            icon: Icon(Icons.refresh_rounded, color: muted),
            onPressed: onRegenerate,
          ),
        if (!message.isStreaming && onDelete != null)
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: const EdgeInsets.all(4),
            iconSize: 15,
            tooltip: 'حذف الرسالة',
            icon: Icon(Icons.delete_outline_rounded, color: muted),
            onPressed: onDelete,
          ),
      ],
    );
  }

  String _shortModelName(String modelId) {
    final parts = modelId.split('/');
    final name = parts.length > 1 ? parts.last : modelId;
    return name.length > 26 ? '${name.substring(0, 26)}…' : name;
  }
}

class _AvatarBadge extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const _AvatarBadge({
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 17, color: foregroundColor),
    );
  }
}

/// منشئ مخصص للأكواد: كتل الكود تُعرض LTR مع شريط علوي باسم اللغة وزر نسخ.
class _CodeBlockBuilder extends MarkdownElementBuilder {
  final Color inlineBackground;
  final Color inlineTextColor;

  _CodeBlockBuilder({
    required this.inlineBackground,
    required this.inlineTextColor,
  });

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final text = element.textContent;
    final classAttr = element.attributes['class'] ?? '';
    final isBlock = classAttr.startsWith('language-') || text.contains('\n');

    if (!isBlock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: BoxDecoration(
          color: inlineBackground,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 13.5,
            color: inlineTextColor,
          ),
        ),
      );
    }

    final language = classAttr.startsWith('language-')
        ? classAttr.substring('language-'.length).trim()
        : 'code';

    return _CodeBlockCard(
      language: language.isEmpty ? 'code' : language,
      code: text.endsWith('\n') ? text.substring(0, text.length - 1) : text,
    );
  }
}

class _CodeBlockCard extends StatefulWidget {
  final String language;
  final String code;

  const _CodeBlockCard({required this.language, required this.code});

  @override
  State<_CodeBlockCard> createState() => _CodeBlockCardState();
}

class _CodeBlockCardState extends State<_CodeBlockCard> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF263348)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: const Color(0xFF1E293B),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Text(
                    widget.language.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: _copy,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _copied ? Icons.check_rounded : Icons.copy_rounded,
                            size: 14,
                            color: _copied
                                ? const Color(0xFF2DD4BF)
                                : const Color(0xFFCBD5E1),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _copied ? 'تم النسخ' : 'نسخ',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: _copied
                                  ? const Color(0xFF2DD4BF)
                                  : const Color(0xFFCBD5E1),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(14),
              child: SelectableText(
                widget.code,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13.2,
                  height: 1.55,
                  color: Color(0xFFE2E8F0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreamingDots extends StatefulWidget {
  final bool compact;

  const _StreamingDots({this.compact = false});

  @override
  State<_StreamingDots> createState() => _StreamingDotsState();
}

class _StreamingDotsState extends State<_StreamingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final size = widget.compact ? 6.0 : 8.0;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final t = (_controller.value - index * 0.2) % 1.0;
            final opacity = (t < 0.5 ? t * 2 : (1 - t) * 2).clamp(0.25, 1.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
