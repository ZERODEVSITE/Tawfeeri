import 'package:flutter/material.dart';
import 'package:tawfeeri/tokens.dart';

/// Summary banner at the top of the management screens. One solid app colour
/// (Tk.accent) with white text, so it matches the rest of the app.
class ManageHero extends StatelessWidget {
  const ManageHero({super.key, required this.icon, required this.label, required this.value, this.stats = const []});
  final IconData icon;
  final String label;
  final String value;
  final List<({String label, String value})> stats;

  @override
  Widget build(BuildContext context) {
    final tt = context.tt;
    return Container(
      margin: const EdgeInsets.only(bottom: Tk.s16),
      padding: const EdgeInsets.all(Tk.s20),
      decoration: BoxDecoration(gradient: Tk.heroGradient, borderRadius: BorderRadius.circular(Tk.r28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: tt.labelLarge?.copyWith(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(value, style: tt.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.1)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
            ],
          ),
          if (stats.isNotEmpty) ...[
            const SizedBox(height: Tk.s16),
            Row(
              children: [
                for (var i = 0; i < stats.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(stats[i].value, style: tt.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
                          Text(stats[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.labelSmall?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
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
    );
  }
}
