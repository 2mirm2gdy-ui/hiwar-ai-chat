import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/provider_config.dart';
import '../state/chat_controller.dart';

/// شاشة الإعدادات: اختيار مزود مفتوح المصدر، جلب النماذج من الإنترنت،
/// تخصيص شخصية البوت (System Prompt)، المظهر، ومعاملات التوليد.
class SettingsScreen extends StatefulWidget {
  final ChatController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _baseUrlController;
  late final TextEditingController _apiKeyController;
  late final TextEditingController _customModelController;
  late final TextEditingController _systemPromptController;
  bool _obscureApiKey = true;

  @override
  void initState() {
    super.initState();
    final settings = widget.controller.settings;
    final config = settings.activeConfig;
    _baseUrlController = TextEditingController(text: config.baseUrl);
    _apiKeyController = TextEditingController(text: config.apiKey);
    _customModelController = TextEditingController(text: config.selectedModel);
    _systemPromptController =
        TextEditingController(text: settings.defaultSystemPrompt);
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _customModelController.dispose();
    _systemPromptController.dispose();
    super.dispose();
  }

  void _syncFieldsForProvider(String providerId) {
    final config = widget.controller.settings.configFor(providerId);
    _baseUrlController.text = config.baseUrl;
    _apiKeyController.text = config.apiKey;
    _customModelController.text = config.selectedModel;
  }

  Future<void> _saveCurrentProviderFields() async {
    final activeId = widget.controller.settings.activeProviderId;
    final current = widget.controller.settings.configFor(activeId);
    final updated = current.copyWith(
      baseUrl: _baseUrlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
      selectedModel: _customModelController.text.trim().isNotEmpty
          ? _customModelController.text.trim()
          : current.selectedModel,
    );
    await widget.controller.updateProviderConfig(updated);
  }

  Future<void> _fetchLiveModels() async {
    await _saveCurrentProviderFields();
    final activeId = widget.controller.settings.activeProviderId;
    try {
      final models = await widget.controller.fetchModelsForProvider(activeId);
      if (!mounted) return;
      _customModelController.text =
          widget.controller.settings.activeConfig.selectedModel;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم جلب ${models.length} نموذجاً متاحاً بنجاح.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _saveSystemPrompt() async {
    final prompt = _systemPromptController.text.trim();
    if (prompt.isEmpty) return;
    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(defaultSystemPrompt: prompt),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ شخصية البوت الافتراضية')),
    );
  }

  Future<void> _confirmResetAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح جميع البيانات'),
        content: const Text(
          'سيتم حذف كل المحادثات والإعدادات المحفوظة بما في ذلك مفاتيح API. هل أنت متأكد؟',
        ),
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
            child: const Text('مسح الكل'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await widget.controller.clearAllData();
      _syncFieldsForProvider(widget.controller.settings.activeProviderId);
      _systemPromptController.text =
          widget.controller.settings.defaultSystemPrompt;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت إعادة تعيين التطبيق بنجاح')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final settings = widget.controller.settings;
        final preset = settings.activePreset;
        final config = settings.activeConfig;
        final models = config.availableModels;
        final dropdownValue =
            models.any((m) => m.id == config.selectedModel)
                ? config.selectedModel
                : models.first.id;

        return Scaffold(
          appBar: AppBar(
            title: const Text('الإعدادات والنماذج'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              _SectionTitle(
                icon: Icons.hub_rounded,
                title: 'مزود الذكاء الاصطناعي مفتوح المصدر',
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey(settings.activeProviderId),
                        initialValue: settings.activeProviderId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'اختر المزود',
                          prefixIcon: Icon(Icons.cloud_outlined),
                        ),
                        items: AiProviderPreset.presets.map((p) {
                          return DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              p.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (newId) async {
                          if (newId == null) return;
                          await _saveCurrentProviderFields();
                          await widget.controller.setActiveProvider(newId);
                          _syncFieldsForProvider(newId);
                        },
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    preset.subtitle,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  if (preset.keyHelpUrl.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    InkWell(
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: preset.keyHelpUrl),
                                        );
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'تم نسخ رابط المفتاح: ${preset.keyHelpUrl}',
                                            ),
                                          ),
                                        );
                                      },
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.link_rounded,
                                            size: 15,
                                            color: colors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'نسخ رابط الحصول على المفتاح: ${preset.keyHelpUrl}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colors.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!preset.isDemo) ...[
                        const SizedBox(height: 14),
                        TextField(
                          controller: _baseUrlController,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'رابط الخادم (Base URL)',
                            prefixIcon: Icon(Icons.dns_outlined),
                          ),
                          onChanged: (_) => _saveCurrentProviderFields(),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _apiKeyController,
                          obscureText: _obscureApiKey,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: preset.requiresApiKey
                                ? 'مفتاح API (مطلوب لهذا المزود)'
                                : 'مفتاح API (اختياري)',
                            hintText: preset.keyHint,
                            prefixIcon: const Icon(Icons.key_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscureApiKey ? 'إظهار' : 'إخفاء',
                              icon: Icon(
                                _obscureApiKey
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscureApiKey = !_obscureApiKey,
                                );
                              },
                            ),
                          ),
                          onChanged: (_) => _saveCurrentProviderFields(),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: ValueKey('${preset.id}_$dropdownValue'),
                          initialValue: dropdownValue,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'النموذج النشط',
                            prefixIcon: Icon(Icons.memory_rounded),
                          ),
                          items: models.map((m) {
                            return DropdownMenuItem(
                              value: m.id,
                              child: Text(
                                m.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (modelId) async {
                            if (modelId == null) return;
                            _customModelController.text = modelId;
                            await _saveCurrentProviderFields();
                          },
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _customModelController,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'معرّف نموذج مخصص (Model ID)',
                            prefixIcon: Icon(Icons.tune_rounded),
                          ),
                          onChanged: (_) => _saveCurrentProviderFields(),
                        ),
                        if (preset.supportsModelFetch) ...[
                          const SizedBox(height: 12),
                          FilledButton.tonalIcon(
                            onPressed: widget.controller.isFetchingModels
                                ? null
                                : _fetchLiveModels,
                            icon: widget.controller.isFetchingModels
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded),
                            label: Text(
                              widget.controller.isFetchingModels
                                  ? 'جارٍ جلب النماذج…'
                                  : 'جلب النماذج المتاحة من الإنترنت',
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionTitle(
                icon: Icons.psychology_alt_rounded,
                title: 'شخصية البوت الافتراضية (System Prompt)',
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: PersonaPreset.all.map((p) {
                          return ActionChip(
                            avatar: Icon(p.icon, size: 17),
                            label: Text(p.name),
                            onPressed: () {
                              _systemPromptController.text = p.prompt;
                              _saveSystemPrompt();
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _systemPromptController,
                        minLines: 3,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          labelText: 'تعليمات النظام',
                          hintText: 'اكتب كيف تريد أن يتصرف البوت…',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton.icon(
                          onPressed: _saveSystemPrompt,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('حفظ الشخصية'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionTitle(
                icon: Icons.tune_rounded,
                title: 'إعدادات التوليد',
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('درجة الإبداع (Temperature)'),
                          const Spacer(),
                          Text(
                            settings.temperature.toStringAsFixed(1),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.temperature,
                        min: 0.0,
                        max: 1.5,
                        divisions: 15,
                        onChanged: (v) {
                          widget.controller.updateSettings(
                            settings.copyWith(temperature: v),
                          );
                        },
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Text('الحد الأقصى للرد (Max Tokens)'),
                          const Spacer(),
                          Text(
                            '${settings.maxTokens}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.maxTokens.toDouble(),
                        min: 256,
                        max: 8192,
                        divisions: 31,
                        onChanged: (v) {
                          widget.controller.updateSettings(
                            settings.copyWith(maxTokens: v.round()),
                          );
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('عرض الرد تدريجياً (Streaming)'),
                        subtitle: const Text('يظهر النص كلمة بكلمة أثناء التوليد'),
                        value: settings.streamingEnabled,
                        onChanged: (val) {
                          widget.controller.updateSettings(
                            settings.copyWith(streamingEnabled: val),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionTitle(
                icon: Icons.palette_outlined,
                title: 'المظهر',
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded),
                        label: Text('النظام'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded),
                        label: Text('نهاري'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded),
                        label: Text('ليلي'),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (sel) {
                      widget.controller.setThemeMode(sel.first);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.error,
                  side: BorderSide(color: colors.error.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _confirmResetAll,
                icon: const Icon(Icons.delete_forever_rounded),
                label: const Text('مسح جميع المحادثات والإعدادات'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 19, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
