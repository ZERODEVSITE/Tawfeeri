import 'package:flutter/material.dart';

/// Groups used to filter the frequently-asked questions.
enum FaqCategory {
  general('عام', 'General', Icons.apps_rounded),
  budget('الميزانية والفواتير', 'Budget & invoices', Icons.account_balance_wallet_rounded),
  inventory('المخزن والتسوق', 'Inventory & shopping', Icons.inventory_2_rounded),
  meals('الوجبات والوصفات', 'Meals & recipes', Icons.restaurant_menu_rounded),
  notifications('الإشعارات', 'Notifications', Icons.notifications_active_rounded),
  backup('النسخ الاحتياطي', 'Backup', Icons.backup_rounded),
  privacy('الخصوصية', 'Privacy', Icons.shield_rounded),
  troubleshooting('حل المشاكل', 'Troubleshooting', Icons.build_circle_rounded);

  const FaqCategory(this.ar, this.en, this.icon);
  final String ar;
  final String en;
  final IconData icon;
}

class FaqItem {
  const FaqItem({
    required this.category,
    required this.qAr,
    required this.qEn,
    required this.aAr,
    required this.aEn,
  });

  final FaqCategory category;
  final String qAr;
  final String qEn;
  final String aAr;
  final String aEn;
}

const List<FaqItem> kFaqItems = [
  // ───────────────────────────── General ─────────────────────────────
  FaqItem(
    category: FaqCategory.general,
    qAr: 'هل التطبيق يحتاج إنترنت؟',
    qEn: 'Does the app need the internet?',
    aAr: 'لا. توفيري يعمل بالكامل دون اتصال بالإنترنت. الإنترنت لازم فقط لو فتحت رابط الدعم على تليجرام أو الموقع الإلكتروني.',
    aEn: 'No. Tawfeeri works entirely offline. The internet is only needed if you open the Telegram support link or the website.',
  ),
  FaqItem(
    category: FaqCategory.general,
    qAr: 'هل لازم أعمل حساب أو أسجّل دخول؟',
    qEn: 'Do I need an account or to sign in?',
    aAr: 'لا. مفيش تسجيل ولا حساب. افتح التطبيق وابدأ استخدامه على طول.',
    aEn: 'No. There is no sign-up or account. Open the app and start using it right away.',
  ),
  FaqItem(
    category: FaqCategory.general,
    qAr: 'فين بياناتي بتتخزن؟',
    qEn: 'Where is my data stored?',
    aAr: 'كل بياناتك على جهازك فقط داخل قاعدة بيانات خاصة بالتطبيق. أما النسخ الاحتياطية وصور الفواتير فبتتحفظ في مجلد «Tawfeeri APP» في تخزين الجهاز. مفيش أي بيانات بتتبعت لسيرفر.',
    aEn: 'All your data stays on your device inside the app\'s own database. Backups and invoice photos are saved in the "Tawfeeri APP" folder in device storage. Nothing is sent to any server.',
  ),
  FaqItem(
    category: FaqCategory.general,
    qAr: 'إزاي أغيّر اللغة أو المظهر (فاتح / داكن)؟',
    qEn: 'How do I change the language or theme (light / dark)?',
    aAr: 'من صفحة «الإعدادات» (آخر تبويب في الشريط السفلي) هتلاقي قسم «التخصيص» فيه اللغة والمظهر (فاتح / داكن / حسب النظام).',
    aEn: 'Open the Settings tab (last tab in the bottom bar); the customization section has the language and theme.',
  ),
  FaqItem(
    category: FaqCategory.general,
    qAr: 'إزاي أغيّر اسمي أو صورتي الشخصية؟',
    qEn: 'How do I change my name or profile photo?',
    aAr: 'من أعلى صفحة «الإعدادات»: اضغط «تغيير الصورة» لتغيير الصورة، أو «تعديل الاسم» لتغيير اسمك.',
    aEn: 'From the top of the Settings page: tap "Change photo" to change the picture, or the edit-name button to change your name.',
  ),
  FaqItem(
    category: FaqCategory.general,
    qAr: 'هل التطبيق بيدعم عملات غير الجنيه؟',
    qEn: 'Does the app support currencies other than EGP?',
    aAr: 'حالياً التطبيق يعمل بالجنيه المصري (ج.م). لو محتاج عملة تانية اقترحها علينا في مجموعة الدعم.',
    aEn: 'Currently the app works in Egyptian pounds (EGP). If you need another currency, suggest it in the support group.',
  ),

  // ───────────────────────────── Budget ─────────────────────────────
  FaqItem(
    category: FaqCategory.budget,
    qAr: 'إزاي أسجّل مصروف؟',
    qEn: 'How do I record an expense?',
    aAr: 'ادخل «الإعدادات ← الميزانية» وأضف المصروف بالمبلغ والتصنيف. ممكن كمان تستخدم الإدخال الصوتي من زر الميكروفون في الشاشات اللي بتدعمه.',
    aEn: 'Go to Settings → Budget and add the expense with its amount and category. You can also use voice input from the microphone button on screens that support it.',
  ),
  FaqItem(
    category: FaqCategory.budget,
    qAr: 'مسحت مصروف بالغلط، أرجّعه إزاي؟',
    qEn: 'I deleted an expense by mistake. How do I get it back?',
    aAr: 'بعد الحذف مباشرة بتظهر رسالة صغيرة تحت فيها زر «تراجع». اضغط عليه قبل ما تختفي. لو اختفت وعندك نسخة احتياطية قديمة تقدر تستعيدها (لكن الاستعادة بتستبدل البيانات الحالية).',
    aEn: 'Right after deleting, a small message appears at the bottom with an "Undo" button. Tap it before it disappears. If it is gone and you have an older backup you can restore it (but restoring replaces the current data).',
  ),
  FaqItem(
    category: FaqCategory.budget,
    qAr: 'إزاي أضيف فاتورة؟',
    qEn: 'How do I add an invoice?',
    aAr: 'من قسم الفواتير صوّر الفاتورة بالكاميرا أو اختارها من المعرض، واكتب إجماليها وتصنيفها وأي ملاحظة. الصورة بتتحفظ في مجلد «Tawfeeri APP» على جهازك.',
    aEn: 'From the invoices section take a photo of the invoice or pick one from the gallery, then enter its total, category and any note. The photo is saved in the "Tawfeeri APP" folder on your device.',
  ),
  FaqItem(
    category: FaqCategory.budget,
    qAr: 'إزاي أفعّل وضع رمضان؟',
    qEn: 'How do I turn on Ramadan mode?',
    aAr: 'من «الإعدادات» فعّل مفتاح «وضع رمضان»، وبعدها اضغط «ميزانية رمضان والتفاصيل» لتحديد الميزانية وبداية الشهر.',
    aEn: 'In Settings turn on the "Ramadan mode" switch, then tap "Ramadan budget and details" to set the budget and the start of the month.',
  ),

  // ─────────────────────── Inventory & shopping ───────────────────────
  FaqItem(
    category: FaqCategory.inventory,
    qAr: 'إزاي أضيف منتج للمخزن وأحدد تاريخ الصلاحية؟',
    qEn: 'How do I add a product to the inventory and set its expiry date?',
    aAr: 'افتح تبويب «المخزن» واضغط زر الإضافة، واختر المنتج والكمية وتاريخ الانتهاء. التطبيق هينبهك قبل ما المنتج ينتهي لو إشعارات الصلاحية مفعّلة.',
    aEn: 'Open the Inventory tab and tap the add button, then pick the product, quantity and expiry date. The app will warn you before the product expires if expiry notifications are on.',
  ),
  FaqItem(
    category: FaqCategory.inventory,
    qAr: 'إزاي أضيف للمخزن أو لقائمة التسوق بصوتي؟',
    qEn: 'How do I add items to inventory or the shopping list by voice?',
    aAr: 'اضغط زر الميكروفون وقل مثلاً «لبن 2 لتر بـ 40 جنيه». التطبيق يفهم الاسم والكمية والوحدة والسعر. لازم تسمح للتطبيق باستخدام الميكروفون.',
    aEn: 'Tap the microphone button and say, for example, "milk 2 liters for 40 pounds". The app understands the name, quantity, unit and price. You must allow microphone access.',
  ),
  FaqItem(
    category: FaqCategory.inventory,
    qAr: 'إزاي أشارك قائمة التسوق؟',
    qEn: 'How do I share the shopping list?',
    aAr: 'في شاشة التسوق اضغط أيقونة المشاركة في الأعلى، واختر التطبيق اللي عايز تبعتها بيه (واتساب مثلاً).',
    aEn: 'On the shopping screen tap the share icon at the top and choose the app to send it with (WhatsApp, for example).',
  ),
  FaqItem(
    category: FaqCategory.inventory,
    qAr: 'إزاي أعدّل سعر منتج أو أضيف محل جديد؟',
    qEn: 'How do I edit a product price or add a new store?',
    aAr: 'من «الإعدادات ← المحلات» لإضافة محل جديد، ومن «الإعدادات ← المنتجات» لتعديل المنتجات وأسعارها. الأسعار الأولية تقريبية وانت بتعدلها حسب السوق عندك.',
    aEn: 'Use Settings → Stores to add a store and Settings → Products to edit products and prices. The initial prices are approximate and you adjust them to your market.',
  ),

  // ──────────────────────── Meals & recipes ────────────────────────
  FaqItem(
    category: FaqCategory.meals,
    qAr: 'إزاي أضيف حالات الحساسية الغذائية لأفراد الأسرة؟',
    qEn: 'How do I add food allergies for household members?',
    aAr: 'من «الإعدادات ← الأسرة» أضف كل فرد وحدد حالات الحساسية. بعدها التطبيق يحذّرك لو وصفة فيها مكوّن مش مناسب. التنبيه مساعدة إضافية فقط، اقرأ مكونات المنتجات دايماً واستشر الطبيب.',
    aEn: 'In Settings → Household add each member and choose their allergies. The app will then warn you if a recipe has an unsuitable ingredient. The alert is only an extra aid; always read product ingredients and consult a doctor.',
  ),
  FaqItem(
    category: FaqCategory.meals,
    qAr: 'إزاي أخطط وجباتي للأسبوع؟',
    qEn: 'How do I plan my meals for the week?',
    aAr: 'افتح تبويب «الوجبات» واختر اليوم والوجبة وأضف وصفة من المكتبة. ممكن بعدها تولّد قائمة التسوق من الخطة.',
    aEn: 'Open the Meals tab, choose the day and meal, and add a recipe from the library. You can then generate the shopping list from the plan.',
  ),
  FaqItem(
    category: FaqCategory.meals,
    qAr: 'إزاي أضيف وصفة خاصة بيا؟',
    qEn: 'How do I add my own recipe?',
    aAr: 'من «الإعدادات ← الوصفات» اضغط زر الإضافة واكتب اسم الوصفة ومكوناتها وخطواتها. الوصفات اللي بتضيفها بتتحفظ في النسخة الاحتياطية.',
    aEn: 'In Settings → Recipes tap the add button and write the recipe name, ingredients and steps. Recipes you add are included in backups.',
  ),
  FaqItem(
    category: FaqCategory.meals,
    qAr: 'إيه هو الطبخ الذكي؟',
    qEn: 'What is Smart Cook?',
    aAr: 'ميزة بتقترح عليك وصفات حسب المنتجات الموجودة في مخزنك فعلاً، عشان تطبخ من اللي عندك وتوفّر.',
    aEn: 'A feature that suggests recipes based on the products you actually have in your inventory, so you cook from what you have and save money.',
  ),
  FaqItem(
    category: FaqCategory.meals,
    qAr: 'فين مواعيد السلق وجدول حفظ الطعام؟',
    qEn: 'Where are boiling times and the food storage chart?',
    aAr: 'في «الإعدادات ← أدلة المطبخ» هتلاقي أزمنة السلق والشوي، وجدول حفظ الطعام، والسكاكين ودرجات الاستواء، وقاموس المصطلحات، ومواسم الخضار والفاكهة، والمحوّل.',
    aEn: 'In Settings → Kitchen guides you will find boiling and grilling times, the food storage chart, knives and doneness, the glossary, seasonal produce and the converter.',
  ),

  // ──────────────────────────── Notifications ────────────────────────────
  FaqItem(
    category: FaqCategory.notifications,
    qAr: 'الإشعارات مش بتوصلني. أعمل إيه؟',
    qEn: 'I am not receiving notifications. What should I do?',
    aAr: '1) من إعدادات الأندرويد ← التطبيقات ← توفيري ← الإشعارات: تأكد إنها مفعّلة.\n2) من «الإعدادات» في التطبيق تأكد إن نوع الإشعار المطلوب مفعّل.\n3) في بعض الأجهزة (شاومي، أوبو، فيفو، هواوي، سامسونج) لازم تسمح للتطبيق بالعمل في الخلفية وتشيل عنه «توفير البطارية» أو «التشغيل التلقائي».\n4) أعد تشغيل الهاتف مرة واحدة بعد التعديل.',
    aEn: '1) In Android Settings → Apps → Tawfeeri → Notifications: make sure they are enabled.\n2) In the app Settings make sure the notification type you want is on.\n3) On some devices (Xiaomi, Oppo, Vivo, Huawei, Samsung) you must allow background activity and remove battery saving or auto-start limits for the app.\n4) Restart the phone once after changing these.',
  ),
  FaqItem(
    category: FaqCategory.notifications,
    qAr: 'هل الإشعارات بتشتغل لو قفلت التطبيق أو أعدت تشغيل الهاتف؟',
    qEn: 'Do notifications work if I close the app or restart the phone?',
    aAr: 'أيوه. الإشعارات بتتجدول على جهازك وبتظهر حتى لو التطبيق مقفول، وبترجع تلقائياً بعد إعادة تشغيل الهاتف أو تحديث التطبيق. افتح التطبيق مرة كل فترة عشان يجدد الجدولة.',
    aEn: 'Yes. Notifications are scheduled on your device and show even when the app is closed, and they come back automatically after a restart or an app update. Open the app now and then so it refreshes the schedule.',
  ),
  FaqItem(
    category: FaqCategory.notifications,
    qAr: 'إزاي أوقف نوع معيّن من الإشعارات؟',
    qEn: 'How do I turn off a specific type of notification?',
    aAr: 'في صفحة «الإعدادات» قسم «الإشعارات» فيه مفتاح لكل نوع: الوجبات، الصلاحية، نقص المخزون، الميزانية، والتسوق.',
    aEn: 'On the Settings page the "Notifications" section has a switch for each type: meals, expiry, low stock, budget and shopping.',
  ),

  // ──────────────────────────── Backup ────────────────────────────
  FaqItem(
    category: FaqCategory.backup,
    qAr: 'إزاي أعمل نسخة احتياطية؟',
    qEn: 'How do I make a backup?',
    aAr: 'من «الإعدادات ← النسخ الاحتياطي» اضغط «حفظ نسخة في مجلد توفيري»، أو استخدم التصدير والمشاركة لو عايز تبعتها لنفسك على واتساب أو تحفظها على الدرايف.',
    aEn: 'In Settings → Backup tap "Save a backup to the Tawfeeri folder", or use export and share to send it to yourself on WhatsApp or save it to a drive.',
  ),
  FaqItem(
    category: FaqCategory.backup,
    qAr: 'إزاي أنقل بياناتي لهاتف جديد؟',
    qEn: 'How do I move my data to a new phone?',
    aAr: '1) على الهاتف القديم اعمل نسخة احتياطية وصدّرها وابعتها لنفسك (واتساب، كابل، درايف).\n2) على الهاتف الجديد نزّل توفيري وافتح «الإعدادات ← النسخ الاحتياطي».\n3) اختر استعادة وحدّد ملف النسخة.',
    aEn: '1) On the old phone make a backup, export it and send it to yourself (WhatsApp, cable, drive).\n2) On the new phone install Tawfeeri and open Settings → Backup.\n3) Choose restore and pick the backup file.',
  ),
  FaqItem(
    category: FaqCategory.backup,
    qAr: 'هل الاستعادة بتمسح بياناتي الحالية؟',
    qEn: 'Does restoring erase my current data?',
    aAr: 'أيوه، الاستعادة بتستبدل البيانات الحالية بمحتوى النسخة. لو عندك بيانات جديدة مهمة اعمل نسخة احتياطية منها الأول قبل الاستعادة.',
    aEn: 'Yes, restoring replaces the current data with the backup contents. If you have important new data, make a backup of it first.',
  ),
  FaqItem(
    category: FaqCategory.backup,
    qAr: 'إزاي أفعّل النسخ الاحتياطي التلقائي؟',
    qEn: 'How do I turn on automatic backups?',
    aAr: 'في صفحة النسخ الاحتياطي اختر التكرار: كل يوم أو كل أسبوع أو كل شهر. التطبيق بيحتفظ بآخر 10 نسخ تلقائية ويحذف الأقدم.',
    aEn: 'On the Backup page choose the frequency: daily, weekly or monthly. The app keeps the last 10 automatic backups and removes older ones.',
  ),
  FaqItem(
    category: FaqCategory.backup,
    qAr: 'النسخة الاحتياطية مش بتتحفظ في المجلد. ليه؟',
    qEn: 'The backup does not save to the folder. Why?',
    aAr: 'غالباً إذن الوصول للملفات مش ممنوح. افتح إعدادات الأندرويد ← التطبيقات ← توفيري ← الأذونات وفعّل «الوصول لكل الملفات». أو استخدم زر التصدير والمشاركة بدل الحفظ في المجلد.',
    aEn: 'Usually the file access permission is not granted. Open Android Settings → Apps → Tawfeeri → Permissions and enable "All files access". Or use the export and share button instead of saving to the folder.',
  ),
  FaqItem(
    category: FaqCategory.backup,
    qAr: 'حذفت التطبيق. هل بياناتي راحت؟',
    qEn: 'I uninstalled the app. Is my data gone?',
    aAr: 'قاعدة بيانات التطبيق بتتحذف مع التطبيق. لكن النسخ الاحتياطية اللي في مجلد «Tawfeeri APP» غالباً بتفضل على الجهاز، فنزّل التطبيق تاني واستعدها. ولأن مفيش سيرفر، مفيش نسخة تانية عندنا، فاحتفظ دايماً بنسخة خارج الجهاز.',
    aEn: 'The app database is removed with the app. But backups in the "Tawfeeri APP" folder usually stay on the device, so reinstall the app and restore them. Since there is no server, we hold no other copy, so always keep a copy outside the device.',
  ),

  // ──────────────────────────── Privacy ────────────────────────────
  FaqItem(
    category: FaqCategory.privacy,
    qAr: 'هل بياناتي بتتبعت لأي حد؟',
    qEn: 'Is my data sent to anyone?',
    aAr: 'لا. التطبيق مفيهوش إعلانات ولا تحليلات ولا تتبع، ومبيطلبش إذن الإنترنت. بياناتك عندك انت بس. اقرأ سياسة الخصوصية الكاملة من أسفل الصفحة دي.',
    aEn: 'No. The app has no ads, analytics or tracking and does not request internet permission. Your data stays with you only. Read the full privacy policy from the bottom of this page.',
  ),
  FaqItem(
    category: FaqCategory.privacy,
    qAr: 'ليه التطبيق بيطلب إذن الكاميرا والميكروفون والتخزين؟',
    qEn: 'Why does the app ask for camera, microphone and storage permissions?',
    aAr: 'الكاميرا لتصوير الفواتير والصورة الشخصية، والميكروفون للإدخال الصوتي، والتخزين لحفظ النسخ الاحتياطية والصور في مجلد «Tawfeeri APP». كل إذن بيُستخدم فقط لما تضغط على الميزة المرتبطة به، وتقدر تسحبه في أي وقت.',
    aEn: 'The camera is for invoice and profile photos, the microphone for voice input, and storage for saving backups and photos in the "Tawfeeri APP" folder. Each permission is used only when you tap the related feature, and you can revoke it any time.',
  ),
  FaqItem(
    category: FaqCategory.privacy,
    qAr: 'إزاي أمسح كل بياناتي من الجهاز؟',
    qEn: 'How do I erase all my data from the device?',
    aAr: 'من إعدادات الأندرويد ← التطبيقات ← توفيري ← التخزين ← «مسح البيانات». ولو عايز تمسح النسخ والصور كمان، احذف محتويات مجلد «Tawfeeri APP» من تطبيق الملفات.',
    aEn: 'In Android Settings → Apps → Tawfeeri → Storage → "Clear data". To remove backups and photos too, delete the contents of the "Tawfeeri APP" folder from your files app.',
  ),

  // ──────────────────────────── Troubleshooting ────────────────────────────
  FaqItem(
    category: FaqCategory.troubleshooting,
    qAr: 'التطبيق بيقفل أو بطيء. أعمل إيه؟',
    qEn: 'The app crashes or is slow. What should I do?',
    aAr: '1) اقفل التطبيق تماماً من الأخيرة وافتحه تاني.\n2) تأكد إن في مساحة فاضية كفاية على الهاتف.\n3) تأكد إنك على آخر إصدار.\n4) لو المشكلة مستمرة اعمل نسخة احتياطية الأول، وبعدين ابعت لنا بلاغ من نفس الشاشة وفيه الخطوات اللي بتسبب المشكلة.',
    aEn: '1) Close the app completely from recents and reopen it.\n2) Make sure the phone has enough free space.\n3) Make sure you are on the latest version.\n4) If the problem continues make a backup first, then send us a report from this screen with the steps that cause it.',
  ),
  FaqItem(
    category: FaqCategory.troubleshooting,
    qAr: 'الميكروفون أو الإدخال الصوتي مش شغال.',
    qEn: 'The microphone or voice input is not working.',
    aAr: '1) تأكد إن إذن الميكروفون مفعّل للتطبيق.\n2) تأكد إن خدمة التعرف على الكلام (Google) مثبتة ومفعّلة على الهاتف.\n3) اختر لغة الكلام المناسبة (عربي أو إنجليزي) في إعدادات الهاتف.\n4) جرّب في مكان هادي. لو مفيش خدمة تعرف على الكلام في جهازك، اكتب بالكيبورد بدل الصوت.',
    aEn: '1) Make sure the microphone permission is granted to the app.\n2) Make sure the speech recognition service (Google) is installed and enabled on the phone.\n3) Choose the right speech language (Arabic or English) in the phone settings.\n4) Try in a quiet place. If your device has no speech recognition service, type with the keyboard instead.',
  ),
  FaqItem(
    category: FaqCategory.troubleshooting,
    qAr: 'الكاميرا أو اختيار الصور مش شغال.',
    qEn: 'The camera or photo picker does not work.',
    aAr: 'افتح إعدادات الأندرويد ← التطبيقات ← توفيري ← الأذونات وتأكد إن الكاميرا مسموحة. لو بتختار من المعرض جرّب تختار الصورة من تطبيق معرض مختلف أو اعمل إعادة تشغيل للهاتف.',
    aEn: 'Open Android Settings → Apps → Tawfeeri → Permissions and make sure the camera is allowed. If you pick from the gallery, try a different gallery app or restart the phone.',
  ),
  FaqItem(
    category: FaqCategory.troubleshooting,
    qAr: 'النصوص مقطوعة أو الشاشة مش متناسقة.',
    qEn: 'Text is cut off or the layout looks wrong.',
    aAr: 'غالباً حجم الخط أو حجم العرض في إعدادات الهاتف كبير جداً. جرّب تصغّره من إعدادات الهاتف ← العرض. ولو المشكلة مستمرة ابعت لنا لقطة شاشة مع موديل جهازك.',
    aEn: 'Usually the phone font size or display size is very large. Try reducing it in the phone Settings → Display. If it continues, send us a screenshot with your device model.',
  ),
  FaqItem(
    category: FaqCategory.troubleshooting,
    qAr: 'إزاي أبلّغ عن مشكلة أو أقترح ميزة؟',
    qEn: 'How do I report a problem or suggest a feature?',
    aAr: 'من نفس الشاشة اضغط «بلّغ عن مشكلة أو اقترح»، واكتب التفاصيل، وهيتجهز لك بلاغ كامل تبعته لمجموعة الدعم على تليجرام. بنرد من 10 صباحاً إلى 6 مساءً بتوقيت القاهرة.',
    aEn: 'From this screen tap "Report a problem or suggest", write the details, and a complete report is prepared for you to send to the Telegram support group. We reply from 10 AM to 6 PM Cairo time.',
  ),
];
