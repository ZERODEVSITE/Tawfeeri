import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/account_other_screens.dart';
import 'package:tawfeeri/budget_stores_screens.dart';
import 'package:tawfeeri/home_dashboard_screen.dart';
import 'package:tawfeeri/inventory_screen.dart';
import 'package:tawfeeri/meals_screen.dart';
import 'package:tawfeeri/recipes_screens.dart';
import 'package:tawfeeri/shopping_screen.dart';
import 'package:tawfeeri/splash_onboarding_screens.dart';
import 'package:tawfeeri/tokens.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const HomeDashboardScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/meals', builder: (_, __) => const MealPlannerScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/shopping', builder: (_, __) => const ShoppingScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/inventory', builder: (_, __) => const InventoryScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/account', builder: (_, __) => const AccountScreen())]),
      ],
    ),
    GoRoute(path: '/household', builder: (_, __) => const HouseholdScreen()),
    GoRoute(path: '/budget', builder: (_, __) => const BudgetScreen()),
    GoRoute(path: '/stores', builder: (_, __) => const StoresScreen()),
    GoRoute(path: '/products', builder: (_, __) => const ProductsScreen()),
    GoRoute(path: '/recipes', builder: (_, __) => const RecipesLibraryScreen()),
    GoRoute(
      path: '/recipes/:id',
      builder: (_, state) => RecipeDetailScreen(recipeId: int.parse(state.pathParameters['id']!)),
    ),
    GoRoute(path: '/smart-cook', builder: (_, __) => const SmartCookScreen()),
    GoRoute(path: '/invoice-scanner', builder: (_, __) => const InvoiceScannerScreen()),
    GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
    GoRoute(path: '/backup', builder: (_, __) => const BackupScreen()),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
    GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
  ],
);

class _AppShell extends StatelessWidget {
  const _AppShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: Theme.of(context).extension<SemanticColors>()!.softBorder))),
        child: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(icon: const Icon(LucideIcons.home), label: l10n.navHome),
          NavigationDestination(icon: const Icon(LucideIcons.utensils), label: l10n.navMeals),
          NavigationDestination(icon: const Icon(LucideIcons.shoppingCart), label: l10n.navShopping),
          NavigationDestination(icon: const Icon(LucideIcons.package), label: l10n.navInventory),
          NavigationDestination(icon: const Icon(LucideIcons.user), label: l10n.navAccount),
        ],
      ),
      ),
    );
  }
}
