import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:tawfeeri/common_widgets.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/tr.dart';

/// Suggested first day of Ramadan 2027. It depends on moon sighting, so the
/// user can change it from the screen.
const String kRamadanSuggestedStart = '2027-02-08';

const int _kRamadanDays = 30;

class RamadanScreen extends ConsumerWidget {
  const RamadanScreen({super.key});

  Future<void> _pickStart(BuildContext context, WidgetRef ref, DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2040),
    );
    if (picked == null) return;
    await ref
        .read(settingsControllerProvider.notifier)
        .setRamadanPlan(start: picked.toIso8601String().substring(0, 10));
  }

  Future<void> _editBudget(BuildContext context, WidgetRef ref, int currentMinor) async {
    final l10n = AppL10n.of(context);
    final controller = TextEditingController(
      text: currentMinor > 0 ? (currentMinor / 100).toStringAsFixed(currentMinor % 100 == 0 ? 0 : 2) : '',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'ميزانية رمضان', 'Ramadan budget')),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: tr(ctx, 'المبلغ لكامل الشهر', 'Amount for the whole month'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(controller.text), child: Text(l10n.save)),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    final money = Money.tryParse(result);
    if (money == null) return;
    await ref.read(settingsControllerProvider.notifier).setRamadanPlan(budgetMinor: money.minor);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final spent = ref.watch(ramadanSpendProvider).valueOrNull ?? Money.zero;

    final startIso = settings.ramadanStart.isEmpty ? kRamadanSuggestedStart : settings.ramadanStart;
    final parsed = DateTime.tryParse(startIso) ?? DateTime.parse(kRamadanSuggestedStart);
    final startUtc = DateTime.utc(parsed.year, parsed.month, parsed.day);
    final now = DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final dayDiff = todayUtc.difference(startUtc).inDays;

    final String status;
    final int daysLeft;
    if (dayDiff < 0) {
      daysLeft = _kRamadanDays;
      status = tr(context, 'يبدأ رمضان بعد ${-dayDiff} يوم', 'Ramadan starts in ${-dayDiff} days');
    } else if (dayDiff >= _kRamadanDays) {
      daysLeft = 0;
      status = tr(context, 'انتهى شهر رمضان', 'Ramadan has ended');
    } else {
      daysLeft = _kRamadanDays - dayDiff;
      status = tr(context, 'اليوم ${dayDiff + 1} من $_kRamadanDays', 'Day ${dayDiff + 1} of $_kRamadanDays');
    }

    final budget = Money(settings.ramadanBudgetMinor);
    final hasBudget = budget.minor > 0;
    final remaining = Money(budget.minor - spent.minor);
    final ratio = hasBudget ? (spent.minor / budget.minor).clamp(0.0, 1.0).toDouble() : 0.0;
    final overBudget = hasBudget && remaining.minor < 0;
    final perDay = (hasBudget && daysLeft > 0 && remaining.minor > 0)
        ? Money((remaining.minor / daysLeft).round())
        : Money.zero;

    Widget stat(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text(label, style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText))),
              Text(value, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: color == null ? null : readableOn(context, color))),
            ],
          ),
        );

    Widget shortcut(IconData icon, String title, String subtitle, String route) => BentoTile(
          leading: IconOrb(icon: icon, size: 44),
          title: title,
          subtitle: subtitle,
          trailing: Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded),
          trailingTop: true,
          onTap: () => route == '/meals' ? context.go(route) : context.push(route),
        );

    return GlassPage(
      title: tr(context, 'وضع رمضان', 'Ramadan mode'),
      subtitle: status,
      body: bentoList(
        padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s32),
        children: [
          GlassCard(
            glow: settings.ramadanMode,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const IconOrb(icon: Icons.nights_stay_rounded, size: 44),
              title: Text(tr(context, 'تفعيل وضع رمضان', 'Turn on Ramadan mode'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(tr(context, 'خطة إفطار وسحور، وصفات رمضان، وميزانية الشهر',
                  'Iftar and suhoor planning, Ramadan recipes and a monthly budget')),
              value: settings.ramadanMode,
              onChanged: (v) => ref.read(settingsControllerProvider.notifier).setRamadanMode(v),
            ),
          ),
          const SizedBox(height: Tk.s12),
          GlassTile(
            leading: const IconOrb(icon: Icons.calendar_month_rounded, size: 46),
            title: tr(context, 'أول يوم في رمضان', 'First day of Ramadan'),
            subtitle: settings.ramadanStart.isEmpty
                ? tr(context, '$startIso (تاريخ تقريبي، اضغط لتعديله)', '$startIso (approximate, tap to change)')
                : startIso,
            trailing: const Icon(Icons.edit_rounded, size: 20),
            onTap: () => _pickStart(context, ref, parsed),
          ),
          const SizedBox(height: Tk.s12),
          GlassSection(tr(context, 'ميزانية رمضان', 'Ramadan budget')),
          GlassCard(
            glow: hasBudget,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!hasBudget)
                  Text(
                    tr(context, 'حدّد مبلغا لكامل الشهر وسنحسب لك المتاح يوميا.',
                        'Set an amount for the whole month and we will work out your daily allowance.'),
                    style: context.tt.bodyMedium?.copyWith(height: 1.5),
                  )
                else ...[
                  GlowBar(value: ratio, height: 10, color: overBudget ? context.sem.danger : Tk.accent),
                  const SizedBox(height: Tk.s12),
                  stat(tr(context, 'الميزانية', 'Budget'), formatMoney(budget, context)),
                  stat(tr(context, 'المصروف منذ بداية رمضان', 'Spent since Ramadan began'), formatMoney(spent, context)),
                  stat(
                    tr(context, 'المتبقي', 'Remaining'),
                    formatMoney(remaining, context),
                    color: overBudget ? context.sem.danger : Tk.accent,
                  ),
                  if (daysLeft > 0)
                    stat(tr(context, 'المتاح يوميا ($daysLeft يوم متبقي)', 'Daily allowance ($daysLeft days left)'),
                        formatMoney(perDay, context)),
                ],
                const SizedBox(height: Tk.s12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _editBudget(context, ref, settings.ramadanBudgetMinor),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: Text(hasBudget
                            ? tr(context, 'تعديل الميزانية', 'Edit budget')
                            : tr(context, 'تحديد الميزانية', 'Set budget')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/budget'),
                        icon: const Icon(Icons.add_card_rounded, size: 18),
                        label: Text(tr(context, 'سجّل مصروفا', 'Log spending')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Tk.s12),
          GlassSection(tr(context, 'اختصارات رمضان', 'Ramadan shortcuts')),
          shortcut(Icons.auto_awesome_rounded, tr(context, 'خطة الإفطار والسحور', 'Iftar and suhoor plan'),
              tr(context, 'ولّد خطة تلقائية للأسبوع أو الشهر', 'Generate a weekly or monthly plan'), '/meals'),
          shortcut(Icons.nights_stay_rounded, tr(context, 'وصفات رمضان', 'Ramadan recipes'),
              tr(context, 'كل ما يناسب موائد رمضان', 'Everything for Ramadan tables'), '/recipes?tag=ramadan'),
          shortcut(Icons.soup_kitchen_rounded, tr(context, 'شوربات الإفطار', 'Iftar soups'),
              tr(context, 'لسان عصفور والعدس والخضار', 'Orzo, lentil and vegetable soups'), '/recipes?cat=soup&tag=ramadan'),
          shortcut(Icons.cake_rounded, tr(context, 'حلويات رمضان', 'Ramadan sweets'),
              tr(context, 'كنافة وقطايف وبسبوسة وأم علي', 'Kunafa, qatayef, basbousa, Om Ali'), '/recipes?cat=dessert&tag=ramadan'),
          shortcut(Icons.local_cafe_rounded, tr(context, 'مشروبات رمضان', 'Ramadan drinks'),
              tr(context, 'كركديه وتمر هندي وقمر الدين وخروب', 'Hibiscus, tamarind, apricot, carob'), '/recipes?cat=drink&tag=ramadan'),
          shortcut(Icons.free_breakfast_rounded, tr(context, 'وجبات السحور', 'Suhoor meals'),
              tr(context, 'خفيفة ومشبعة', 'Light and filling'), '/recipes?tag=suhoor'),
          const SizedBox(height: Tk.s8),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(context, 'نصائح لتوفير ميزانية رمضان', 'Tips to stretch your Ramadan budget'),
                    style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  tr(
                    context,
                    '• خطّط لأسبوع كامل واشترِ مرة واحدة بدل الشراء اليومي.\n'
                        '• حضّر الشوربة والمحشي مرة وجمّد الزيادة.\n'
                        '• استخدم بواقي الإفطار في السحور (فتة، فول، عجة).\n'
                        '• قارن أسعار المتاجر قبل شراء الكميات الكبيرة.',
                    '• Plan a whole week and shop once instead of daily.\n'
                        '• Cook soup and stuffed vegetables once and freeze extras.\n'
                        '• Turn iftar leftovers into suhoor (fatta, ful, omelettes).\n'
                        '• Compare store prices before buying in bulk.',
                  ),
                  style: context.tt.bodyMedium?.copyWith(height: 1.7),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
