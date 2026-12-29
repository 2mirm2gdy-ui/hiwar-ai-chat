/// تعريف مزود نماذج مفتوحة المصدر (متوافق مع OpenAI Chat Completions API).
class AiProviderPreset {
  final String id;
  final String name;
  final String subtitle;
  final String defaultBaseUrl;
  final bool requiresApiKey;
  final bool isDemo;
  final bool supportsModelFetch;
  final String keyHelpUrl;
  final String keyHint;
  final List<AiModelOption> defaultModels;

  const AiProviderPreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.defaultBaseUrl,
    required this.requiresApiKey,
    this.isDemo = false,
    this.supportsModelFetch = true,
    this.keyHelpUrl = '',
    this.keyHint = 'أدخل مفتاح API هنا',
    required this.defaultModels,
  });

  static const String demoId = 'demo_offline';
  static const String openRouterId = 'openrouter';
  static const String groqId = 'groq';
  static const String huggingFaceId = 'huggingface';
  static const String pollinationsId = 'pollinations';
  static const String ollamaId = 'ollama_local';
  static const String customId = 'custom';

  static const List<AiProviderPreset> presets = [
    AiProviderPreset(
      id: openRouterId,
      name: 'OpenRouter (مجاني)',
      subtitle: 'بوابة موحدة لأفضل النماذج مفتوحة المصدر المجانية (:free)',
      defaultBaseUrl: 'https://openrouter.ai/api/v1',
      requiresApiKey: true,
      keyHelpUrl: 'https://openrouter.ai/keys',
      keyHint: 'sk-or-v1-...',
      defaultModels: [
        AiModelOption(
          id: 'openrouter/free',
          label: 'توجيه تلقائي مجاني (Auto Free)',
        ),
        AiModelOption(
          id: 'google/gemma-4-31b-it:free',
          label: 'Gemma 4 31B Instruct (مجاني)',
        ),
        AiModelOption(
          id: 'google/gemma-4-26b-a4b-it:free',
          label: 'Gemma 4 26B A4B (مجاني)',
        ),
        AiModelOption(
          id: 'nvidia/nemotron-3-ultra-550b-a55b:free',
          label: 'Nemotron 3 Ultra (مجاني)',
        ),
        AiModelOption(
          id: 'z-ai/glm-5.3:free',
          label: 'GLM 5.3 (مجاني)',
        ),
      ],
    ),
    AiProviderPreset(
      id: groqId,
      name: 'Groq (سريع ومجاني)',
      subtitle: 'استجابة فائقة السرعة لنماذج مفتوحة الوزن بخطة مجانية',
      defaultBaseUrl: 'https://api.groq.com/openai/v1',
      requiresApiKey: true,
      keyHelpUrl: 'https://console.groq.com/keys',
      keyHint: 'gsk_...',
      defaultModels: [
        AiModelOption(
          id: 'openai/gpt-oss-120b',
          label: 'GPT-OSS 120B (مفتوح الوزن)',
        ),
        AiModelOption(
          id: 'openai/gpt-oss-20b',
          label: 'GPT-OSS 20B (سريع وخفيف)',
        ),
      ],
    ),
    AiProviderPreset(
      id: huggingFaceId,
      name: 'Hugging Face Router',
      subtitle: 'الوصول لنماذج Hugging Face مفتوحة المصدر عبر OpenAI API',
      defaultBaseUrl: 'https://router.huggingface.co/v1',
      requiresApiKey: true,
      keyHelpUrl: 'https://huggingface.co/settings/tokens',
      keyHint: 'hf_...',
      defaultModels: [
        AiModelOption(
          id: 'deepseek-ai/DeepSeek-R1',
          label: 'DeepSeek R1',
        ),
        AiModelOption(
          id: 'Qwen/Qwen2.5-72B-Instruct',
          label: 'Qwen 2.5 72B Instruct',
        ),
        AiModelOption(
          id: 'meta-llama/Llama-3.3-70B-Instruct',
          label: 'Llama 3.3 70B Instruct',
        ),
      ],
    ),
    AiProviderPreset(
      id: pollinationsId,
      name: 'Pollinations.ai',
      subtitle: 'منصة ذكاء اصطناعي مفتوحة المصدر متوافقة مع OpenAI',
      defaultBaseUrl: 'https://gen.pollinations.ai/v1',
      requiresApiKey: false,
      keyHelpUrl: 'https://enter.pollinations.ai',
      keyHint: 'اختياري (أو أدخل مفتاح Pollinations)',
      defaultModels: [
        AiModelOption(id: 'openai', label: 'الافتراضي (Auto / OpenAI)'),
        AiModelOption(id: 'deepseek', label: 'DeepSeek'),
        AiModelOption(id: 'mistral', label: 'Mistral'),
      ],
    ),
    AiProviderPreset(
      id: ollamaId,
      name: 'Ollama / LM Studio (محلي)',
      subtitle: 'شغّل النماذج محلياً على جهازك أو شبكتك بدون إنترنت أو مفاتيح',
      defaultBaseUrl: 'http://10.0.2.2:11434/v1',
      requiresApiKey: false,
      keyHint: 'غير مطلوب عادةً للخادم المحلي',
      defaultModels: [
        AiModelOption(id: 'qwen2.5:7b', label: 'Qwen 2.5 7B'),
        AiModelOption(id: 'gemma3:4b', label: 'Gemma 3 4B'),
        AiModelOption(id: 'llama3.2:3b', label: 'Llama 3.2 3B'),
      ],
    ),
    AiProviderPreset(
      id: customId,
      name: 'خادم مخصص (OpenAI-Compatible)',
      subtitle: 'اربط أي خادم مفتوح المصدر مثل vLLM أو LocalAI أو llama.cpp',
      defaultBaseUrl: 'https://your-server.example.com/v1',
      requiresApiKey: false,
      keyHint: 'اختياري حسب إعدادات خادمك',
      defaultModels: [
        AiModelOption(id: 'default', label: 'default'),
      ],
    ),
    AiProviderPreset(
      id: demoId,
      name: 'وضع التجربة (بدون إنترنت)',
      subtitle: 'ردود توضيحية محلية لتجربة واجهة التطبيق وتنسيق Markdown فوراً',
      defaultBaseUrl: '',
      requiresApiKey: false,
      isDemo: true,
      supportsModelFetch: false,
      defaultModels: [
        AiModelOption(
          id: 'hiwar-demo-local',
          label: 'مساعد تجريبي محلي',
        ),
      ],
    ),
  ];

  static AiProviderPreset byId(String id) {
    return presets.firstWhere(
      (p) => p.id == id,
      orElse: () => presets.first,
    );
  }
}

class AiModelOption {
  final String id;
  final String label;

  const AiModelOption({required this.id, required this.label});

  Map<String, dynamic> toJson() => {'id': id, 'label': label};

  factory AiModelOption.fromJson(Map<String, dynamic> json) => AiModelOption(
    id: json['id'] as String? ?? '',
    label: json['label'] as String? ?? (json['id'] as String? ?? ''),
  );
}

/// إعدادات المستخدم المحفوظة لمزود معيّن.
class ProviderConfig {
  final String providerId;
  final String baseUrl;
  final String apiKey;
  final String selectedModel;
  final List<AiModelOption> discoveredModels;

  const ProviderConfig({
    required this.providerId,
    required this.baseUrl,
    required this.apiKey,
    required this.selectedModel,
    this.discoveredModels = const [],
  });

  factory ProviderConfig.fromPreset(AiProviderPreset preset) {
    return ProviderConfig(
      providerId: preset.id,
      baseUrl: preset.defaultBaseUrl,
      apiKey: '',
      selectedModel: preset.defaultModels.first.id,
    );
  }

  List<AiModelOption> get availableModels {
    final preset = AiProviderPreset.byId(providerId);
    final seen = <String>{};
    final result = <AiModelOption>[];

    for (final m in [...preset.defaultModels, ...discoveredModels]) {
      if (m.id.isNotEmpty && seen.add(m.id)) {
        result.add(m);
      }
    }
    if (selectedModel.isNotEmpty && seen.add(selectedModel)) {
      result.insert(0, AiModelOption(id: selectedModel, label: selectedModel));
    }
    return result;
  }

  ProviderConfig copyWith({
    String? baseUrl,
    String? apiKey,
    String? selectedModel,
    List<AiModelOption>? discoveredModels,
  }) {
    return ProviderConfig(
      providerId: providerId,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      selectedModel: selectedModel ?? this.selectedModel,
      discoveredModels: discoveredModels ?? this.discoveredModels,
    );
  }

  Map<String, dynamic> toJson() => {
    'providerId': providerId,
    'baseUrl': baseUrl,
    'apiKey': apiKey,
    'selectedModel': selectedModel,
    'discoveredModels': discoveredModels.map((m) => m.toJson()).toList(),
  };

  factory ProviderConfig.fromJson(Map<String, dynamic> json) {
    final id = json['providerId'] as String? ?? AiProviderPreset.openRouterId;
    final preset = AiProviderPreset.byId(id);
    final rawModels = json['discoveredModels'] as List<dynamic>? ?? const [];
    return ProviderConfig(
      providerId: id,
      baseUrl: (json['baseUrl'] as String?)?.isNotEmpty == true
          ? json['baseUrl'] as String
          : preset.defaultBaseUrl,
      apiKey: json['apiKey'] as String? ?? '',
      selectedModel: (json['selectedModel'] as String?)?.isNotEmpty == true
          ? json['selectedModel'] as String
          : preset.defaultModels.first.id,
      discoveredModels: rawModels
          .whereType<Map<String, dynamic>>()
          .map(AiModelOption.fromJson)
          .where((m) => m.id.isNotEmpty)
          .toList(),
    );
  }
}
