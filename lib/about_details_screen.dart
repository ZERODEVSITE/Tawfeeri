import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart' show localizeDigits;
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/privacy_policy_screen.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// "About the app" in full: what Tawfeeri is, every feature it really has,
/// where the data lives and the technical facts. Everything here describes
/// behaviour that exists in the app today.
class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    String d(String v) => localizeDigits(v, lang);

    Widget group(String title) => Padding(
          padding: const EdgeInsets.only(top: Tk.s8),
          child: AppSection(title),
        );

    return AppPage(
      title: tr(context, 'عن التطبيق بالتفصيل', 'About the app in detail'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          // ── Hero
          HeroCard(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
            child: Column(
              children: [
                Image.asset('assets/logo_mark_gold.png', width: 110, fit: BoxFit.contain),
                const SizedBox(height: 14),
                Text(l10n.appTitle, textAlign: TextAlign.center, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(l10n.appTagline, textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.sem.accentText, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppChip(label: l10n.offlineBadge, icon: Icons.wifi_off_rounded, color: context.sem.success),
                    AppChip(label: '${l10n.versionLabel} ${d(kAppVersion)}', icon: LucideIcons.tag),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s16),

          // ── What it is
          AppCard(
            radius: 24,
            padding: const EdgeInsets.all(Tk.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(context, 'ما هو توفيري؟', 'What is Tawfeeri?'), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Text(
                  tr(
                    context,
                    'توفيري تطبيق أندرويد ينظّم ميزانية الطعام ومصروفاتك، ويخطط وجباتك، ويعرّفك بما في مطبخك، ويجهّز قائمة التسوق. بياناتك على هاتفك والتطبيق يعمل بدون إنترنت.',
                    'Tawfeeri is an Android app that organises your food budget and spending, plans your meals, tracks what is in your kitchen and prepares your shopping list. Your data stays on your phone and the app works without internet.',
                  ),
                  style: context.tt.bodyMedium?.copyWith(height: 1.8),
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    context,
                    'الفكرة: تحدد ميزانيتك وتسجل مصروفاتك، وتولّد خطة وجبات من وصفات التطبيق، فيجهّز لك قائمة التسوق بعد خصم ما عندك في المخزون، وعند الشراء تنتقل الأصناف إلى مخزونك.',
                    'The idea: set your budget and log your spending, generate a meal plan from the app\'s recipes, and it prepares your shopping list after subtracting what you already have; when you buy, the items move into your inventory.',
                  ),
                  style: context.tt.bodyMedium?.copyWith(height: 1.8, color: context.sem.mutedText),
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s12),

          // ── Numbers
          Row(
            children: [
              Expanded(child: _Num(value: '+${d('200')}', label: tr(context, 'وصفة بخطوات كاملة', 'Recipes with full steps'))),
              const SizedBox(width: 10),
              Expanded(child: _Num(value: '+${d('400')}', label: tr(context, 'منتج بسعر تقريبي', 'Products with prices'))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Num(value: d('5'), label: tr(context, 'أدلة للمطبخ', 'Kitchen guides'))),
              const SizedBox(width: 10),
              Expanded(child: _Num(value: tr(context, 'عربي • EN', 'AR • EN'), label: tr(context, 'اللغتان العربية والإنجليزية', 'Arabic and English'))),
            ],
          ),
          const SizedBox(height: Tk.s16),

          // ── Money
          group(tr(context, 'فلوسك', 'Your money')),
          _Feature(
            icon: LucideIcons.wallet,
            title: tr(context, 'الميزانية والمصروفات', 'Budget and expenses'),
            body: tr(
              context,
              'حدد ميزانية يومية أو أسبوعية أو شهرية، وسجّل مصروفاتك بتصنيفاتها. تعرض الشاشة المتبقي ونسبة المستهلك ومتوسط الصرف اليومي والأسبوعي ورسما لآخر 7 أيام، وحالة الميزانية (ممتاز، قريب من الحد، أو تجاوزت). ويمكنك التراجع عن حذف أي مصروف.',
              'Set a daily, weekly or monthly budget and log expenses by category. The screen shows what is left, the share used, the daily and weekly averages, a chart of the last 7 days and the budget status (good, near the limit or exceeded). You can undo the deletion of any expense.',
            ),
          ),
          _Feature(
            icon: Icons.receipt_long_rounded,
            title: tr(context, 'الفواتير', 'Invoices'),
            body: tr(
              context,
              'صوّر فاتورتك بالكاميرا أو اختر صورة من المعرض ورتّبها في تصنيف (بقالة، كهرباء، مياه، غاز، أخرى، أو تصنيف جديد تكتبه). اكتب الإجمالي إن أردت فيُسجَّل كمصروف. تعرض الشاشة ملخص كل شهر مقارنا بالشهر السابق وترتيب التصنيفات حسب الإنفاق، ويمكنك تعديل الفاتورة أو تغيير صورتها أو مشاركتها أو حذفها. التطبيق لا يقرأ نص الفاتورة تلقائيا، فالإجمالي تكتبه بنفسك.',
              'Photograph a receipt with the camera or pick one from the gallery and file it under a category (groceries, electricity, water, gas, other, or a new one you type). Enter the total if you like and it is logged as an expense. The screen shows a monthly summary compared with the previous month and ranks categories by spending; you can edit an invoice, replace its photo, share it or delete it. The app does not read the receipt text automatically, so you type the total yourself.',
            ),
          ),
          _Feature(
            icon: Icons.mic_rounded,
            title: tr(context, 'الإدخال بالصوت', 'Voice input'),
            body: tr(
              context,
              'في نماذج إضافة صنف للتسوق، وإضافة للمخزون، وتسجيل المصروف، قل مثلا "لبن 2 لتر بـ 40 جنيه" فيملأ التطبيق الاسم والكمية والوحدة والسعر. يستخدم خدمة التعرف على الصوت في هاتفك.',
              'In the add-to-shopping, add-to-inventory and add-expense forms, say something like "bought 2 kg rice for 60" and the app fills in the name, quantity, unit and price. It uses your phone\'s speech recognition.',
            ),
          ),

          // ── Kitchen
          group(tr(context, 'مطبخك وأكلك', 'Your kitchen and food')),
          _Feature(
            icon: LucideIcons.utensils,
            title: tr(context, 'مخطط الوجبات', 'Meal planner'),
            body: tr(
              context,
              'ولّد خطة تلقائية ليوم أو أسبوع أو شهر تبدأ من اليوم، تراعي ميزانيتك وعدد حصص أسرتك وما في مخزونك، أو أضف وجباتك بنفسك على فطار وغداء وعشاء وسناك. تظهر لكل وجبة حصصها وتكلفتها التقديرية. وعند اختيار "تأكيد الطهي وخصم المكونات" يخصم التطبيق مكونات الوصفة من المخزون.',
              'Generate an automatic plan for a day, a week or a month starting today, based on your budget, your household portions and what is in your inventory, or add meals yourself to breakfast, lunch, dinner and snack. Each meal shows its portions and estimated cost. Choosing "confirm cooking and deduct ingredients" removes the recipe\'s ingredients from your inventory.',
            ),
          ),
          _Feature(
            icon: LucideIcons.bookOpen,
            title: tr(context, 'الوصفات', 'Recipes'),
            body: tr(
              context,
              'أكثر من 200 وصفة بالعربية والإنجليزية، لكل وصفة مقاديرها وخطواتها ووقت التحضير ووقت الطهي وعدد الحصص والتكلفة التقديرية. صنّفها حسب المطبخ (مصري وعربي أو غربي) أو الفئة (فطار، غداء، عشاء، شوربة، مأكولات بحرية، سلطات وجنبات، معجنات وخبز، حلويات، مشروبات، سناكس) أو وسوم مثل رمضان وسحور وللأطفال وصحي واقتصادي ونباتي وسريع. ابحث وفضّل ما يعجبك، وأضف وصفاتك الخاصة، واشطب المكونات التي جهّزتها أثناء الطبخ.',
              'More than 200 recipes in Arabic and English, each with ingredients, steps, prep time, cook time, servings and an estimated cost. Browse by cuisine (Egyptian and Arab, or Western), category (breakfast, lunch, dinner, soups, seafood, salads and sides, bakery, desserts, drinks, snacks) or tags such as Ramadan, suhoor, kids, healthy, budget, vegetarian and quick. Search, mark favourites, add your own recipes and tick off ingredients as you prepare them.',
            ),
          ),
          _Feature(
            icon: LucideIcons.chefHat,
            title: tr(context, 'ماذا يمكنني أن أطبخ اليوم؟', 'What can I cook today?'),
            body: tr(
              context,
              'اختر المكونات المتوفرة عندك أو فعّل استخدام مخزون المنزل، فيعرض لك الوصفات الممكنة مرتبة حسب ما تملكه منها، مع عدد المكونات المتوفرة والناقصة. لا يقترح وصفات تتعارض مع حساسية مسجلة. يُحسب كل ذلك على هاتفك بدون إنترنت.',
              'Pick the ingredients you have or switch on "use home inventory" and it lists the recipes you can make, ranked by how much of each you already own, with the number of available and missing ingredients. It skips recipes that conflict with a registered allergy. Everything is worked out on your phone without internet.',
            ),
          ),
          _Feature(
            icon: Icons.inventory_2_rounded,
            title: tr(context, 'المخزون', 'Inventory'),
            body: tr(
              context,
              'سجّل ما في مطبخك بكمياته ووحداته وتاريخ انتهاء صلاحيته. ابحث، وصفّ بين الكل والقليل والقريب من الانتهاء، وتظهر علامة على كل صنف منتهٍ أو قريب الانتهاء أو قليل الكمية.',
              'Record what is in your kitchen with quantities, units and expiry dates. Search, and filter between all, low stock and expiring soon; each expired, expiring or low item carries a tag.',
            ),
          ),
          _Feature(
            icon: LucideIcons.shoppingCart,
            title: tr(context, 'قوائم التسوق', 'Shopping lists'),
            body: tr(
              context,
              'ولّد القائمة من خطة وجباتك الحالية: يجمع التطبيق مكونات الوصفات ويخصم ما عندك في المخزون ويقدّر السعر ويقترح متجرا لكل صنف عندما يتوفر له سعر. أضف أصنافك بنفسك، وشارك القائمة كنص. وعند "تسجيل كمصروف" تنتقل الأصناف التي اشتريتها إلى المخزون وتُشطب من القائمة، ويمكنك إدخال المبلغ المدفوع ليُسجّل مصروفا.',
              'Generate the list from your current meal plan: the app adds up the recipe ingredients, subtracts what you already have, estimates the price and suggests a store for each item when a price is known. Add your own items and share the list as text. With "record as expense", the items you bought move into your inventory and leave the list, and you can enter the amount paid to log it as an expense.',
            ),
          ),
          _Feature(
            icon: Icons.storefront_rounded,
            title: tr(context, 'المتاجر والمنتجات', 'Stores and products'),
            body: tr(
              context,
              'أضف محلاتك (سوبر ماركت، بقالة، خضار وفاكهة، جزار، دواجن، أسماك، مخبز) وعلّم المفضلة وما يوصّل. وفي قائمة المنتجات (أكثر من 400 منتج بتصنيفاتها وأسعارها التقريبية) سجّل سعر كل منتج في كل محل وقارن بينها، فيظهر لك الأرخص.',
              'Add your stores (supermarket, grocery, produce, butcher, poultry, fish, bakery) and mark favourites and those that deliver. In the product list (more than 400 products with categories and approximate prices) record each product\'s price in each store and compare them; the cheapest is marked.',
            ),
          ),
          _Feature(
            icon: Icons.nightlight_round,
            title: tr(context, 'وضع رمضان', 'Ramadan mode'),
            body: tr(
              context,
              'عند تفعيله تتحول فترات الخطة إلى إفطار وسحور وحلو وفاصل، ويفتح شاشة لرمضان فيها ميزانية الشهر والمصروف منذ أول يوم والمتبقي والمتاح يوميا. تاريخ أول يوم رمضان مبدئي تقريبي وتعدله بنفسك. وفيها اختصارات لوصفات رمضان من شوربات وحلويات ومشروبات وسحور.',
              'When on, plan slots become iftar, suhoor and sweets, and a Ramadan screen shows the month\'s budget, spending since the first day, what is left and the daily allowance. The first-day date is an approximate default that you can change, and there are shortcuts to Ramadan soups, sweets, drinks and suhoor recipes.',
            ),
          ),
          _Feature(
            icon: Icons.menu_book_rounded,
            title: tr(context, 'أدلة المطبخ', 'Kitchen guides'),
            body: tr(
              context,
              'أزمنة السلق والشوي (بيض ولحوم ودجاج وأسماك وخضار وحبوب ومخبوزات وطنجرة ضغط وقلاية هوائية)، وجدول حفظ الطعام في الثلاجة والفريزر، والسكاكين ودرجات الحرارة، ومواسم الخضار والفاكهة، ومحوّل المقادير بين الكوب والملعقة والجرام. كلها إرشادية، والأزمنة الفعلية تختلف حسب الفرن والحجم.',
              'Boiling and grilling times (eggs, meat, poultry, fish, vegetables, grains, baking, pressure cooker and air fryer), a food storage chart for fridge and freezer, knives and temperatures, seasonal produce, and a converter between cups, spoons and grams. They are guidelines; real times vary with your oven and the size of the food.',
            ),
          ),

          // ── Family
          group(tr(context, 'أسرتك', 'Your family')),
          _Feature(
            icon: LucideIcons.users,
            title: tr(context, 'أفراد الأسرة والحساسية', 'Household and allergies'),
            body: tr(
              context,
              'أضف كل فرد بفئته العمرية ومعامل حصته وحساسيته الغذائية. يستخدم التطبيق معاملات الحصص لحساب عدد الحصص في الخطة والمشتريات، ويستبعد الوصفات التي قد تتعارض مع الحساسية من الخطة التلقائية ومن "ماذا يمكنني أن أطبخ اليوم؟"، ويحذّرك في وجبات الخطة. التنبيه يعتمد على أسماء الوصفات ومكوناتها فقط، فاقرأ ملصق المنتجات المعبأة دائما.',
              'Add each person with an age group, a portion factor and food allergies. The app uses portion factors to work out servings in the plan and shopping, leaves out recipes that may conflict with an allergy from the automatic plan and from "What can I cook today?", and warns you on plan meals. The warning only sees recipe names and ingredients, so always read the label on packaged food.',
            ),
          ),
          _Feature(
            icon: Icons.notifications_active_rounded,
            title: tr(context, 'التنبيهات', 'Reminders'),
            body: tr(
              context,
              'خمسة أنواع تشغّل كل نوع منها أو توقفه من الإعدادات: تذكير الوجبات (9 صباحا)، وقرب انتهاء الصلاحية (11 صباحا)، وانخفاض المخزون (5 مساء)، والتسوق (6 مساء)، وتنبيه الميزانية عند الاقتراب من حدها أو تجاوزه. تُجدول على هاتفك لأيام قادمة.',
              'Five types, each of which you can switch on or off in Settings: meal reminder (9 AM), items about to expire (11 AM), low stock (5 PM), shopping (6 PM), and a budget alert when you near or pass the limit. They are scheduled on your phone for the coming days.',
            ),
          ),

          // ── Data
          group(tr(context, 'بياناتك', 'Your data')),
          _Feature(
            icon: Icons.shield_rounded,
            title: tr(context, 'على هاتفك فقط', 'On your phone only'),
            body: tr(
              context,
              'بياناتك في قاعدة بيانات على هاتفك. لا حساب ولا تسجيل دخول، ويعمل التطبيق بالكامل بدون اتصال بالإنترنت. يطلب منك اسمك وصورتك ليعرضهما في الشاشة الرئيسية. الروابط (الدعم والموقع) تُفتح في المتصفح أو التطبيق الذي تختاره.',
              'Your data lives in a database on your phone. There is no account or sign-in and the app works entirely without an internet connection. It asks for your name and photo to show on the home screen. Links (support and website) open in the browser or app you choose.',
            ),
          ),
          _Feature(
            icon: Icons.folder_special_rounded,
            title: tr(context, 'النسخ الاحتياطي', 'Backups'),
            body: tr(
              context,
              'يحفظ التطبيق الفواتير والنسخ الاحتياطية في مجلد اسمه Tawfeeri APP في وحدة التخزين الداخلية للهاتف، وفيه المجلدات Invoices وBackups وProfile. لإنشائه يطلب التطبيق إذن الوصول إلى الملفات. من شاشة النسخ الاحتياطي: احفظ نسخة واستعدها من المجلد، أو فعّل النسخ التلقائي (يوميا أو أسبوعيا أو شهريا، مع الاحتفاظ بآخر 10 نسخ)، أو صدّر بياناتك كملف JSON وشاركه واستورده، أو صدّر المصروفات كملف CSV لفتحها في Excel. تشمل النسخة بيانات الأسرة والميزانيات والمخزون والخطط والقوائم والمصروفات والمتاجر والأسعار وسجلات الفواتير وما أضفته من منتجات ووصفات، ولا تشمل صور الفواتير. الاستعادة تستبدل بياناتك الحالية.',
              'The app keeps invoices and backups in a folder named Tawfeeri APP in the phone\'s internal storage, with the folders Invoices, Backups and Profile. To create it the app asks for access to files. From the Backup screen you can save a backup and restore it from the folder, turn on automatic backups (daily, weekly or monthly, keeping the last 10), export your data as a JSON file to share and import, or export expenses as CSV for Excel. A backup covers household, budgets, inventory, plans, lists, expenses, stores, prices, invoice records and any products and recipes you added, but not invoice photos. Restoring replaces your current data.',
            ),
          ),
          _Feature(
            icon: Icons.palette_rounded,
            title: tr(context, 'اللغة والمظهر والعملة', 'Language, appearance and currency'),
            body: tr(
              context,
              'واجهة عربية بالكامل من اليمين لليسار أو إنجليزية، ومظهر فاتح أو داكن أو حسب النظام. العملة الجنيه المصري.',
              'A fully right-to-left Arabic interface or English, and a light, dark or system theme. The currency is the Egyptian pound.',
            ),
          ),

          const SizedBox(height: Tk.s16),
          SizedBox(
            width: double.infinity,
            child: AppPill(
              filled: true,
              icon: LucideIcons.shieldCheck,
              label: l10n.privacyPolicy,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen())),
            ),
          ),
        ],
      ),
    );
  }
}

/// A big figure with a caption.
class _Num extends StatelessWidget {
  const _Num({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: context.sem.accentText)),
          ),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.labelSmall?.copyWith(color: context.sem.mutedText, height: 1.4)),
        ],
      ),
    );
  }
}

/// One feature: icon, title and a plain description.
class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        radius: 22,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon: icon, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(title, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w900, fontSize: 16, height: 1.3)),
                  ),
                  const SizedBox(height: 6),
                  Text(body, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText, height: 1.75)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
