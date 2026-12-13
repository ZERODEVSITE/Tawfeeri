import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';

String formatMoney(Money m, BuildContext context) {
  final l10n = AppL10n.of(context);
  final locale = Localizations.localeOf(context).languageCode;
  final fmt = NumberFormat('#,##0.##', locale);
  return '${fmt.format(m.major)} ${l10n.egpShort}';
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
            style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Tk.s24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: context.sem.mutedText),
              const SizedBox(height: Tk.s12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.tt.bodyMedium?.copyWith(color: context.sem.mutedText),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: Tk.s16),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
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
        color: context.sem.gold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Tk.r8),
        border: Border.all(color: context.sem.gold.withValues(alpha: 0.35)),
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
