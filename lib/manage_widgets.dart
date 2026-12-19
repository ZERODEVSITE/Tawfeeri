import 'package:flutter/material.dart';
import 'package:tawfeeri/design_kit.dart';
import 'package:tawfeeri/tokens.dart';

/// Summary banner at the top of the management screens: a rippling
/// liquid-glass panel with the main figure and optional small stats.
class ManageHero extends StatelessWidget {
  const ManageHero({super.key, required this.icon, required this.label, required this.value, this.stats = const []});
  final IconData icon;
  final String label;
  final String value;
  final List<({String label, String value})> stats;

  @override
  Widget build(BuildContext context) {
    final tt = context.tt;
    return Padding(
      padding: const EdgeInsets.only(bottom: Tk.s8),
      child: LiquidCard(
        radius: 30,
        amplitude: 2.6,
        seed: 1.1,
        beads: const [0.1, 0.66],
        padding: const EdgeInsets.all(Tk.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: tt.labelLarge?.copyWith(color: context.sem.mutedText, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(value, style: tt.displaySmall?.copyWith(fontWeight: FontWeight.w900, height: 1.1)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                IconOrb(icon: icon, size: 58),
              ],
            ),
            if (stats.isNotEmpty) ...[
              const SizedBox(height: Tk.s16),
              Row(
                children: [
                  for (var i = 0; i < stats.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: GlassCard(
                        radius: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(stats[i].value, style: tt.titleMedium?.copyWith(color: context.sem.accentText, fontWeight: FontWeight.w900)),
                            Text(stats[i].label,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.labelSmall?.copyWith(color: context.sem.mutedText)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
