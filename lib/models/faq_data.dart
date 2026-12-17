import '../core/l10n/app_locale.dart';
import '../core/config/plan_labels.dart';

class FaqItem {
  final String category;
  final String question;
  final String answer;
  const FaqItem(this.category, this.question, this.answer);
}

/// Help & FAQ content. Local on purpose: it needs no server and works offline.
/// Every answer describes behaviour that exists today (see BACKEND_API.md).
/// Numbers that the server can change (daily limits, price) are NOT written
/// here: "Plans and usage" shows the real ones.
List<FaqItem> get kFaqItems => [
  FaqItem(
    'Shafeq',
    l10n('What can Shafeq do?', 'ماذا يستطيع شفيق أن يفعل؟'),
    l10n('Ask about your workouts, meals and progress. Shafeq, Forma\'s personal fitness coach, reads your profile, plan, targets, recent workouts, meals and weight to answer. It gives general guidance, not medical advice.', 'اسأله عن تمارينك ووجباتك وتقدمك. شفيق، مدرب اللياقة الشخصي في Forma، يقرأ ملفك الشخصي وخطتك وأهدافك وتمارينك الأخيرة ووجباتك ووزنك ليجيبك. يقدم إرشادات عامة وليس نصيحة طبية.'),
  ),
  FaqItem(
    'Shafeq',
    l10n('What does "Safety check applied" mean?', 'ماذا تعني عبارة "تم تطبيق فحص الأمان"؟'),
    l10n('Every message and answer goes through a safety check on our server. Sensitive topics get a fixed, careful answer, and advice that would be unsafe (for example very low calories or very fast weight loss) is corrected before you see it.', 'كل رسالة وإجابة تمر بفحص أمان على خادمنا. المواضيع الحساسة تحصل على إجابة ثابتة وحذرة، وأي نصيحة غير آمنة (مثل سعرات منخفضة جدًا أو نزول وزن سريع جدًا) تُصحَّح قبل أن تراها.'),
  ),
  FaqItem(
    'Shafeq',
    l10n('What is the daily AI allowance?', 'ما هو الرصيد اليومي للذكاء الاصطناعي؟'),
    l10n('Shafeq and meal estimates share a daily allowance per person. Open Plans and usage to see how much is left and when it resets. When it is used up, Shafeq pauses until the reset.', 'يتشارك شفيق وتقديرات الوجبات رصيدًا يوميًا لكل شخص. افتح الباقات والاستخدام لترى المتبقي ووقت التجديد. عند نفاده يتوقف شفيق حتى التجديد.'),
  ),
  FaqItem(
    'Shafeq',
    l10n('I reached my daily limit. What can I do?', 'وصلت إلى حدي اليومي. ماذا أفعل؟'),
    l10n('Wait for the reset time shown in Shafeq\'s chat, upgrade to ${PlanLabels.paid} for a bigger allowance, or add your own Gemini key if your account offers that option.', 'انتظر وقت التجديد الظاهر في محادثة شفيق، أو رقِّ إلى ${PlanLabels.paid} للحصول على رصيد أكبر، أو أضف مفتاح Gemini الخاص بك إن كان حسابك يتيح ذلك.'),
  ),
  FaqItem(
    'Plans',
    l10n('What is the difference between ${PlanLabels.free} and ${PlanLabels.paid}?', 'ما الفرق بين الباقة المجانية و${PlanLabels.paid}؟'),
    l10n('${PlanLabels.free} includes chatting with Shafeq, workout and nutrition plans, tracking and progress. ${PlanLabels.paid} adds meal photos in Add food and with Shafeq, and a bigger daily AI allowance. Plans and usage shows the full comparison.', 'الباقة المجانية تشمل الدردشة مع شفيق وخطط التمرين والتغذية والتتبع والتقدم. ${PlanLabels.paid} تضيف صور الوجبات في إضافة طعام ومع شفيق، ورصيدًا يوميًا أكبر للذكاء الاصطناعي. شاشة الباقات والاستخدام تعرض المقارنة الكاملة.'),
  ),
  FaqItem(
    'Plans',
    l10n('How do I get ${PlanLabels.paid}?', 'كيف أحصل على ${PlanLabels.paid}؟'),
    l10n('Open Plans and usage and tap the upgrade button. If your account uses manual approval, send a request there and our team will answer it.', 'افتح الباقات والاستخدام واضغط زر الترقية. إذا كان حسابك يعتمد الموافقة اليدوية فأرسل طلبًا هناك وسيرد عليه فريقنا.'),
  ),
  FaqItem(
    'Plans',
    l10n('How do I go back to ${PlanLabels.free}?', 'كيف أعود إلى الباقة المجانية؟'),
    l10n('Open Plans and usage and tap "Switch back to Free". You keep all your workouts and meals.', 'افتح الباقات والاستخدام واضغط "العودة إلى المجانية". تحتفظ بكل تمارينك ووجباتك.'),
  ),
  FaqItem(
    'Meals',
    l10n('How do I estimate calories from a photo?', 'كيف أقدّر السعرات من صورة؟'),
    l10n('${PlanLabels.paid} only. In Add food, or in Shafeq\'s chat, tap the photo icon, take a picture or choose one from your gallery, and check the result before adding it. Photos are sent to our server for analysis and are not saved in the app.', '${PlanLabels.paid} فقط. في إضافة طعام أو في محادثة شفيق، اضغط أيقونة الصورة والتقط صورة أو اخترها من المعرض، وراجع النتيجة قبل الإضافة. تُرسل الصور إلى خادمنا للتحليل ولا تُحفظ في التطبيق.'),
  ),
  FaqItem(
    'Meals',
    l10n('How accurate are the estimates?', 'ما مدى دقة التقديرات؟'),
    l10n('They are estimates. Each result shows how confident the AI is. When it says low confidence, check the amounts yourself before adding the meal.', 'هي تقديرات. تعرض كل نتيجة مدى ثقة الذكاء الاصطناعي. عندما تكون الثقة منخفضة، راجع الكميات بنفسك قبل إضافة الوجبة.'),
  ),
  FaqItem(
    'Using Forma',
    l10n('Does Forma work offline?', 'هل يعمل Forma بدون إنترنت؟'),
    l10n('Workouts, meals and weight are saved on your phone and sent to the server when you are back online. Shafeq, meal estimates, support and updates need an internet connection.', 'تُحفظ التمارين والوجبات والوزن على هاتفك وتُرسل إلى الخادم عند عودة الاتصال. شفيق وتقديرات الوجبات والدعم والتحديثات تحتاج إلى اتصال بالإنترنت.'),
  ),
  FaqItem(
    'Using Forma',
    l10n('How do I update the app?', 'كيف أحدّث التطبيق؟'),
    l10n('On Android, open More, then Check for updates. If a newer version exists you can download it there. Some updates are required to keep syncing and cannot be skipped.', 'على أندرويد، افتح المزيد ثم التحقق من التحديثات. إذا وُجد إصدار أحدث يمكنك تنزيله من هناك. بعض التحديثات إلزامية للاستمرار في المزامنة ولا يمكن تخطيها.'),
  ),
  FaqItem(
    'Privacy',
    l10n('Is my data safe?', 'هل بياناتي آمنة؟'),
    l10n('The app talks only to the Forma server. AI provider keys never live in the app. If you add your own Gemini key it is stored encrypted on the server and never shown again.', 'يتواصل التطبيق مع خادم Forma فقط. مفاتيح مزودي الذكاء الاصطناعي لا توجد داخل التطبيق أبدًا. إذا أضفت مفتاح Gemini الخاص بك فإنه يُخزَّن مشفرًا على الخادم ولا يُعرض مرة أخرى.'),
  ),
  FaqItem(
    'Help',
    l10n('How do I contact the team?', 'كيف أتواصل مع الفريق؟'),
    l10n('Open More, then Contact support, and start a conversation. You will see the replies there.', 'افتح المزيد ثم التواصل مع الدعم وابدأ محادثة. سترى الردود هناك.'),
  ),
];
