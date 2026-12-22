import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// App version shown on the settings, about and privacy screens.
const String kAppVersion = '1.0.0';

// ═════════════════════════════ Privacy policy ═════════════════════════════

class _PolicySection {
  const _PolicySection(this.titleAr, this.titleEn, this.ar, this.en);
  final String titleAr;
  final String titleEn;
  final List<String> ar;
  final List<String> en;
}

const List<_PolicySection> _policySections = [
  _PolicySection(
    'مقدمة',
    'Introduction',
    [
      'تطبيق «توفيري | TAWFEERI» هو تطبيق لتنظيم ميزانية الطعام وتخطيط الوجبات وإدارة مخزون المنزل وقوائم التسوق، يطوّره Ammar ZERODEV (Zero Dev).',
      'نحترم خصوصيتك، وصُمّم التطبيق ليعمل بالكامل على جهازك ودون اتصال بالإنترنت. توضّح هذه السياسة ما يحفظه التطبيق، وأين يحفظه، وما تتحكم فيه أنت.',
      'باستخدامك للتطبيق فأنت توافق على ما ورد في هذه السياسة.',
    ],
    [
      'Tawfeeri is an app for food budgeting, meal planning, home inventory and shopping lists, developed by Ammar ZERODEV (Zero Dev).',
      'We respect your privacy. The app is built to work entirely on your device and without an internet connection. This policy explains what the app stores, where it stores it, and what you control.',
      'By using the app you agree to this policy.',
    ],
  ),
  _PolicySection(
    'ملخص سريع',
    'Quick summary',
    [
      '•  لا يوجد حساب أو تسجيل دخول.',
      '•  لا توجد خوادم؛ لا نستلم أي بيانات منك.',
      '•  لا إعلانات ولا أدوات تحليل أو تتبع.',
      '•  التطبيق لا يطلب إذن الاتصال بالإنترنت.',
      '•  كل بياناتك تبقى على جهازك وتحت سيطرتك.',
      '•  لا نبيع بياناتك ولا نشاركها مع أي جهة.',
    ],
    [
      '•  No account or sign-in.',
      '•  No servers; we never receive any of your data.',
      '•  No ads, analytics or tracking tools.',
      '•  The app does not request the Internet permission.',
      '•  All your data stays on your device and under your control.',
      '•  We never sell or share your data with anyone.',
    ],
  ),
  _PolicySection(
    'البيانات التي يحفظها التطبيق',
    'Data the app stores',
    [
      'يحفظ التطبيق على جهازك فقط المعلومات التي تُدخلها أنت أو تنتج عن استخدامك له، وتشمل:',
      '•  الاسم والصورة الشخصية التي تختارها، واللغة والمظهر والعملة وإعدادات التطبيق.',
      '•  أفراد الأسرة وبياناتهم التي تضيفها (مثل الأسماء وعدد الأفراد وحالات الحساسية الغذائية).',
      '•  الميزانية والمصروفات والفواتير ومبالغ الشراء وأسعار المنتجات في المحلات.',
      '•  مخزون المنزل وتواريخ الصلاحية والكميات.',
      '•  قوائم التسوق وخطط الوجبات والوصفات المفضلة وما أضفته من وصفات أو منتجات.',
      '•  ميزانية وإعدادات وضع رمضان وتفضيلات الإشعارات.',
      'جميع هذه البيانات اختيارية، وأنت من يقرر ما تُدخله.',
    ],
    [
      'The app stores only the information you enter or that results from your use, on your device, including:',
      '•  Your name and chosen profile photo, plus language, theme, currency and other settings.',
      '•  Household members and the details you add (such as names, household size and food allergies).',
      '•  Budgets, expenses, invoices, purchase amounts and store prices.',
      '•  Home inventory, expiry dates and quantities.',
      '•  Shopping lists, meal plans, favourite recipes and any recipes or products you add.',
      '•  Ramadan mode budget and settings, and notification preferences.',
      'All of this is optional, and you decide what to enter.',
    ],
  ),
  _PolicySection(
    'أين تُخزَّن بياناتك',
    'Where your data is stored',
    [
      'تُحفظ بياناتك محلياً داخل قاعدة بيانات (SQLite) وملفات إعدادات خاصة بالتطبيق على جهازك.',
      'ولتسهيل الوصول إلى النسخ الاحتياطية وصور الفواتير، ينشئ التطبيق مجلداً باسم Tawfeeri APP في تخزين الجهاز يحتوي على صور الفواتير والنسخ الاحتياطية.',
      'لا تُرسل هذه الملفات إلى أي مكان إلا إذا قمت أنت بمشاركتها يدوياً.',
    ],
    [
      'Your data is stored locally in a database (SQLite) and app settings files on your device.',
      'To make backups and invoice photos easy to reach, the app creates a folder named Tawfeeri APP in the device storage that holds invoice photos and backups.',
      'These files are never sent anywhere unless you share them yourself.',
    ],
  ),
  _PolicySection(
    'الأذونات التي يطلبها التطبيق ولماذا',
    'Permissions the app requests and why',
    [
      '•  الكاميرا: لالتقاط صورة فاتورة أو صورة شخصية، ولا تُستخدم إلا عند ضغطك على الزر الخاص بذلك.',
      '•  الصور والملفات: لاختيار صورة من المعرض، وللاستيراد والتصدير.',
      '•  الميكروفون: للإدخال الصوتي عند إضافة عنصر أو مصروف بصوتك، ولا يعمل إلا عند ضغطك على زر الميكروفون.',
      '•  الإشعارات: لتذكيرك بوجبات اليوم وانتهاء الصلاحية ونفاد المخزون والميزانية والتسوق.',
      '•  تشغيل التذكيرات بعد إعادة تشغيل الجهاز: حتى تعود التذكيرات المجدولة للعمل بعد إعادة تشغيل الهاتف أو تحديث التطبيق.',
      '•  التخزين / الوصول إلى جميع الملفات: لإنشاء مجلد Tawfeeri APP وحفظ النسخ الاحتياطية وصور الفواتير فيه واستعادتها.',
      'يمكنك رفض أي إذن أو سحبه من إعدادات الجهاز في أي وقت، وستتوقف الميزة المرتبطة به فقط ويستمر باقي التطبيق في العمل.',
    ],
    [
      '•  Camera: to take an invoice photo or a profile photo; used only when you tap the related button.',
      '•  Photos and files: to pick an image from the gallery and for import and export.',
      '•  Microphone: for voice input when adding an item or expense by voice; used only when you tap the microphone button.',
      '•  Notifications: to remind you of today\'s meals, expiry, low stock, budget and shopping.',
      '•  Run reminders after device restart: so scheduled reminders come back after a phone restart or an app update.',
      '•  Storage / all files access: to create the Tawfeeri APP folder and save and restore backups and invoice photos there.',
      'You can deny or revoke any permission in your device settings at any time; only the related feature stops and the rest of the app keeps working.',
    ],
  ),
  _PolicySection(
    'الإدخال الصوتي',
    'Voice input',
    [
      'عند استخدام الميكروفون يعتمد التطبيق على خدمة التعرف على الكلام الموجودة في نظام أندرويد على جهازك، ويحوّلها إلى نص يُستخدم داخل التطبيق.',
      'التطبيق نفسه لا يسجّل الصوت ولا يحفظه ولا يرسله. أما معالجة الصوت داخل خدمة النظام (قد تتم على الجهاز أو عبر خدمة مزوّد النظام مثل Google حسب إعدادات هاتفك ولغتك) فتخضع لسياسة خصوصية مزوّد تلك الخدمة وإعداداتك، وليس لنا تحكم فيها.',
      'إن أردت تجنّب ذلك فلا تستخدم الإدخال الصوتي واكتب بدلاً منه، أو نزّل حزمة اللغة غير المتصلة من إعدادات جهازك.',
    ],
    [
      'When you use the microphone, the app relies on the speech recognition service built into Android on your device and turns your speech into text used inside the app.',
      'The app itself does not record, store or send audio. Audio processing inside the system service (which may happen on the device or through your system provider such as Google, depending on your phone and language settings) is governed by that provider\'s privacy policy and your settings, which we do not control.',
      'If you prefer to avoid this, do not use voice input and type instead, or download the offline language pack in your device settings.',
    ],
  ),
  _PolicySection(
    'الصور',
    'Photos',
    [
      'الصور التي تلتقطها أو تختارها (فواتير أو صورة شخصية) تُحفظ على جهازك فقط. لا يقوم التطبيق بتحليلها عبر الإنترنت ولا يرفعها لأي جهة.',
      'يمكنك حذف أي صورة من داخل التطبيق، أو حذف ملفات مجلد Tawfeeri APP يدوياً من الجهاز.',
    ],
    [
      'Photos you take or pick (invoices or a profile photo) are saved on your device only. The app does not analyse them online and does not upload them anywhere.',
      'You can delete any photo from inside the app, or delete the files in the Tawfeeri APP folder manually.',
    ],
  ),
  _PolicySection(
    'الإشعارات',
    'Notifications',
    [
      'كل الإشعارات محلية: يجدولها التطبيق على جهازك بناءً على بياناتك ولا تمر بأي خادم.',
      'يمكنك تشغيل أو إيقاف كل نوع من الإشعارات من صفحة الإعدادات في أي وقت.',
    ],
    [
      'All notifications are local: the app schedules them on your device based on your data and they never pass through any server.',
      'You can turn each type of notification on or off from Settings at any time.',
    ],
  ),
  _PolicySection(
    'النسخ الاحتياطي والتصدير والمشاركة',
    'Backup, export and sharing',
    [
      'يتيح لك التطبيق إنشاء نسخ احتياطية يدوية أو تلقائية داخل مجلد Tawfeeri APP على جهازك، واستعادتها لاحقاً.',
      'تحتوي النسخة الاحتياطية على بياناتك كاملة، فتعامل معها كملف شخصي واحتفظ بها في مكان آمن.',
      'مشاركة نسخة احتياطية أو قائمة تسوق أو صورة فاتورة تتم فقط عندما تضغط أنت زر المشاركة وتختار التطبيق الذي سيستلمها. ما يحدث للملف بعد ذلك يخضع لسياسة ذلك التطبيق.',
      'قد يتضمن النسخ الاحتياطي الخاص بنظام أندرويد أو بحسابك في Google (إن فعّلته أنت في إعدادات هاتفك) بيانات التطبيق. هذا الأمر يتحكم فيه نظام الجهاز وإعداداتك وليس التطبيق.',
    ],
    [
      'The app lets you create manual or automatic backups inside the Tawfeeri APP folder on your device and restore them later.',
      'A backup contains all your data, so treat it as a personal file and keep it somewhere safe.',
      'Sharing a backup, a shopping list or an invoice photo happens only when you tap the share button and choose the app that will receive it. What happens to the file afterwards is governed by that app\'s policy.',
      'Android\'s own backup, or your Google account backup (if you enabled it in your phone settings), may include app data. This is controlled by your device system and settings, not by the app.',
    ],
  ),
  _PolicySection(
    'عدم مشاركة البيانات مع أطراف ثالثة',
    'No sharing with third parties',
    [
      'لا يحتوي التطبيق على إعلانات، ولا على مكتبات تحليلات أو تتبع أو تقارير أعطال تُرسل بيانات إلى الخارج.',
      'لا نبيع بياناتك ولا نؤجرها ولا نشاركها مع أي شركة أو جهة، لأننا لا نستلمها أصلاً.',
    ],
    [
      'The app contains no ads and no analytics, tracking or crash-reporting libraries that send data out.',
      'We do not sell, rent or share your data with any company or party, because we never receive it in the first place.',
    ],
  ),
  _PolicySection(
    'بيانات الأسرة والحساسية الغذائية',
    'Household and food allergy information',
    [
      'قد تُدخل أسماء أفراد أسرتك وحالات الحساسية الغذائية لديهم لتنبيهك عند وجود مكوّن غير مناسب. هذه معلومات حساسة، لذلك تُحفظ على جهازك فقط ولا تغادره.',
      'أنت المسؤول عن إدخال بيانات الآخرين بموافقتهم أو بموافقة أولياء أمورهم.',
      'تنبيهات الحساسية مساعدة إضافية ولا تغني أبداً عن قراءة مكوّنات المنتج ولا عن استشارة الطبيب.',
    ],
    [
      'You may enter your household members\' names and food allergies so the app can warn you about unsuitable ingredients. This is sensitive information, so it is kept on your device only and never leaves it.',
      'You are responsible for entering other people\'s data with their consent, or their guardians\' consent.',
      'Allergy alerts are an extra aid only; they never replace reading product ingredients or consulting a doctor.',
    ],
  ),
  _PolicySection(
    'أمان البيانات',
    'Data security',
    [
      'بما أن بياناتك على جهازك، فأمانها يعتمد في الأساس على حماية جهازك. ننصحك بتفعيل قفل الشاشة، وتحديث نظام الهاتف، وعدم تركه مفتوحاً أمام الآخرين.',
      'وبما أن مجلد Tawfeeri APP قابل للوصول من تطبيقات إدارة الملفات، لا تحتفظ فيه بنسخ احتياطية إذا كنت تشارك جهازك مع أشخاص لا تثق بهم.',
    ],
    [
      'Because your data lives on your device, its safety mainly depends on protecting your device. We recommend using a screen lock, keeping your phone system updated and not leaving it unlocked around others.',
      'Since the Tawfeeri APP folder can be reached from file manager apps, do not keep backups there if you share your device with people you do not trust.',
    ],
  ),
  _PolicySection(
    'الاحتفاظ بالبيانات وحذفها',
    'Data retention and deletion',
    [
      'تبقى بياناتك على جهازك ما دمت تستخدم التطبيق. وأنت تملك السيطرة الكاملة عليها: تعدّلها وتحذفها وتصدّرها في أي وقت.',
      'عند حذف التطبيق من الجهاز تُحذف قاعدة البيانات والإعدادات الداخلية. أما الملفات الموجودة في مجلد Tawfeeri APP (نسخ احتياطية وصور فواتير) فقد تبقى على الجهاز، ويمكنك حذفها يدوياً من تطبيق الملفات إن لم تعد تريدها.',
      'ولأننا لا نحتفظ بأي نسخة من بياناتك، لا يمكننا استرجاعها لك إذا فقدتها دون نسخة احتياطية، فاحرص على إنشاء نسخ احتياطية بانتظام.',
    ],
    [
      'Your data stays on your device as long as you use the app, and you have full control: edit, delete and export it at any time.',
      'When you uninstall the app, its database and internal settings are removed. Files in the Tawfeeri APP folder (backups and invoice photos) may remain on the device, and you can delete them manually from your files app if you no longer want them.',
      'Because we keep no copy of your data, we cannot recover it if you lose it without a backup, so please back up regularly.',
    ],
  ),
  _PolicySection(
    'حقوقك',
    'Your rights',
    [
      'لأن البيانات كلها عندك، فلديك دائماً الحق في الاطلاع عليها وتعديلها وحذفها ونقلها (عبر النسخ الاحتياطي) وسحب أي إذن من إعدادات الجهاز، دون الحاجة إلى طلب ذلك منا.',
    ],
    [
      'Since all the data is with you, you can always view, edit, delete and move it (through backups) and withdraw any permission from your device settings, without needing to ask us.',
    ],
  ),
  _PolicySection(
    'خصوصية الأطفال',
    'Children\'s privacy',
    [
      'التطبيق موجّه لأرباب الأسر والبالغين، ولا نجمع عمداً أي بيانات عن الأطفال، ولا نجمع بيانات عن أي مستخدم أصلاً. إن استخدمه شخص دون السن القانونية فينبغي أن يكون ذلك بإشراف وليّ أمره.',
    ],
    [
      'The app is aimed at household managers and adults. We do not knowingly collect data about children, and we do not collect data about any user at all. A minor should use it under a parent or guardian\'s supervision.',
    ],
  ),
  _PolicySection(
    'دقة المعلومات والأسعار',
    'Accuracy of information and prices',
    [
      'الوصفات ومدد الطهي والتخزين والأسعار والمواسم والتقديرات والمقترحات في التطبيق إرشادية وتقريبية، وقد تختلف عن الواقع. الأسعار التي تراها هي التي أدخلتها أنت أو قيم تقريبية، وليست أسعاراً رسمية.',
      'يُقدَّم التطبيق «كما هو» لمساعدتك في التنظيم، وأنت المسؤول عن قراراتك الغذائية والمالية.',
    ],
    [
      'Recipes, cooking and storage times, prices, seasons, estimates and suggestions in the app are guidance and approximate, and may differ from reality. Prices you see are those you entered or approximate values, not official prices.',
      'The app is provided "as is" to help you stay organised, and you remain responsible for your food and financial decisions.',
    ],
  ),
  _PolicySection(
    'التغييرات على هذه السياسة',
    'Changes to this policy',
    [
      'قد نُحدّث هذه السياسة عند إضافة ميزات جديدة أو تغيّر المتطلبات القانونية. ستجد دائماً أحدث نسخة داخل التطبيق في هذه الصفحة، ويُعدّ استمرارك في استخدام التطبيق بعد التحديث موافقة عليه.',
      'تاريخ آخر تحديث: ديسمبر 2026.',
    ],
    [
      'We may update this policy when new features are added or legal requirements change. The latest version is always available inside the app on this page, and continuing to use the app after an update means you accept it.',
      'Last updated: December 2026.',
    ],
  ),
  _PolicySection(
    'التواصل معنا',
    'Contact us',
    [
      'لأي استفسار عن هذه السياسة أو عن خصوصيتك، تواصل مع المطوّر Ammar ZERODEV عبر الموقع: https://zerodev.site',
    ],
    [
      'For any question about this policy or your privacy, contact the developer Ammar ZERODEV through the website: https://zerodev.site',
    ],
  ),
];

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final l10n = AppL10n.of(context);
    return AppPage(
      title: l10n.privacyPolicy,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          Reveal(
            child: AppCard(
              glow: true,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
              child: Column(
                children: [
                  const IconBadge(icon: LucideIcons.shieldCheck, size: 56),
                  const SizedBox(height: 12),
                  Text(l10n.privacyPolicy,
                      textAlign: TextAlign.center,
                      style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    tr(context, 'توفيري | TAWFEERI  •  الإصدار $kAppVersion', 'Tawfeeri  •  Version $kAppVersion'),
                    textAlign: TextAlign.center,
                    style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Tk.s12),
          for (var i = 0; i < _policySections.length; i++) ...[
            _PolicyBlock(index: i + 1, section: _policySections[i], isAr: isAr),
            const SizedBox(height: Tk.s12),
          ],
        ],
      ),
    );
  }
}

class _PolicyBlock extends StatelessWidget {
  const _PolicyBlock({required this.index, required this.section, required this.isAr});
  final int index;
  final _PolicySection section;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final paragraphs = isAr ? section.ar : section.en;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$index.  ${isAr ? section.titleAr : section.titleEn}',
            style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: context.sem.accentText),
          ),
          const SizedBox(height: 10),
          for (final p in paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(p, style: context.tt.bodyMedium?.copyWith(height: 1.7)),
            ),
        ],
      ),
    );
  }
}
