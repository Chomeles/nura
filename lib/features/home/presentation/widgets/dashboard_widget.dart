import 'package:animated_flip_counter/animated_flip_counter.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/kcal_goal_info_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:provider/provider.dart';

/// Apple-Health hero card: one large remaining-calorie ring with tabular
/// figures, quiet eaten/goal summary, and three slim animated macro bars.
class DashboardWidget extends StatefulWidget {
  final double totalKcalDaily;
  final double totalKcalLeft;
  final double totalKcalSupplied;
  final double totalKcalBurned;
  final double totalCarbsIntake;
  final double totalFatsIntake;
  final double totalProteinsIntake;
  final double totalCarbsGoal;
  final double totalFatsGoal;
  final double totalProteinsGoal;

  const DashboardWidget({
    super.key,
    required this.totalKcalSupplied,
    required this.totalKcalBurned,
    required this.totalKcalDaily,
    required this.totalKcalLeft,
    required this.totalCarbsIntake,
    required this.totalFatsIntake,
    required this.totalProteinsIntake,
    required this.totalCarbsGoal,
    required this.totalFatsGoal,
    required this.totalProteinsGoal,
  });

  @override
  State<DashboardWidget> createState() => _DashboardWidgetState();
}

class _DashboardWidgetState extends State<DashboardWidget> {
  void _openKcalGoalInfoScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const KcalGoalInfoScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usesKilojoules = context.watch<EnergyUnitProvider>().usesKilojoules;
    final s = S.of(context);
    final unit = usesKilojoules ? s.kjLabel : s.kcalLabel;

    double kcalValue = 0;
    double gaugeValue = 0;
    String kcalLabelText = usesKilojoules
        ? '${s.kjLabel} ${s.energyLeftLabel}'
        : s.kcalLeftLabel;

    if (widget.totalKcalDaily <= 0) {
      kcalValue = 0;
      gaugeValue = 0;
    } else if (widget.totalKcalLeft > widget.totalKcalDaily) {
      kcalValue = widget.totalKcalDaily;
      gaugeValue = 0;
    } else if (widget.totalKcalLeft < 0) {
      kcalValue = widget.totalKcalLeft.abs();
      gaugeValue = 1;
      kcalLabelText = usesKilojoules
          ? '${s.kjLabel} ${s.energyTooMuchLabel}'
          : s.kcalTooMuchLabel;
    } else {
      kcalValue = widget.totalKcalLeft;
      gaugeValue =
          (widget.totalKcalDaily - widget.totalKcalLeft) / widget.totalKcalDaily;
    }

    final displayValue =
        usesKilojoules ? UnitCalc.kcalToKj(kcalValue) : kcalValue;
    final displaySupplied = usesKilojoules
        ? UnitCalc.kcalToKj(widget.totalKcalSupplied)
        : widget.totalKcalSupplied;
    final displayDaily = usesKilojoules
        ? UnitCalc.kcalToKj(widget.totalKcalDaily)
        : widget.totalKcalDaily;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    final progressColor = widget.totalKcalLeft < 0
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing8,
        Dimens.spacing16,
        Dimens.spacing12,
      ),
      child: AppCard(
        borderRadius: Dimens.radiusXL,
        padding: const EdgeInsets.fromLTRB(
          Dimens.spacing20,
          Dimens.spacing24,
          Dimens.spacing20,
          Dimens.spacing20,
        ),
        child: Column(
          children: [
            Semantics(
              identifier: 'home-kcal-gauge',
              label: '${displayValue.round()} $kcalLabelText',
              hint: s.settingsKcalGoalInfoLabel,
              button: true,
              excludeSemantics: true,
              onTap: _openKcalGoalInfoScreen,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _openKcalGoalInfoScreen,
                child: CircularPercentIndicator(
                  radius: 96,
                  lineWidth: 14,
                  percent: gaugeValue.clamp(0.0, 1.0),
                  animation: true,
                  animateToInitialPercent: false,
                  animationDuration: 650,
                  curve: Curves.easeOutCubic,
                  circularStrokeCap: CircularStrokeCap.round,
                  backgroundColor: palette.surfaceMuted,
                  progressColor: progressColor,
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedFlipCounter(
                        duration: AppMotion.durationLong,
                        curve: Curves.easeOutCubic,
                        value: displayValue.round(),
                        textStyle: textTheme.displayMedium?.copyWith(
                          color: palette.textStrong,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        kcalLabelText,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${displaySupplied.round()} / ${displayDaily.round()} $unit',
                          style: textTheme.labelSmall?.copyWith(
                            color: palette.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: Dimens.spacing24),
            Divider(height: 1, color: palette.border),
            const SizedBox(height: Dimens.spacing16),
            Row(
              children: [
                Expanded(
                  child: _SlimMacroBar(
                    label: s.proteinLabel,
                    intake: widget.totalProteinsIntake,
                    goal: widget.totalProteinsGoal,
                    color: palette.protein,
                    palette: palette,
                  ),
                ),
                const SizedBox(width: Dimens.spacing16),
                Expanded(
                  child: _SlimMacroBar(
                    label: s.carbsLabel,
                    intake: widget.totalCarbsIntake,
                    goal: widget.totalCarbsGoal,
                    color: palette.carbs,
                    palette: palette,
                  ),
                ),
                const SizedBox(width: Dimens.spacing16),
                Expanded(
                  child: _SlimMacroBar(
                    label: s.fatLabel,
                    intake: widget.totalFatsIntake,
                    goal: widget.totalFatsGoal,
                    color: palette.fat,
                    palette: palette,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SlimMacroBar extends StatelessWidget {
  final String label;
  final double intake;
  final double goal;
  final Color color;
  final AppPalette palette;

  const _SlimMacroBar({
    required this.label,
    required this.intake,
    required this.goal,
    required this.color,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pct = (goal <= 0) ? 0.0 : (intake / goal).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: palette.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: pct),
            duration: AppMotion.durationMedium,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: palette.surfaceMuted,
                valueColor: AlwaysStoppedAnimation(color),
              );
            },
          ),
        ),
        const SizedBox(height: 7),
        Text(
          '${intake.round()} / ${goal.round()} g',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelMedium?.copyWith(
            color: palette.textStrong,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}
