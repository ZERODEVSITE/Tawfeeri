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
      child: AppBackdrop(child: child),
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
      child: AppBackdrop(child: child),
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
    final sem = Theme.of(context).extension<SemanticColors>()!;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: shell,
      // Same five destinations and behavior; the bar is a frosted glass capsule
      // and the selected item sits in a raised glass bubble.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s12),
          child: GlassBar(
            height: 74,
            radius: 34,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavItem(
                      icon: items[i].icon,
                      label: items[i].label,
                      selected: shell.currentIndex == i,
                      mutedColor: sem.mutedText,
                      textStyle: tt.labelSmall,
                      onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.mutedColor,
    required this.textStyle,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final Color mutedColor;
  final TextStyle? textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = selected ? cs.onSurface : mutedColor;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            constraints: const BoxConstraints(minWidth: 62, minHeight: 56),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: dark ? const [Color(0x66FFFFFF), Color(0x1FFFFFFF)] : const [Color(0xFFFFFFFF), Color(0xFFE2E9F0)],
                    )
                  : null,
              border: selected ? Border.all(color: dark ? const Color(0x66FFFFFF) : const Color(0xFFFFFFFF), width: 1.1) : null,
              boxShadow: selected
                  ? [BoxShadow(color: dark ? const Color(0x59000000) : const Color(0x263A4A5C), blurRadius: 12, offset: const Offset(0, 5))]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 23, color: fg),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle?.copyWith(color: fg, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
