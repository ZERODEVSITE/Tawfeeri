import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';
import 'package:tawfeeri/design_kit.dart';

String formatMoney(Money m, BuildContext context) {
  final l10n = AppL10n.of(context);
  final locale = Localizations.localeOf(context).languageCode;
  final fmt = NumberFormat('#,##0.##', locale);
  return '${localizeDigits(fmt.format(m.major), locale)} ${l10n.egpShort}';
}

/// Western to Arabic-Indic digits when the app language is Arabic, so every
/// figure on screen uses one numeral system.
String localizeDigits(String s, String languageCode) {
  if (languageCode != 'ar') return s;
  const a = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return s.replaceAllMapped(RegExp(r'[0-9]'), (m) => a[int.parse(m[0]!)]);
}

String localizedUnit(Unit u, AppL10n l10n) => switch (u) {
      Unit.kg => l10n.unitKg,
      Unit.g => l10n.unitG,
      Unit.l => l10n.unitL,
      Unit.ml => l10n.unitMl,
      Unit.piece => l10n.unitPiece,
      Unit.pack => l10n.unitPack,
      Unit.bag => l10n.unitBag,
    };

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900, fontSize: 18),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 28,
      padding: const EdgeInsets.all(Tk.s24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconOrb(icon: icon, size: 64),
            const SizedBox(height: Tk.s12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w600),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: Tk.s16),
              GlassPill(label: actionLabel!, filled: true, onTap: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class EstimatedPriceBadge extends StatelessWidget {
  const EstimatedPriceBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Tk.r8),
        border: Border.all(color: context.sem.gold, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.info, size: 14, color: context.sem.gold),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              l10n.estPriceEditable,
              style: context.tt.labelSmall?.copyWith(color: context.sem.gold, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
