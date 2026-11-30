import 'dart:async';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/nura_logo.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Calm Apple-Health splash screen: Nura emblem gently fades & scales in with
/// easeOutCubic before handing off to MainScreen or OnboardingScreen.
class SplashScreen extends StatefulWidget {
  final bool userInitialized;

  const SplashScreen({super.key, required this.userInitialized});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.durationLong,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _scale = Tween<double>(begin: 0.90, end: 1.0).animate(curved);

    final reduceMotion = WidgetsBinding.instance.platformDispatcher
        .accessibilityFeatures.disableAnimations;
    if (reduceMotion) {
      _controller.value = 1.0;
      _navTimer = Timer(const Duration(milliseconds: 350), _goNext);
    } else {
      _controller.forward();
      _navTimer = Timer(const Duration(milliseconds: 950), _goNext);
    }
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacementNamed(
      widget.userInitialized
          ? NavigationOptions.mainRoute
          : NavigationOptions.onboardingRoute,
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    return Scaffold(
      backgroundColor: palette.canvas,
      body: Center(
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NuraLogo(size: 88),
                const SizedBox(height: Dimens.spacing20),
                Text(
                  S.of(context).appTitle,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: palette.textStrong,
                        letterSpacing: -0.6,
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
