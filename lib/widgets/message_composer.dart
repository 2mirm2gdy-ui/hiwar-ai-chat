import 'package:material_ui/material_ui.dart';

/// شريط كتابة الرسالة مع زر إرسال / إيقاف التوليد ودعم الأسطر المتعددة.
class MessageComposer extends StatefulWidget {
  final bool isGenerating;
  final String activeProviderLabel;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;

  const MessageComposer({
    super.key,
    required this.isGenerating,
    required this.activeProviderLabel,
    required this.onSend,
    required this.onStop,
  });

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final TextEditingController _controller = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
  }

  void _submit() {
    if (widget.isGenerating) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    widget.onSend(text);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.outlineVariant),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        MediaQuery.of(context).padding.bottom + 10,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          hintText: 'اكتب رسالتك هنا…',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  widget.isGenerating
                      ? Tooltip(
                          message: 'إيقاف التوليد',
                          child: IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: colors.error,
                              foregroundColor: colors.onError,
                              fixedSize: const Size(46, 46),
                            ),
                            onPressed: widget.onStop,
                            icon: const Icon(Icons.stop_rounded),
                          ),
                        )
                      : Tooltip(
                          message: 'إرسال',
                          child: IconButton.filled(
                            style: IconButton.styleFrom(
                              fixedSize: const Size(46, 46),
                            ),
                            onPressed: _hasText ? _submit : null,
                            icon: const Icon(Icons.send_rounded),
                          ),
                        ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                widget.activeProviderLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
