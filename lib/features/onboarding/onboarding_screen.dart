import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/delete_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/presentation/widgets/nura_logo.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/core/utils/url_const.dart';
import 'package:opennutritracker/features/onboarding/domain/entity/user_activity_selection_entity.dart';
import 'package:opennutritracker/features/onboarding/domain/entity/user_gender_selection_entity.dart';
import 'package:opennutritracker/features/onboarding/domain/entity/user_goal_selection_entity.dart';
import 'package:opennutritracker/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_switch_coordinator.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:url_launcher/url_launcher.dart';

/// Streamlined 3-step Apple-Health onboarding:
/// 1. Goal  ->  2. Core stats (auto region units)  ->  3. Personalized daily plan.
/// Preserves existing / locale-seeded unit preferences and provides a live
/// privacy policy link for App Store / Google Play compliance.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late OnboardingBloc _onboardingBloc;
  final _pageController = PageController();
  int _step = 0;
  bool _saving = false;
  bool _seededControllers = false;

  UserGoalSelectionEntity _goal = UserGoalSelectionEntity.maintainWeight;
  UserGenderSelectionEntity _gender = UserGenderSelectionEntity.genderFemale;
  UserActivitySelectionEntity _activity =
      UserActivitySelectionEntity.lowActive;

  final _ageCtrl = TextEditingController(text: '28');
  final _heightCtrl = TextEditingController(text: '172');
  final _weightCtrl = TextEditingController(text: '70');

  bool get _usesImperialHeight =>
      _onboardingBloc.userSelection.heightUsesImperial;
  BodyWeightUnit get _bodyWeightUnit =>
      _onboardingBloc.userSelection.bodyWeightUnit;
  bool get _usesImperialFood => _onboardingBloc.userSelection.foodUsesImperial;

  @override
  void initState() {
    super.initState();
    _onboardingBloc = locator<OnboardingBloc>();
    _onboardingBloc.resetSelection();
    _onboardingBloc.add(LoadOnboardingEvent());
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _seedDefaultInputsOnce() {
    if (_seededControllers) return;
    _seededControllers = true;
    if (_usesImperialHeight) {
      _heightCtrl.text = '68'; // ~173 cm in inches
    }
    if (_bodyWeightUnit == BodyWeightUnit.lb ||
        _bodyWeightUnit == BodyWeightUnit.st) {
      _weightCtrl.text = '154'; // ~70 kg in lbs
    }
  }

  double? _parseHeightCm() {
    final raw =
        double.tryParse(_heightCtrl.text.trim().replaceAll(',', '.'));
    if (raw == null) return null;
    return _usesImperialHeight ? UnitCalc.inchesToCm(raw) : raw;
  }

  double? _parseWeightKg() {
    final raw =
        double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));
    if (raw == null) return null;
    if (_bodyWeightUnit == BodyWeightUnit.lb ||
        _bodyWeightUnit == BodyWeightUnit.st) {
      return UnitCalc.lbsToKg(raw);
    }
    return raw;
  }

  void _syncSelectionToBloc() {
    final age = int.tryParse(_ageCtrl.text.trim())?.clamp(13, 105) ?? 28;
    final heightCm = (_parseHeightCm() ?? 172.0).clamp(100.0, 240.0);
    final weightKg = (_parseWeightKg() ?? 70.0).clamp(30.0, 280.0);
    final now = DateTime.now();

    final sel = _onboardingBloc.userSelection;
    sel.goal = _goal;
    sel.gender = _gender;
    sel.birthday = DateTime(now.year - age, now.month, now.day);
    sel.height = heightCm;
    sel.weight = weightKg;
    sel.activity = _activity;
    sel.acceptDataCollection = false;
    sel.appTheme = AppThemeEntity.system;
    sel.useMaterialYou = false;
    sel.accentColor = null;
    sel.dailyReminderEnabled = false;
  }

  bool _validateStep2() {
    final age = int.tryParse(_ageCtrl.text.trim());
    final heightCm = _parseHeightCm();
    final weightKg = _parseWeightKg();
    return age != null &&
        age >= 13 &&
        age <= 105 &&
        heightCm != null &&
        heightCm >= 100 &&
        heightCm <= 240 &&
        weightKg != null &&
        weightKg >= 30 &&
        weightKg <= 280;
  }

  void _goToStep(int target) {
    FocusScope.of(context).unfocus();
    if (target == 2) {
      if (!_validateStep2()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.of(context).onboardingBlockedBodySnack)),
        );
        return;
      }
      _syncSelectionToBloc();
    }
    HapticFeedback.selectionClick();
    setState(() => _step = target);
    _pageController.animateToPage(
      target,
      duration: AppMotion.durationMedium,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finishOnboarding() async {
    if (_saving) return;
    _syncSelectionToBloc();
    final userEntity = _onboardingBloc.userSelection.toUserEntity();
    if (userEntity == null) return;

    setState(() => _saving = true);
    HapticFeedback.mediumImpact();
    try {
      await _onboardingBloc.saveOnboardingData(
        userEntity,
        false,
        _usesImperialHeight,
        _bodyWeightUnit,
        _usesImperialFood,
        appTheme: AppThemeEntity.system,
        foodSourceToggles: _onboardingBloc.userSelection.foodSourceToggles,
        dailyReminderEnabled: false,
        reminderLocale: Localizations.localeOf(context),
        useMaterialYou: false,
        accentColor: null,
      );
      if (!mounted) return;
      ProfileSwitchCoordinator.reloadTabBlocs();
      Navigator.pushReplacementNamed(context, NavigationOptions.mainRoute);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openPrivacyPolicy() async {
    final lang = Localizations.localeOf(context).languageCode;
    final uri = Uri.parse(URLConst.privacyPolicyFor(lang));
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _onCancelAddProfile(String cancelToProfileId) async {
    final getProfiles = locator<GetProfilesUsecase>();
    final draft = getProfiles.getActiveProfile();
    ProfileEntity? cancelTo;
    for (final profile in getProfiles.getProfiles()) {
      if (profile.id == cancelToProfileId) {
        cancelTo = profile;
        break;
      }
    }
    if (draft != null && draft.id != cancelToProfileId) {
      await locator<DeleteProfileUsecase>().deleteProfile(draft);
    }
    if (!mounted) return;
    if (cancelTo != null) {
      await locator<ProfileSwitchCoordinator>().switchTo(context, cancelTo);
    } else {
      ProfileSwitchCoordinator.reloadTabBlocs();
      Navigator.pushReplacementNamed(context, NavigationOptions.mainRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cancelToProfileId =
        ModalRoute.of(context)?.settings.arguments as String?;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final accent = Theme.of(context).colorScheme.primary;

    final scaffold = Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: BlocBuilder<OnboardingBloc, OnboardingState>(
          bloc: _onboardingBloc,
          builder: (context, state) {
            if (state is! OnboardingLoadedState) {
              return const Center(child: CircularProgressIndicator());
            }
            _seedDefaultInputsOnce();
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 20, 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: _step > 0
                            ? IconButton(
                                icon: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 20,
                                  color: palette.textStrong,
                                ),
                                onPressed: () => _goToStep(_step - 1),
                              )
                            : null,
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: (_step + 1) / 3),
                            duration: AppMotion.durationMedium,
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 5,
                              backgroundColor: palette.surfaceMuted,
                              valueColor: AlwaysStoppedAnimation(accent),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${_step + 1}/3',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: palette.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildStep1Goal(context, palette, accent),
                      _buildStep2Stats(context, palette, accent),
                      _buildStep3Plan(context, palette, accent),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    if (cancelToProfileId == null) return scaffold;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onCancelAddProfile(cancelToProfileId);
      },
      child: scaffold,
    );
  }

  Widget _buildStep1Goal(
    BuildContext context,
    AppPalette palette,
    Color accent,
  ) {
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: NuraLogo(size: 52),
                ),
                const SizedBox(height: 18),
                Text(
                  s.onboardingWelcomeLabel,
                  style: textTheme.bodyLarge?.copyWith(color: palette.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  s.onboardingGoalQuestionSubtitle,
                  style: textTheme.headlineMedium?.copyWith(
                    color: palette.textStrong,
                  ),
                ),
                const SizedBox(height: 20),
                _GoalOptionCard(
                  icon: Icons.trending_down_rounded,
                  title: s.goalLoseWeight,
                  subtitle: '-500 ${s.onboardingKcalPerDayLabel}',
                  selected: _goal == UserGoalSelectionEntity.loseWeight,
                  accent: accent,
                  palette: palette,
                  onTap: () =>
                      setState(() => _goal = UserGoalSelectionEntity.loseWeight),
                ),
                const SizedBox(height: 12),
                _GoalOptionCard(
                  icon: Icons.balance_rounded,
                  title: s.goalMaintainWeight,
                  subtitle: '±0 ${s.onboardingKcalPerDayLabel}',
                  selected: _goal == UserGoalSelectionEntity.maintainWeight,
                  accent: accent,
                  palette: palette,
                  onTap: () => setState(
                    () => _goal = UserGoalSelectionEntity.maintainWeight,
                  ),
                ),
                const SizedBox(height: 12),
                _GoalOptionCard(
                  icon: Icons.trending_up_rounded,
                  title: s.goalGainWeight,
                  subtitle: '+500 ${s.onboardingKcalPerDayLabel}',
                  selected: _goal == UserGoalSelectionEntity.gainWeigh,
                  accent: accent,
                  palette: palette,
                  onTap: () =>
                      setState(() => _goal = UserGoalSelectionEntity.gainWeigh),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _goToStep(1),
            child: Text(s.buttonNextLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Stats(
    BuildContext context,
    AppPalette palette,
    Color accent,
  ) {
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;
    final heightUnit = _usesImperialHeight ? 'in' : s.cmLabel;
    final weightUnit = (_bodyWeightUnit == BodyWeightUnit.lb ||
            _bodyWeightUnit == BodyWeightUnit.st)
        ? s.lbsLabel
        : s.kgLabel;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                Text(
                  s.onboardingYourGoalLabel,
                  style: textTheme.headlineMedium?.copyWith(
                    color: palette.textStrong,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.onboardingIntroDescription,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      textTheme.bodyMedium?.copyWith(color: palette.textMuted),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _SelectPill(
                      label: s.genderFemaleLabel,
                      selected:
                          _gender == UserGenderSelectionEntity.genderFemale,
                      accent: accent,
                      palette: palette,
                      onTap: () => setState(
                        () => _gender = UserGenderSelectionEntity.genderFemale,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SelectPill(
                      label: s.genderMaleLabel,
                      selected: _gender == UserGenderSelectionEntity.genderMale,
                      accent: accent,
                      palette: palette,
                      onTap: () => setState(
                        () => _gender = UserGenderSelectionEntity.genderMale,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SelectPill(
                      label: s.genderNonBinaryLabel,
                      selected:
                          _gender == UserGenderSelectionEntity.genderNonBinary,
                      accent: accent,
                      palette: palette,
                      onTap: () => setState(
                        () =>
                            _gender = UserGenderSelectionEntity.genderNonBinary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MetricField(
                          controller: _ageCtrl,
                          label: s.ageLabel,
                          suffix: '',
                          palette: palette,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricField(
                          controller: _heightCtrl,
                          label: s.heightLabel,
                          suffix: heightUnit,
                          palette: palette,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricField(
                          controller: _weightCtrl,
                          label: s.weightLabel,
                          suffix: weightUnit,
                          palette: palette,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  s.activityLabel,
                  style: textTheme.titleSmall?.copyWith(
                    color: palette.textStrong,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ActivityChip(
                      label: s.palSedentaryLabel,
                      selected:
                          _activity == UserActivitySelectionEntity.sedentary,
                      accent: accent,
                      palette: palette,
                      onTap: () => setState(
                        () => _activity = UserActivitySelectionEntity.sedentary,
                      ),
                    ),
                    _ActivityChip(
                      label: s.palLowLActiveLabel,
                      selected:
                          _activity == UserActivitySelectionEntity.lowActive,
                      accent: accent,
                      palette: palette,
                      onTap: () => setState(
                        () => _activity = UserActivitySelectionEntity.lowActive,
                      ),
                    ),
                    _ActivityChip(
                      label: s.palActiveLabel,
                      selected: _activity == UserActivitySelectionEntity.active,
                      accent: accent,
                      palette: palette,
                      onTap: () => setState(
                        () => _activity = UserActivitySelectionEntity.active,
                      ),
                    ),
                    _ActivityChip(
                      label: s.palVeryActiveLabel,
                      selected:
                          _activity == UserActivitySelectionEntity.veryActive,
                      accent: accent,
                      palette: palette,
                      onTap: () => setState(
                        () =>
                            _activity = UserActivitySelectionEntity.veryActive,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _goToStep(2),
            child: Text(s.buttonNextLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Plan(
    BuildContext context,
    AppPalette palette,
    Color accent,
  ) {
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;
    final kcal = _onboardingBloc.getOverviewCalorieGoal()?.round() ?? 2000;
    final protein = _onboardingBloc.getOverviewProteinGoal()?.round() ?? 120;
    final carbs = _onboardingBloc.getOverviewCarbsGoal()?.round() ?? 220;
    final fat = _onboardingBloc.getOverviewFatGoal()?.round() ?? 65;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                Text(
                  s.onboardingOverviewLabel,
                  style: textTheme.headlineMedium?.copyWith(
                    color: palette.textStrong,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.onboardingYourGoalLabel,
                  style:
                      textTheme.bodyMedium?.copyWith(color: palette.textMuted),
                ),
                const SizedBox(height: 20),
                AppCard(
                  borderRadius: Dimens.radiusXL,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    children: [
                      CircularPercentIndicator(
                        radius: 82,
                        lineWidth: 12,
                        percent: 0.78,
                        animation: true,
                        animationDuration: 650,
                        curve: Curves.easeOutCubic,
                        circularStrokeCap: CircularStrokeCap.round,
                        backgroundColor: palette.surfaceMuted,
                        progressColor: accent,
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$kcal',
                              style: textTheme.displaySmall?.copyWith(
                                color: palette.textStrong,
                              ),
                            ),
                            Text(
                              s.onboardingKcalPerDayLabel,
                              style: textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Divider(height: 1, color: palette.border),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _PlanMacro(
                            label: s.proteinLabel,
                            grams: protein,
                            color: palette.protein,
                            palette: palette,
                          ),
                          _PlanMacro(
                            label: s.carbsLabel,
                            grams: carbs,
                            color: palette.carbs,
                            palette: palette,
                          ),
                          _PlanMacro(
                            label: s.fatLabel,
                            grams: fat,
                            color: palette.fat,
                            palette: palette,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _openPrivacyPolicy,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s.privacyPolicyLabel,
                            style: textTheme.bodySmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _finishOnboarding,
            child: _saving
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  )
                : Text(s.buttonStartLabel),
          ),
        ],
      ),
    );
  }
}

class _GoalOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final AppPalette palette;
  final VoidCallback onTap;

  const _GoalOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: selected ? accent.withValues(alpha: 0.10) : palette.surface,
      borderRadius: Dimens.borderRadiusL,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: AppMotion.durationShort,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: Dimens.borderRadiusL,
            border: Border.all(
              color: selected ? accent : palette.border,
              width: selected ? 1.8 : Dimens.hairline,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.16)
                      : palette.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: selected ? accent : palette.textMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.textStrong,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: accent, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final AppPalette palette;
  final VoidCallback onTap;

  const _SelectPill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: AppMotion.durationShort,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.12) : palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : palette.border,
              width: selected ? 1.5 : Dimens.hairline,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? accent : palette.textStrong,
                ),
          ),
        ),
      ),
    );
  }
}

class _MetricField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String suffix;
  final AppPalette palette;

  const _MetricField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
          decoration: InputDecoration(
            suffixText: suffix.isEmpty ? null : suffix,
            suffixStyle: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: palette.textMuted),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          ),
        ),
      ],
    );
  }
}

class _ActivityChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final AppPalette palette;
  final VoidCallback onTap;

  const _ActivityChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: accent.withValues(alpha: 0.16),
      backgroundColor: palette.surface,
      side: BorderSide(
        color: selected ? accent : palette.border,
        width: selected ? 1.4 : Dimens.hairline,
      ),
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: selected ? accent : palette.textStrong,
          ),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}

class _PlanMacro extends StatelessWidget {
  final String label;
  final int grams;
  final Color color;
  final AppPalette palette;

  const _PlanMacro({
    required this.label,
    required this.grams,
    required this.color,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: palette.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '$grams g',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: palette.textStrong),
        ),
      ],
    );
  }
}
