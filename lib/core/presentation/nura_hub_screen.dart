import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/home/presentation/widgets/log_water_dialog.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Calm Apple-Health "Profil & Mehr" hub reached via the top-right avatar
/// button. Keeps Profile, Trends, Recipes, Fasting, Weight History and
/// Settings neatly tucked in the background while keeping daily navigation
/// down to two tabs.
class NuraHubScreen extends StatelessWidget {
  const NuraHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final accent = Theme.of(context).colorScheme.primary;
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.youLabel),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Dimens.spacing16,
          Dimens.spacing8,
          Dimens.spacing16,
          Dimens.spacing32,
        ),
        children: [
          AppCard(
            padding: const EdgeInsets.all(Dimens.spacing16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(s.profileLabel)),
                  body: const ProfilePage(),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.person_rounded, color: accent, size: 26),
                ),
                const SizedBox(width: Dimens.spacing16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.profileLabel,
                        style: textTheme.titleMedium?.copyWith(
                          color: palette.textStrong,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.goalLabel} · BMI · ${s.weightLabel}',
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: palette.textMuted),
              ],
            ),
          ),
          const SizedBox(height: Dimens.spacing20),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: Dimens.spacing4),
            child: Column(
              children: [
                _HubRow(
                  icon: Icons.insights_rounded,
                  iconColor: palette.proteinColor,
                  title: s.trendsLabel,
                  palette: palette,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: Text(s.trendsLabel)),
                        body: const TrendsPage(),
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, indent: 60, color: palette.border),
                _HubRow(
                  icon: Icons.timer_outlined,
                  iconColor: accent,
                  title: s.fastingTitle,
                  palette: palette,
                  onTap: () => Navigator.of(context)
                      .pushNamed(NavigationOptions.fastingRoute),
                ),
                Divider(height: 1, indent: 60, color: palette.border),
                _HubRow(
                  icon: Icons.menu_book_rounded,
                  iconColor: palette.carbsColor,
                  title: s.recipesLabel,
                  palette: palette,
                  onTap: () => Navigator.of(context)
                      .pushNamed(NavigationOptions.recipesRoute),
                ),
                Divider(height: 1, indent: 60, color: palette.border),
                _HubRow(
                  icon: Icons.water_drop_rounded,
                  iconColor: palette.proteinColor,
                  title: s.logWaterDialogTitle,
                  palette: palette,
                  onTap: () => _openWaterDialog(context),
                ),
                Divider(height: 1, indent: 60, color: palette.border),
                _HubRow(
                  icon: Icons.monitor_weight_outlined,
                  iconColor: palette.fatColor,
                  title: s.weightHistoryWeightLabel,
                  palette: palette,
                  onTap: () => Navigator.of(context)
                      .pushNamed(NavigationOptions.weightHistoryRoute),
                ),
              ],
            ),
          ),
          const SizedBox(height: Dimens.spacing16),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: Dimens.spacing4),
            child: _HubRow(
              icon: Icons.tune_rounded,
              iconColor: palette.textMuted,
              title: s.settingsLabel,
              palette: palette,
              onTap: () => Navigator.of(context)
                  .pushNamed(NavigationOptions.settingsRoute),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openWaterDialog(BuildContext context) async {
    var usesImperial = false;
    if (locator.isRegistered<GetConfigUsecase>()) {
      final config = await locator<GetConfigUsecase>().getConfig();
      usesImperial = config.usesImperialFoodUnits;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => LogWaterDialog(usesImperialUnits: usesImperial),
    );
  }
}

class _HubRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final AppPalette palette;
  final VoidCallback onTap;

  const _HubRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimens.spacing16,
          vertical: 14,
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: Dimens.spacing12),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: palette.textStrong,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: palette.textMuted, size: 22),
          ],
        ),
      ),
    );
  }
}

/// Subtle top-right circular avatar button opening [NuraHubScreen].
class NuraProfileButton extends StatelessWidget {
  const NuraProfileButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    return Padding(
      padding: const EdgeInsets.only(right: Dimens.spacing16),
      child: Semantics(
        identifier: 'nav-you',
        button: true,
        label: S.of(context).youLabel,
        child: Material(
          color: palette.surface,
          shape: CircleBorder(
            side: BorderSide(color: palette.border, width: Dimens.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const NuraHubScreen()),
            ),
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(
                Icons.person_outline_rounded,
                size: 21,
                color: palette.textStrong,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
