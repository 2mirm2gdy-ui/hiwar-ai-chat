import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/provider_config.dart';

class ChatApiException implements Exception {
  final String message;
  final int? statusCode;

  const ChatApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// عميل موحد للاتصال بواجهات النماذج مفتوحة المصدر المتوافقة مع OpenAI API
/// (OpenRouter, Groq, Hugging Face Router, Pollinations, Ollama, LM Studio, إلخ).
class ChatApiService {
  http.Client? _activeClient;
  bool _cancelled = false;

  void cancelActiveRequest() {
    _cancelled = true;
    _activeClient?.close();
    _activeClient = null;
  }

  /// إرسال المحادثة واستقبال الرد بشكل تدريجي (Streaming SSE) أو كامل.
  Stream<String> streamChatCompletion({
    required AiProviderPreset preset,
    required ProviderConfig config,
    required List<ChatMessage> history,
    required String systemPrompt,
    required double temperature,
    required int maxTokens,
    required bool streaming,
  }) async* {
    _cancelled = false;

    if (preset.isDemo) {
      yield* _streamDemoReply(history, systemPrompt);
      return;
    }

    final baseUrl = _normalizeBaseUrl(config.baseUrl);
    if (baseUrl.isEmpty) {
      throw const ChatApiException(
        'رابط الخادم (Base URL) غير محدد. افتح الإعدادات وأدخل رابط الخادم.',
      );
    }

    if (preset.requiresApiKey && config.apiKey.trim().isEmpty) {
      throw ChatApiException(
        'المزود "${preset.name}" يتطلب مفتاح API مجاني. افتح الإعدادات لإضافة المفتاح أو اختر وضع التجربة / Ollama المحلي.',
      );
    }

    final messages = _buildPayloadMessages(history, systemPrompt);
    final uri = Uri.parse('$baseUrl/chat/completions');
    final headers = _buildHeaders(preset, config.apiKey);

    final body = jsonEncode({
      'model': config.selectedModel.trim(),
      'messages': messages,
      'temperature': temperature,
      'max_tokens': maxTokens,
      'stream': streaming,
    });

    final client = http.Client();
    _activeClient = client;

    try {
      if (!streaming) {
        final response = await client
            .post(uri, headers: headers, body: body)
            .timeout(const Duration(seconds: 90));

        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw _mapHttpError(response.statusCode, utf8.decode(response.bodyBytes, allowMalformed: true));
        }

        final decoded = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
        final content = _extractContentFromCompletion(decoded);
        if (content.isEmpty) {
          throw const ChatApiException('وصل رد فارغ من النموذج. جرّب نموذجاً آخر.');
        }
        yield content;
        return;
      }

      final request = http.Request('POST', uri)
        ..headers.addAll(headers)
        ..body = body;

      final streamedResponse = await client
          .send(request)
          .timeout(const Duration(seconds: 90));

      if (streamedResponse.statusCode < 200 || streamedResponse.statusCode >= 300) {
        final errBody = await streamedResponse.stream.bytesToString();
        throw _mapHttpError(streamedResponse.statusCode, errBody);
      }

      final contentType = streamedResponse.headers['content-type'] ?? '';
      // بعض الخوادم تعيد JSON عادي حتى مع طلب stream=true
      if (!contentType.contains('text/event-stream')) {
        final raw = await streamedResponse.stream.bytesToString();
        try {
          final decoded = jsonDecode(raw);
          final content = _extractContentFromCompletion(decoded);
          if (content.isNotEmpty) {
            yield content;
            return;
          }
        } catch (_) {
          // نكمل في معالجة السطور أدناه
        }
      }

      var receivedAny = false;
      final lines = streamedResponse.stream
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter());

      await for (final line in lines) {
        if (_cancelled) break;
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith(':')) continue;
        if (!trimmed.startsWith('data:')) continue;

        final payload = trimmed.substring(5).trim();
        if (payload == '[DONE]') break;

        try {
          final decoded = jsonDecode(payload) as Map<String, dynamic>;
          final error = decoded['error'];
          if (error != null) {
            final msg = error is Map ? (error['message']?.toString() ?? error.toString()) : error.toString();
            throw ChatApiException('خطأ من الخادم: $msg');
          }
          final delta = _extractDeltaText(decoded);
          if (delta.isNotEmpty) {
            receivedAny = true;
            yield delta;
          }
        } on ChatApiException {
          rethrow;
        } catch (_) {
          // تجاهل أي حزمة جزئية غير قياسية
        }
      }

      if (!receivedAny && !_cancelled) {
        throw const ChatApiException(
          'لم يُرجع النموذج أي نص. قد يكون النموذج مشغولاً أو غير متاح حالياً.',
        );
      }
    } on ChatApiException {
      rethrow;
    } on TimeoutException {
      throw const ChatApiException(
        'انتهت مهلة الاتصال بالخادم. تحقق من الإنترنت أو جرّب نموذجاً أسرع.',
      );
    } on http.ClientException catch (e) {
      if (_cancelled) return;
      throw ChatApiException(
        'تعذّر الاتصال بالخادم: ${e.message}. تأكد من اتصال الإنترنت وصحة الرابط.',
      );
    } catch (e) {
      if (_cancelled) return;
      throw ChatApiException('حدث خطأ غير متوقع أثناء الاتصال: $e');
    } finally {
      if (identical(_activeClient, client)) {
        _activeClient = null;
      }
      client.close();
    }
  }

  /// جلب قائمة النماذج المتاحة مباشرة من الإنترنت (GET /models).
  Future<List<AiModelOption>> fetchModels({
    required AiProviderPreset preset,
    required ProviderConfig config,
  }) async {
    if (!preset.supportsModelFetch || preset.isDemo) {
      return preset.defaultModels;
    }

    final baseUrl = _normalizeBaseUrl(config.baseUrl);
    if (baseUrl.isEmpty) {
      throw const ChatApiException('أدخل رابط الخادم أولاً قبل جلب النماذج.');
    }

    final uri = Uri.parse('$baseUrl/models');
    final headers = _buildHeaders(preset, config.apiKey);

    try {
      final response = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 25));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _mapHttpError(
          response.statusCode,
          utf8.decode(response.bodyBytes, allowMalformed: true),
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
      List<dynamic> rawList = const [];
      if (decoded is Map<String, dynamic> && decoded['data'] is List) {
        rawList = decoded['data'] as List<dynamic>;
      } else if (decoded is List) {
        rawList = decoded;
      }

      final models = <AiModelOption>[];
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          final id = (item['id'] ?? item['name'] ?? '').toString().trim();
          if (id.isEmpty) continue;
          final rawName = (item['name'] ?? id).toString().trim();
          final label = rawName.isNotEmpty ? rawName : id;
          models.add(AiModelOption(id: id, label: label));
        } else if (item is String && item.trim().isNotEmpty) {
          final id = item.trim();
          models.add(AiModelOption(id: id, label: id));
        }
      }

      // في OpenRouter نضع النماذج المجانية (:free) في المقدمة ليسهل اختيارها.
      if (preset.id == AiProviderPreset.openRouterId) {
        final freeModels = models
            .where((m) => m.id.endsWith(':free') || m.id == 'openrouter/free')
            .toList()
          ..sort((a, b) => a.label.compareTo(b.label));
        if (freeModels.isNotEmpty) {
          return freeModels;
        }
      }

      models.sort((a, b) => a.id.compareTo(b.id));
      if (models.isEmpty) {
        throw const ChatApiException('لم يعثر الخادم على أي نماذج متاحة.');
      }
      return models;
    } on ChatApiException {
      rethrow;
    } on TimeoutException {
      throw const ChatApiException('انتهت مهلة جلب قائمة النماذج.');
    } catch (e) {
      throw ChatApiException('تعذّر جلب النماذج: $e');
    }
  }

  List<Map<String, String>> _buildPayloadMessages(
    List<ChatMessage> history,
    String systemPrompt,
  ) {
    final result = <Map<String, String>>[];
    if (systemPrompt.trim().isNotEmpty) {
      result.add({'role': 'system', 'content': systemPrompt.trim()});
    }
    for (final msg in history) {
      if (msg.isError || msg.content.trim().isEmpty) continue;
      if (msg.role == MessageRole.system) continue;
      result.add({
        'role': msg.role == MessageRole.assistant ? 'assistant' : 'user',
        'content': msg.content,
      });
    }
    return result;
  }

  Map<String, String> _buildHeaders(AiProviderPreset preset, String apiKey) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream, application/json',
    };
    final key = apiKey.trim();
    if (key.isNotEmpty) {
      headers['Authorization'] = 'Bearer $key';
    }
    if (preset.id == AiProviderPreset.openRouterId) {
      headers['HTTP-Referer'] = 'https://hiwar-chat.local';
      headers['X-Title'] = 'Hiwar AI Chat';
    }
    return headers;
  }

  String _normalizeBaseUrl(String raw) {
    var url = raw.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (url.endsWith('/chat/completions')) {
      url = url.substring(0, url.length - '/chat/completions'.length);
    }
    return url;
  }

  String _extractContentFromCompletion(dynamic decoded) {
    if (decoded is! Map<String, dynamic>) return '';
    final choices = decoded['choices'];
    if (choices is List && choices.isNotEmpty) {
      final first = choices.first;
      if (first is Map<String, dynamic>) {
        final message = first['message'];
        if (message is Map<String, dynamic>) {
          return _contentFieldToString(message['content']);
        }
        if (first['text'] is String) {
          return first['text'] as String;
        }
      }
    }
    return '';
  }

  String _extractDeltaText(Map<String, dynamic> decoded) {
    final choices = decoded['choices'];
    if (choices is List && choices.isNotEmpty) {
      final first = choices.first;
      if (first is Map<String, dynamic>) {
        final delta = first['delta'];
        if (delta is Map<String, dynamic>) {
          return _contentFieldToString(delta['content']);
        }
        final message = first['message'];
        if (message is Map<String, dynamic>) {
          return _contentFieldToString(message['content']);
        }
      }
    }
    return '';
  }

  String _contentFieldToString(dynamic content) {
    if (content is String) return content;
    if (content is List) {
      return content
          .whereType<Map<String, dynamic>>()
          .map((part) => part['text']?.toString() ?? '')
          .join();
    }
    return '';
  }

  ChatApiException _mapHttpError(int statusCode, String body) {
    String detail = '';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map && err['message'] != null) {
          detail = err['message'].toString();
        } else if (err is String) {
          detail = err;
        } else if (decoded['message'] != null) {
          detail = decoded['message'].toString();
        }
      }
    } catch (_) {
      if (body.length < 180) detail = body.trim();
    }

    final suffix = detail.isNotEmpty ? '\n($detail)' : '';
    switch (statusCode) {
      case 401:
      case 403:
        return ChatApiException(
          'مفتاح API غير صالح أو منتهي الصلاحية. تحقق منه في الإعدادات.$suffix',
          statusCode: statusCode,
        );
      case 404:
        return ChatApiException(
          'النموذج أو الرابط غير موجود. جرّب جلب قائمة النماذج من الإعدادات.$suffix',
          statusCode: statusCode,
        );
      case 429:
        return ChatApiException(
          'تم تجاوز حد الطلبات المؤقت للخطة المجانية. انتظر قليلاً أو بدّل النموذج.$suffix',
          statusCode: statusCode,
        );
      default:
        return ChatApiException(
          'خطأ من الخادم (HTTP $statusCode).$suffix',
          statusCode: statusCode,
        );
    }
  }

  /// مولد ردود تجريبي محلي بدون إنترنت لتجربة كل مميزات الواجهة فوراً.
  Stream<String> _streamDemoReply(
    List<ChatMessage> history,
    String systemPrompt,
  ) async* {
    final lastUser = history.lastWhere(
      (m) => m.role == MessageRole.user,
      orElse: () => ChatMessage(
        id: '0',
        role: MessageRole.user,
        content: '',
        timestamp: DateTime.now(),
      ),
    );
    final q = lastUser.content.toLowerCase();

    final String response;
    if (q.contains('كود') ||
        q.contains('بايثون') ||
        q.contains('python') ||
        q.contains('dart') ||
        q.contains('flutter') ||
        q.contains('برمج') ||
        q.contains('code')) {
      response = '''أكيد! هذا مثال برمجي بسيط يوضح تنسيق **Markdown** وكتلة الكود مع زر النسخ:

```python
def greet(name: str) -> str:
    return f"أهلاً بك يا {name} في تطبيق حوار AI!"

print(greet("صديقي"))
```

### ملاحظات سريعة:
- يمكنك **نسخ الكود** بضغطة واحدة من الزر أعلى الكتلة.
- يتم عرض الأكواد تلقائياً من اليسار إلى اليمين (`LTR`) حتى مع الواجهة العربية.

> **معلومة:** أنت الآن على **وضع التجربة المحلي** (بدون إنترنت). لتشغيل نماذج ذكاء اصطناعي حقيقية مفتوحة المصدر، افتح **الإعدادات** واختر `OpenRouter (مجاني)` أو `Groq` أو `Ollama`.''';
    } else if (q.contains('خطة') ||
        q.contains('تنظيم') ||
        q.contains('تعلم') ||
        q.contains('جدول')) {
      response = '''إليك خطة عملية منظمة على شكل جدول وخطوات:

| المرحلة | الهدف | المدة المقترحة |
| :--- | :--- | :--- |
| الأولى | فهم الأساسيات وبناء مشروع صغير | أسبوع |
| الثانية | التطبيق العملي وإضافة مميزات | أسبوعان |
| الثالثة | المراجعة والتحسين والنشر | أسبوع |

### نصائح مهمة:
1. ركّز على **الاستمرارية** اليومية ولو لمدة 30 دقيقة.
2. جرّب كل مفهوم جديد بمثال عملي صغير.
3. يمكنك تصدير هذه المحادثة من القائمة العلوية بصيغة `Markdown` أو `JSON`.

> *هذا رد توضيحي من وضع التجربة المحلي — اربط نموذجاً مفتوح المصدر من الإعدادات للحصول على إجابات حقيقية ومخصصة.*''';
    } else {
      final previewPrompt = systemPrompt.length > 60
          ? '${systemPrompt.substring(0, 60)}…'
          : systemPrompt;
      response = '''أهلاً بك! تلقيت رسالتك: **"${lastUser.content.trim()}"** 👋

أعمل حالياً في **وضع التجربة المحلي (بدون إنترنت)** حتى تتمكن من اختبار جميع مميزات تطبيق **حوار AI** فوراً:

- ✅ حفظ وإدارة **أكثر من محادثة** تلقائياً على جهازك.
- ✅ دعم كامل لـ **Markdown** والجداول والقوائم و**كتل الأكواد** مع زر نسخ.
- ✅ **البحث** داخل رسائل المحادثة وتصفية المحادثات.
- ✅ **تصدير المحادثة** أو مشاركتها بصيغة Markdown / JSON.
- ✅ **الوضع الليلي والنهاري** وتخصيص شخصية البوت (*System Prompt*).

**الشخصية المفعلة حالياً:** `$previewPrompt`

---
لتشغيل **نماذج مفتوحة المصدر حقيقية من الإنترنت** مجاناً:
1. افتح أيقونة **الإعدادات** ⚙️.
2. اختر **OpenRouter (مجاني)** أو **Groq** أو **Hugging Face** أو **Ollama (محلي)**.
3. أضف مفتاحك المجاني واضغط **جلب النماذج المتاحة**.''';
    }

    // بث تدريجي سلس يحاكي الاستجابة الحقيقية
    final words = response.split(' ');
    for (var i = 0; i < words.length; i++) {
      if (_cancelled) break;
      final chunk = i == 0 ? words[i] : ' ${words[i]}';
      yield chunk;
      await Future<void>.delayed(const Duration(milliseconds: 22));
    }
  }
}
