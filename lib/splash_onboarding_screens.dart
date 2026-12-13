import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 1100), _navigate);
  }

  void _navigate() {
    if (!mounted) return;
    final done = ref.read(settingsControllerProvider).onboardingDone;
    context.go(done ? '/home' : '/onboarding');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      backgroundColor: Tk.forestDeep,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            children: [
              const Spacer(),
              Image.asset('assets/splash_mark.png', width: 120, height: 120),
              const SizedBox(height: Tk.s20),
              Text(
                l10n.appTitle,
                style: context.tt.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: Tk.s8),
              Text(
                l10n.appTagline,
                style: context.tt.bodyMedium?.copyWith(color: Tk.gold),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: Tk.s24),
                child: Column(
                  children: [
                    Text(
                      l10n.poweredBy,
                      style: context.tt.labelMedium?.copyWith(color: Colors.white70),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.offlineBadge,
                      style: context.tt.labelSmall?.copyWith(color: Tk.fresh),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  Future<void> _finish() async {
    await ref.read(settingsControllerProvider.notifier).completeOnboarding();
    if (mounted) context.go('/home');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final pages = [
      (icon: LucideIcons.wallet, title: l10n.onboardingTitle1, desc: l10n.onboardingDesc1),
      (icon: LucideIcons.utensils, title: l10n.onboardingTitle2, desc: l10n.onboardingDesc2),
      (icon: LucideIcons.shoppingBag, title: l10n.onboardingTitle3, desc: l10n.onboardingDesc3),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: _finish, child: Text(l10n.skip)),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  final p = pages[i];
                  return Padding(
                    padding: const EdgeInsets.all(Tk.s32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: context.cs.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(p.icon, size: 52, color: context.cs.primary),
                        ),
                        const SizedBox(height: Tk.s32),
                        Text(
                          p.title,
                          textAlign: TextAlign.center,
                          style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: Tk.s12),
                        Text(
                          p.desc,
                          textAlign: TextAlign.center,
                          style: context.tt.bodyLarge?.copyWith(color: context.sem.mutedText),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _page == i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i ? context.cs.primary : context.sem.softBorder,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Tk.s24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (_page < pages.length - 1) {
                      _controller.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
                    } else {
                      _finish();
                    }
                  },
                  child: Text(_page == pages.length - 1 ? l10n.getStarted : l10n.next),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
