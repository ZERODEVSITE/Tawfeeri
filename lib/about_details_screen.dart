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
                    'توفيري تطبيق أندرويد يساعدك على التحكم في ميزانية الأكل، وتخطيط وجبات الأسبوع، ومعرفة ما في مطبخك، وتجهيز قائمة التسوق. كل ذلك في مكان واحد ويعمل على هاتفك بدون إنترنت.',
                    'Tawfeeri is an Android app that helps you control your food budget, plan the week\'s meals, know what is in your kitchen and prepare your shopping list, all in one place and working on your phone without internet.',
                  ),
                  style: context.tt.bodyMedium?.copyWith(height: 1.8),
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    context,
                    'الفكرة بسيطة: تحدد ميزانيتك، تختار وجباتك، فيحسب التطبيق ما ينقصك ويقدّر التكلفة، وتتابع مصروفك أولا بأول.',
                    'The idea is simple: set your budget, pick your meals, and the app works out what you are missing and estimates the cost, while you track your spending as you go.',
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
              'حدد ميزانية لفترة معينة وسجّل مصروفاتك بتصنيفاتها. يعرض لك التطبيق المتبقي ونسبة المستهلك ومتوسط الصرف اليومي والأسبوعي، ورسما لآخر 7 أيام، ويحذرك عندما تقترب من حد الميزانية أو تتجاوزه.',
              'Set a budget for a period and log expenses by category. The app shows what is left, the share used, the daily and weekly averages and a chart of the last 7 days, and warns you when you near or pass the limit.',
            ),
          ),
          _Feature(
            icon: Icons.receipt_long_rounded,
            title: tr(context, 'الفواتير', 'Invoices'),
            body: tr(
              context,
              'صوّر فاتورتك فيقرأ التطبيق النص منها على هاتفك بدون إنترنت (عربي وإنجليزي)، وتراجع البنود وتعدلها بنفسك ثم تحفظ الفاتورة كمصروف. تُحفظ صور الفواتير في مجلد توفيري على الهاتف. القراءة الآلية قد تخطئ أحيانا، لذلك راجع الأرقام قبل الحفظ.',
              'Photograph a receipt and the app reads its text on your phone without internet (Arabic and English). You review and edit the lines, then save the invoice as an expense. Photos are kept in the Tawfeeri folder on the phone. Automatic reading can make mistakes, so check the numbers before saving.',
            ),
          ),
          _Feature(
            icon: Icons.mic_rounded,
            title: tr(context, 'الإدخال بالصوت', 'Voice input'),
            body: tr(
              context,
              'في نماذج إضافة الصنف أو المخزون أو المصروف يمكنك أن تقول مثلا "لبن 2 لتر بـ 40 جنيه" فيملأ التطبيق الحقول. يستخدم خدمة التعرف على الصوت في هاتفك.',
              'In the add-item, add-to-inventory and add-expense forms you can say something like "bought 2 kg rice for 60" and the app fills in the fields. It uses your phone\'s speech recognition.',
            ),
          ),

          // ── Kitchen
          group(tr(context, 'مطبخك وأكلك', 'Your kitchen and food')),
          _Feature(
            icon: LucideIcons.utensils,
            title: tr(context, 'تخطيط الوجبات', 'Meal planning'),
            body: tr(
              context,
              'خطط وجباتك أيام الأسبوع على مواعيد الفطور والغداء والعشاء والسناك، واختر لكل وجبة وصفة وعدد الأفراد.',
              'Plan the week\'s meals into breakfast, lunch, dinner and snack slots, choosing a recipe and the number of servings for each.',
            ),
          ),
          _Feature(
            icon: LucideIcons.bookOpen,
            title: tr(context, 'مكتبة الوصفات', 'Recipe library'),
            body: tr(
              context,
              'أكثر من 200 وصفة مكتوبة بالعربية والإنجليزية بمقاديرها وخطواتها ووقت التحضير والطهي والتكلفة التقديرية، مقسمة إلى فطور وغداء وعشاء وشوربة ومأكولات بحرية وجانبية ومخبوزات وحلويات ومشروبات وسناك. يمكنك البحث وتفضيل ما يعجبك.',
              'More than 200 recipes in Arabic and English with ingredients, steps, prep and cook time and an estimated cost, grouped into breakfast, lunch, dinner, soups, seafood, sides, bakery, desserts, drinks and snacks. Search them and mark your favourites.',
            ),
          ),
          _Feature(
            icon: LucideIcons.sparkles,
            title: tr(context, 'الطبخ الذكي', 'Smart cook'),
            body: tr(
              context,
              'يرتب لك الوصفات حسب أربعة عوامل: مناسبتها لميزانيتك، وتوفر مكوناتها في مطبخك، وتفضيلاتك، وتنوع وجباتك الأخيرة. ويوضح لك المكونات الناقصة وتكلفتها الإضافية. كل ذلك يُحسب على جهازك بدون إنترنت.',
              'Ranks recipes by four things: how well they fit your budget, how many ingredients you already have, your preferences, and variety against recent meals. It shows the missing ingredients and their extra cost. It all runs on your device without internet.',
            ),
          ),
          _Feature(
            icon: Icons.inventory_2_rounded,
            title: tr(context, 'المخزون', 'Inventory'),
            body: tr(
              context,
              'سجل ما في مطبخك بكمياته ووحداته وتاريخ انتهاء صلاحيته. يميّز التطبيق الأصناف القريبة من الانتهاء أو المنتهية والأصناف التي قلّت كميتها.',
              'Record what is in your kitchen with quantities, units and expiry dates. The app highlights items that are close to expiring or expired and items that are running low.',
            ),
          ),
          _Feature(
            icon: LucideIcons.shoppingCart,
            title: tr(context, 'قوائم التسوق', 'Shopping lists'),
            body: tr(
              context,
              'يجهّز لك القائمة من وجباتك المخططة بعد خصم ما عندك في المخزون، مع سعر تقديري واقتراح متجر لكل صنف. تضيف أصنافك بنفسك وتعلّم ما اشتريته.',
              'Builds the list from your planned meals after subtracting what you already have, with an estimated price and a suggested store per item. You can add your own items and tick off what you bought.',
            ),
          ),
          _Feature(
            icon: Icons.storefront_rounded,
            title: tr(context, 'المتاجر والمنتجات', 'Stores and products'),
            body: tr(
              context,
              'قائمة بأكثر من 400 منتج بأسعار تقريبية، وتسجّل سعر كل منتج في كل متجر وتقارن بينها لتعرف أين تشتري.',
              'A list of more than 400 products with approximate prices. Record each product\'s price per store and compare them to see where to buy.',
            ),
          ),
          _Feature(
            icon: Icons.nightlight_round,
            title: tr(context, 'وضع رمضان', 'Ramadan mode'),
            body: tr(
              context,
              'يحوّل المخطط إلى فترات الإفطار والحلويات والسحور، ويفتح شاشة لرمضان بميزانية شهرية تُحسب من أول يوم رمضان، ومصروف يومي، واختصارات لوصفات رمضان.',
              'Switches the planner to iftar, sweets and suhoor slots and opens a Ramadan screen with a monthly budget counted from the first day of Ramadan, a daily allowance and shortcuts to Ramadan recipes.',
            ),
          ),
          _Feature(
            icon: Icons.menu_book_rounded,
            title: tr(context, 'أدلة المطبخ', 'Kitchen guides'),
            body: tr(
              context,
              'أزمنة السلق والشوي، وجدول حفظ الطعام، والسكاكين ودرجات الحرارة، ومواسم الخضار والفاكهة، ومحوّل المقادير بين الكوب والملعقة والجرام. كلها إرشادية، والأزمنة الفعلية تختلف حسب الفرن والحجم.',
              'Boiling and grilling times, a food storage chart, knives and temperatures, seasonal produce, and a converter between cups, spoons and grams. They are guidelines; real times vary with your oven and the size of the food.',
            ),
          ),

          // ── Family
          group(tr(context, 'أسرتك', 'Your family')),
          _Feature(
            icon: LucideIcons.users,
            title: tr(context, 'أفراد الأسرة والحساسية', 'Household and allergies'),
            body: tr(
              context,
              'أضف أفراد أسرتك بفئتهم العمرية ومعامل حصة كل فرد وحساسيتهم الغذائية. يستخدم التطبيق ذلك في حساب عدد الحصص، وينبهك إذا احتوت وصفة على ما قد يسبب الحساسية لأحدهم. التنبيه يعتمد على أسماء الوصفات ومكوناتها فقط، ولا يعرف محتوى الأطعمة المعبأة، فاقرأ الملصق دائما.',
              'Add your family with age group, a portion factor and food allergies for each person. The app uses this to work out portions and warns you when a recipe may contain something one of them is allergic to. The warning only sees recipe names and ingredients, never what is inside packaged food, so always read the label.',
            ),
          ),
          _Feature(
            icon: Icons.notifications_active_rounded,
            title: tr(context, 'التنبيهات', 'Reminders'),
            body: tr(
              context,
              'تنبيهات على هاتفك يمكنك تشغيل كل نوع منها أو إيقافه: تخطيط الوجبات، قرب انتهاء الصلاحية، انخفاض المخزون، الميزانية، والتسوق.',
              'Reminders on your phone, each of which you can turn on or off: meal planning, items about to expire, low stock, budget and shopping.',
            ),
          ),

          // ── Data
          group(tr(context, 'بياناتك', 'Your data')),
          _Feature(
            icon: Icons.shield_rounded,
            title: tr(context, 'تعمل على جهازك فقط', 'Stays on your device'),
            body: tr(
              context,
              'بياناتك مخزنة على هاتفك في قاعدة بيانات محلية. لا يحتاج التطبيق لحساب أو تسجيل دخول، ويعمل بالكامل بدون اتصال بالإنترنت. الروابط (الدعم والموقع) تُفتح في المتصفح أو التطبيق الذي تختاره.',
              'Your data is stored on your phone in a local database. The app needs no account or sign-in and works entirely without an internet connection. Links (support and website) open in the browser or app you choose.',
            ),
          ),
          _Feature(
            icon: Icons.folder_special_rounded,
            title: tr(context, 'النسخ الاحتياطي', 'Backups'),
            body: tr(
              context,
              'يُنشأ مجلد Download/Tawfeeri على الهاتف فيه الفواتير والنسخ الاحتياطية. يمكنك حفظ نسخة واستعادتها، أو تفعيل النسخ التلقائي (يوميا أو أسبوعيا أو شهريا مع الاحتفاظ بآخر 10 نسخ)، أو تصدير بياناتك كملف JSON أو المصروفات كملف CSV لفتحها في Excel. الاستعادة تستبدل بياناتك الحالية.',
              'A Download/Tawfeeri folder is created on the phone for invoices and backups. You can save and restore a backup, turn on automatic backups (daily, weekly or monthly, keeping the last 10), or export your data as JSON or your expenses as CSV for Excel. Restoring replaces your current data.',
            ),
          ),
          _Feature(
            icon: Icons.palette_rounded,
            title: tr(context, 'المظهر واللغة', 'Appearance and language'),
            body: tr(
              context,
              'مظهر فاتح أو داكن أو تلقائي حسب النظام، وواجهة عربية بالكامل من اليمين لليسار أو إنجليزية.',
              'Light, dark or automatic by system, and a fully right-to-left Arabic interface or English.',
            ),
          ),

          // ── Technical
          const SizedBox(height: Tk.s8),
          AppSection(tr(context, 'معلومات تقنية', 'Technical details')),
          AppCard(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Column(
              children: [
                _Fact(icon: LucideIcons.tag, label: l10n.versionLabel, value: d(kAppVersion)),
                _Fact(icon: Icons.android_rounded, label: tr(context, 'المنصة', 'Platform'), value: tr(context, 'أندرويد', 'Android')),
                _Fact(icon: Icons.code_rounded, label: tr(context, 'التقنية', 'Built with'), value: 'Flutter'),
                _Fact(icon: Icons.storage_rounded, label: tr(context, 'التخزين', 'Storage'), value: tr(context, 'قاعدة بيانات SQLite محلية', 'Local SQLite database')),
                _Fact(icon: Icons.wifi_off_rounded, label: tr(context, 'الاتصال', 'Connection'), value: tr(context, 'يعمل بدون إنترنت', 'Works without internet')),
                _Fact(icon: LucideIcons.userCheck, label: l10n.developerLabel, value: l10n.developerName, last: true),
              ],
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

/// A label and value row in the technical card.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value, this.last = false});
  final IconData icon;
  final String label;
  final String value;
  final bool last;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              Icon(icon, size: 20, color: context.sem.accentText),
              const SizedBox(width: 10),
              SizedBox(width: 90, child: Text(label, style: context.tt.bodySmall?.copyWith(color: context.sem.mutedText))),
              Expanded(child: Text(value, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w800))),
            ],
          ),
        ),
        if (!last) Container(height: 1, color: context.sem.softBorder),
      ],
    );
  }
}
