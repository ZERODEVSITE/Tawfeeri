import 'package:flutter/material.dart';
import 'package:tawfeeri/invoices_screen.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/account_other_screens.dart';
import 'package:tawfeeri/budget_stores_screens.dart';
import 'package:tawfeeri/home_dashboard_screen.dart';
import 'package:tawfeeri/inventory_screen.dart';
import 'package:tawfeeri/meals_screen.dart';
import 'package:tawfeeri/ramadan_screen.dart';
import 'package:tawfeeri/recipes_screens.dart';
import 'package:tawfeeri/reference_screens.dart';
import 'package:tawfeeri/shopping_screen.dart';
import 'package:tawfeeri/splash_onboarding_screens.dart';
import 'package:tawfeeri/support_screen.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/design_kit.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/onboarding', pageBuilder: (_, state) => _fade(state, const OnboardingScreen())),
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, shell) => _fade(state, _AppShell(shell: shell)),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const HomeDashboardScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/meals', builder: (_, __) => const MealPlannerScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/shopping', builder: (_, __) => const ShoppingScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/inventory', builder: (_, __) => const InventoryScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/account', builder: (_, __) => const SettingsScreen())]),
      ],
    ),
    GoRoute(path: '/household', pageBuilder: (_, state) => _slide(state, const HouseholdScreen())),
    GoRoute(path: '/budget', pageBuilder: (_, state) => _slide(state, const BudgetScreen())),
    GoRoute(path: '/stores', pageBuilder: (_, state) => _slide(state, const StoresScreen())),
    GoRoute(path: '/products', pageBuilder: (_, state) => _slide(state, const ProductsScreen())),
    GoRoute(
      path: '/recipes',
      pageBuilder: (_, state) => _slide(
        state,
        RecipesLibraryScreen(
          initialCategory: state.uri.queryParameters['cat'],
          initialTag: state.uri.queryParameters['tag'],
        ),
      ),
    ),
    GoRoute(
      path: '/recipes/:id',
      pageBuilder: (_, state) => _slide(state, RecipeDetailScreen(recipeId: int.parse(state.pathParameters['id']!))),
    ),
    GoRoute(path: '/ramadan', pageBuilder: (_, state) => _slide(state, const RamadanScreen())),
    GoRoute(
      path: '/reference/:kind',
      pageBuilder: (_, state) => _slide(state, ReferenceScreen(kind: state.pathParameters['kind']!)),
    ),
    GoRoute(path: '/converter', pageBuilder: (_, state) => _slide(state, const ConverterScreen())),
    GoRoute(path: '/smart-cook', pageBuilder: (_, state) => _slide(state, const SmartCookScreen())),
    GoRoute(path: '/invoice-scanner', pageBuilder: (_, state) => _slide(state, const InvoiceScannerScreen())),
    GoRoute(path: '/notifications', pageBuilder: (_, state) => _slide(state, const NotificationsScreen())),
    GoRoute(path: '/backup', pageBuilder: (_, state) => _slide(state, const BackupScreen())),
    GoRoute(path: '/settings', pageBuilder: (_, state) => _slide(state, const SettingsScreen())),
    GoRoute(path: '/about', pageBuilder: (_, state) => _slide(state, const AboutScreen())),
    GoRoute(path: '/support', pageBuilder: (_, state) => _slide(state, const SupportScreen())),
  ],
);

/// Fade-through with a gentle zoom: continues the splash animation.
CustomTransitionPage<void> _fade(GoRouterState state, Widget child) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (context, anim, secondary, child) {
        final a = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween<double>(begin: 0.96, end: 1).animate(a), child: child),
        );
      },
    );

/// Fade + upward slide for pushed screens.
CustomTransitionPage<void> _slide(GoRouterState state, Widget child) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, anim, secondary, child) {
        final a = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(a), child: child),
        );
      },
    );

class _AppShell extends StatelessWidget {
  const _AppShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final items = <({IconData icon, String label})>[
      (icon: LucideIcons.home, label: l10n.navHome),
      (icon: LucideIcons.utensils, label: l10n.navMeals),
      (icon: LucideIcons.shoppingCart, label: l10n.navShopping),
      (icon: LucideIcons.package, label: l10n.navInventory),
      (icon: LucideIcons.settings, label: DS.of(context).navSettings),
    ];
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: shell,
      // Floating liquid-glass bar: the active destination sits in a rippling
      // water bubble that glides between items.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Tk.s16, 6, Tk.s16, Tk.s12),
          child: _GlassNavBar(
            items: items,
            index: shell.currentIndex,
            onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          ),
        ),
      ),
    );
  }
}

class _GlassNavBar extends StatelessWidget {
  const _GlassNavBar({required this.items, required this.index, required this.onTap});
  final List<({IconData icon, String label})> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final n = items.length;
    final slotX = -1 + (2 * index + 1) / n;
    return SizedBox(
      height: 86,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 72,
            child: GlassCard(blur: true, radius: 36, padding: EdgeInsets.zero, child: SizedBox.expand()),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                alignment: AlignmentDirectional(slotX, -1),
                child: FractionallySizedBox(
                  widthFactor: 1 / n,
                  child: const Center(child: LiquidBubble(size: 64)),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: _NavItem(
                      icon: items[i].icon,
                      label: items[i].label,
                      selected: index == i,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = dark ? Tk.textDark : Tk.textLight;
    final fg = selected ? on : context.sem.mutedText;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              height: selected ? 42 : 30,
              alignment: Alignment.center,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                scale: selected ? 1.12 : 1,
                child: Icon(icon, size: 24, color: fg),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, fontSize: 11.5, height: 1.3),
            ),
            const SizedBox(height: 11),
          ],
        ),
      ),
    );
  }
}
