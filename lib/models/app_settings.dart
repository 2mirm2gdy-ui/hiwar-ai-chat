import 'package:material_ui/material_ui.dart';
import 'provider_config.dart';

/// قوالب جاهزة لشخصية البوت (System Prompt).
class PersonaPreset {
  final String name;
  final String prompt;
  final IconData icon;

  const PersonaPreset({
    required this.name,
    required this.prompt,
    required this.icon,
  });

  static const List<PersonaPreset> all = [
    PersonaPreset(
      name: 'مساعد عام',
      icon: Icons.auto_awesome_rounded,
      prompt:
          'أنت مساعد ذكي ومفيد تتحدث اللغة العربية بطلاقة ووضوح. قدّم إجابات دقيقة ومنظمة باستخدام Markdown عند الحاجة، واكتب الأكواد البرمجية داخل كتل code واضحة مع تحديد لغة البرمجة.',
    ),
    PersonaPreset(
      name: 'مبرمج خبير',
      icon: Icons.code_rounded,
      prompt:
          'أنت مهندس برمجيات خبير. ساعد المستخدم في كتابة كود نظيف وآمن وقابل للصيانة، اشرح السبب وراء الحلول، ونبّه لأي أخطاء محتملة. استخدم Markdown وكتل الأكواد دائماً مع تحديد لغة البرمجة.',
    ),
    PersonaPreset(
      name: 'كاتب ومترجم',
      icon: Icons.translate_rounded,
      prompt:
          'أنت كاتب محتوى محترف ومترجم متمرس بين العربية والإنجليزية. راعِ سلامة اللغة والأسلوب السلس، وقدّم بدائل صياغة عند الطلب.',
    ),
    PersonaPreset(
      name: 'معلم صبور',
      icon: Icons.school_rounded,
      prompt:
          'أنت معلم صبور ومبسط. اشرح المفاهيم الصعبة خطوة بخطوة بأمثلة واقعية من الحياة اليومية، وتأكد من تقديم ملخص سريع في نهاية كل شرح.',
    ),
  ];
}

class AppSettings {
  final ThemeMode themeMode;
  final String activeProviderId;
  final String defaultSystemPrompt;
  final double temperature;
  final int maxTokens;
  final bool streamingEnabled;
  final Map<String, ProviderConfig> providerConfigs;

  const AppSettings({
    required this.themeMode,
    required this.activeProviderId,
    required this.defaultSystemPrompt,
    required this.temperature,
    required this.maxTokens,
    required this.streamingEnabled,
    required this.providerConfigs,
  });

  factory AppSettings.defaults() {
    final configs = <String, ProviderConfig>{};
    for (final preset in AiProviderPreset.presets) {
      configs[preset.id] = ProviderConfig.fromPreset(preset);
    }
    return AppSettings(
      themeMode: ThemeMode.system,
      // يبدأ بوضع التجربة حتى يتمكن المستخدم من تجربة التطبيق فوراً،
      // ويمكنه التبديل بضغطة واحدة إلى OpenRouter أو Groq أو Ollama من الإعدادات.
      activeProviderId: AiProviderPreset.demoId,
      defaultSystemPrompt: PersonaPreset.all.first.prompt,
      temperature: 0.7,
      maxTokens: 2048,
      streamingEnabled: true,
      providerConfigs: configs,
    );
  }

  AiProviderPreset get activePreset => AiProviderPreset.byId(activeProviderId);

  ProviderConfig get activeConfig {
    return providerConfigs[activeProviderId] ??
        ProviderConfig.fromPreset(activePreset);
  }

  ProviderConfig configFor(String providerId) {
    return providerConfigs[providerId] ??
        ProviderConfig.fromPreset(AiProviderPreset.byId(providerId));
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? activeProviderId,
    String? defaultSystemPrompt,
    double? temperature,
    int? maxTokens,
    bool? streamingEnabled,
    Map<String, ProviderConfig>? providerConfigs,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      activeProviderId: activeProviderId ?? this.activeProviderId,
      defaultSystemPrompt: defaultSystemPrompt ?? this.defaultSystemPrompt,
      temperature: temperature ?? this.temperature,
      maxTokens: maxTokens ?? this.maxTokens,
      streamingEnabled: streamingEnabled ?? this.streamingEnabled,
      providerConfigs: providerConfigs ?? this.providerConfigs,
    );
  }

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'activeProviderId': activeProviderId,
    'defaultSystemPrompt': defaultSystemPrompt,
    'temperature': temperature,
    'maxTokens': maxTokens,
    'streamingEnabled': streamingEnabled,
    'providerConfigs': providerConfigs.map((k, v) => MapEntry(k, v.toJson())),
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final defaults = AppSettings.defaults();
    final themeName = json['themeMode'] as String? ?? 'system';
    final themeMode = ThemeMode.values.firstWhere(
      (t) => t.name == themeName,
      orElse: () => ThemeMode.system,
    );

    final mergedConfigs = Map<String, ProviderConfig>.from(defaults.providerConfigs);
    final rawConfigs = json['providerConfigs'];
    if (rawConfigs is Map<String, dynamic>) {
      for (final entry in rawConfigs.entries) {
        if (entry.value is Map<String, dynamic>) {
          mergedConfigs[entry.key] = ProviderConfig.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
    }

    final activeId = json['activeProviderId'] as String? ?? defaults.activeProviderId;

    return AppSettings(
      themeMode: themeMode,
      activeProviderId: mergedConfigs.containsKey(activeId)
          ? activeId
          : defaults.activeProviderId,
      defaultSystemPrompt: (json['defaultSystemPrompt'] as String?)?.trim().isNotEmpty == true
          ? json['defaultSystemPrompt'] as String
          : defaults.defaultSystemPrompt,
      temperature: (json['temperature'] as num?)?.toDouble().clamp(0.0, 2.0) ?? 0.7,
      maxTokens: (json['maxTokens'] as num?)?.toInt().clamp(128, 16384) ?? 2048,
      streamingEnabled: json['streamingEnabled'] as bool? ?? true,
      providerConfigs: mergedConfigs,
    );
  }
}
