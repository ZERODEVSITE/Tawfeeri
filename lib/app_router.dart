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
      // Floating water bar: the active destination rides in a raised droplet
      // that springs between items and wobbles when it lands.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Tk.s16, 4, Tk.s16, Tk.s8),
          child: LiquidNavBar(
            items: items,
            index: shell.currentIndex,
            onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          ),
        ),
      ),
    );
  }
}
