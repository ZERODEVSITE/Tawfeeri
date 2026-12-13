import 'package:flutter/material.dart';
import 'package:tawfeeri/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tawfeeri/lucide_icons.dart';
import 'package:tawfeeri/providers.dart';
import 'package:tawfeeri/tokens.dart';
import 'package:tawfeeri/design_kit.dart';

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
      backgroundColor: Tk.bgDeep,
      body: AppBackdropAlways(
        child: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            children: [
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.30), blurRadius: 60, spreadRadius: 6)],
                ),
                child: Image.asset('assets/splash_mark.png', width: 120, height: 120),
              ),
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
                      style: context.tt.labelSmall?.copyWith(color: Tk.mint),
                    ),
                  ],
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

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  final _nameCtrl = TextEditingController();
  int _page = 0;

  Future<void> _finish() async {
    final notifier = ref.read(settingsControllerProvider.notifier);
    if (_nameCtrl.text.trim().isNotEmpty) await notifier.setUserName(_nameCtrl.text);
    await notifier.completeOnboarding();
    if (mounted) context.go('/home');
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final ds = DS.of(context);
    final pages = [
      (icon: LucideIcons.userCheck, title: ds.nameTitle, desc: ds.nameDesc),
      (icon: LucideIcons.wallet, title: l10n.onboardingTitle1, desc: l10n.onboardingDesc1),
      (icon: LucideIcons.utensils, title: l10n.onboardingTitle2, desc: l10n.onboardingDesc2),
      (icon: LucideIcons.shoppingBag, title: l10n.onboardingTitle3, desc: l10n.onboardingDesc3),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: AppBackdrop(
        child: SafeArea(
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
                  onPageChanged: (i) {
                    FocusScope.of(context).unfocus();
                    setState(() => _page = i);
                  },
                  itemBuilder: (context, i) {
                    final p = pages[i];
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: Tk.s32, vertical: Tk.s16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * 0.55),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 132,
                              height: 132,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(colors: [Tk.mint.withValues(alpha: 0.28), Tk.mint.withValues(alpha: 0.06)]),
                                border: Border.all(color: Tk.mint.withValues(alpha: 0.5), width: 1.4),
                                boxShadow: [BoxShadow(color: Tk.mint.withValues(alpha: 0.30), blurRadius: 40, spreadRadius: -4)],
                              ),
                              child: Icon(p.icon, size: 58, color: Tk.mint),
                            ),
                            const SizedBox(height: Tk.s32),
                            Text(
                              p.title,
                              textAlign: TextAlign.center,
                              style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: Tk.s12),
                            Text(
                              p.desc,
                              textAlign: TextAlign.center,
                              style: context.tt.bodyLarge?.copyWith(color: context.sem.mutedText, height: 1.6),
                            ),
                            if (i == 0) ...[
                              const SizedBox(height: Tk.s32),
                              TextField(
                                controller: _nameCtrl,
                                textAlign: TextAlign.center,
                                textInputAction: TextInputAction.done,
                                textCapitalization: TextCapitalization.words,
                                maxLength: 24,
                                style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                                onSubmitted: (_) => _controller.nextPage(
                                    duration: const Duration(milliseconds: 260), curve: Curves.easeOut),
                                decoration: InputDecoration(
                                  labelText: ds.nameLabel,
                                  hintText: ds.nameHint,
                                  counterText: '',
                                  prefixIcon: const Icon(LucideIcons.user, color: Tk.mint),
                                  filled: true,
                                  fillColor: Tk.mint.withValues(alpha: 0.07),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(color: Tk.mint.withValues(alpha: 0.35)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(color: Tk.mint.withValues(alpha: 0.35)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: const BorderSide(color: Tk.mint, width: 1.8),
                                  ),
                                ),
                              ),
                              Text(ds.nameSkipNote, style: context.tt.labelMedium?.copyWith(color: context.sem.mutedText)),
                            ],
                          ],
                        ),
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
                    width: _page == i ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == i ? Tk.mint : context.sem.softBorder,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [if (_page == i) BoxShadow(color: Tk.mint.withValues(alpha: 0.6), blurRadius: 8)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Tk.s24),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Tk.mint,
                      foregroundColor: const Color(0xFF03211A),
                      minimumSize: const Size(64, 58),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    ),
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
      ),
    );
  }
}
