# حوار AI — تطبيق شات بوت مفتوح المصدر (Flutter / Android)

تطبيق شات بوت عربي حديث (`RTL`) مبني بـ **Flutter 3.50** يدعم النماذج مفتوحة المصدر من الإنترنت والمحلية عبر واجهة **OpenAI-Compatible Chat Completions API** مع البث التدريجي (`SSE Streaming`).

## المميزات

- **دعم مزودين مفتوحين المصدر من الإنترنت والمحليين:**
  - **OpenRouter (مجاني):** وصول لأفضل النماذج المجانية (`openrouter/free`، `Gemma 4 31B`، `Nemotron 3 Ultra`، `GLM 5.3`).
  - **Groq (سريع ومجاني):** خطة مجانية لنماذج مفتوحة الوزن مثل `GPT-OSS 120B` و`GPT-OSS 20B`.
  - **Hugging Face Router:** `https://router.huggingface.co/v1`.
  - **Pollinations.ai:** `https://gen.pollinations.ai/v1`.
  - **Ollama / LM Studio (محلي):** تشغيل نماذجك محلياً بدون إنترنت (`http://10.0.2.2:11434/v1` على المحاكي أو عنوان IP الشبكة المحلية).
  - **خادم مخصص (OpenAI-Compatible):** مثل `vLLM` أو `LocalAI` أو `llama.cpp`.
  - **وضع التجربة المحلي (بدون إنترنت):** لاختبار كامل الواجهة وتنسيق Markdown والأكواد فوراً.
- **جلب قائمة النماذج مباشرة من الإنترنت (`GET /models`).**
- **حفظ سجل المحادثات وإدارة أكثر من محادثة** (إنشاء، إعادة تسمية، حذف، تصفية وبحث) عبر `shared_preferences`.
- **تخصيص شخصية البوت (`System Prompt`)** مع قوالب جاهزة (مساعد عام، مبرمج خبير، كاتب ومترجم، معلم صبور) وإمكانية تخصيص شخصية منفصلة لكل محادثة.
- **الوضع الليلي والنهاري وتلقائي النظام (`Dark / Light / System`).**
- **دعم كامل لـ Markdown والجداول وكتل الأكواد** (باتجاه `LTR` مع زر نسخ الكود ونسخ الرسالة وإعادة توليد الرد).
- **تصدير ومشاركة المحادثات** بصيغة `Markdown` أو `JSON`، بالإضافة إلى **البحث داخل رسائل المحادثة**.

## التشغيل والبناء

```bash
cd hiwar_chat
flutter pub get
flutter analyze
flutter test
flutter run
```

### بناء ملف Android APK

```bash
flutter build apk --release
```

أو نسخة التطوير:

```bash
flutter build apk --debug
```

## هيكل المشروع

- `lib/models/`: نماذج الرسائل، المحادثات، المزودين مفتوحة المصدر، والإعدادات.
- `lib/services/`: التخزين المحلي (`StorageService`)، عميل API الموحد مع البث التدريجي (`ChatApiService`)، والتصدير (`ExportService`).
- `lib/state/`: إدارة الحالة (`ChatController`).
- `lib/screens/`: شاشة المحادثة (`ChatScreen`) وشاشة الإعدادات (`SettingsScreen`).
- `lib/widgets/`: فقاعة الرسالة وكتل الكود (`ChatBubble`)، القائمة الجانبية (`ConversationsDrawer`)، وشريط الإدخال (`MessageComposer`).
- `lib/theme/`: ثيم Material 3 فاتح وداكن (`AppTheme`).
