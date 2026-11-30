import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/custom_icons.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/add_activity/presentation/add_activity_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/widgets/log_water_dialog.dart';
import 'package:opennutritracker/features/meal_detail/meal_detail_screen.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/scanner/scanner_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Smart quick-log bottom sheet opened from the central "+" button:
/// instant search bar + 1-tap barcode scanner + meal-type pills +
/// "Recently eaten" with 1-tap logging + quick secondary actions.
class AddItemBottomSheet extends StatefulWidget {
  final DateTime day;
  final bool showActivityTracking;
  final bool usesImperialUnits;
  final IntakeTypeEntity? suggestedType;

  const AddItemBottomSheet({
    super.key,
    required this.day,
    this.showActivityTracking = true,
    this.usesImperialUnits = false,
    this.suggestedType,
  });

  @override
  State<AddItemBottomSheet> createState() => _AddItemBottomSheetState();
}

class _AddItemBottomSheetState extends State<AddItemBottomSheet> {
  final _searchController = TextEditingController();
  late IntakeTypeEntity _selectedType;
  bool _loggingQuickItem = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.suggestedType ?? IntakeTypeEntity.breakfast;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  AddMealType get _selectedAddMealType =>
      AddMealExtension.fromIntakeTypeEntity(_selectedType);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final accent = Theme.of(context).colorScheme.primary;
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Instant Search Bar + 1-Tap Barcode Scanner
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      identifier: 'quick-sheet-search',
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _openSearch,
                        style: textTheme.bodyLarge,
                        decoration: InputDecoration(
                          hintText: s.searchLabel,
                          hintStyle: textTheme.bodyLarge?.copyWith(
                            color: palette.textMuted,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: palette.textMuted,
                            size: 22,
                          ),
                          filled: true,
                          fillColor: palette.surfaceMuted,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: palette.border,
                              width: Dimens.hairline,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: accent, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Semantics(
                    identifier: 'quick-sheet-barcode',
                    button: true,
                    label: s.scanProductLabel,
                    child: Material(
                      color: accent,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _openScanner,
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(
                            CustomIcons.barcode_scan,
                            color: Theme.of(context).colorScheme.onPrimary,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Meal-Type Selector Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _MealPill(
                      id: 'add-item-breakfast',
                      label: s.breakfastLabel,
                      selected: _selectedType == IntakeTypeEntity.breakfast,
                      accent: accent,
                      palette: palette,
                      onTap: () => _selectType(IntakeTypeEntity.breakfast),
                    ),
                    const SizedBox(width: 8),
                    _MealPill(
                      id: 'add-item-lunch',
                      label: s.lunchLabel,
                      selected: _selectedType == IntakeTypeEntity.lunch,
                      accent: accent,
                      palette: palette,
                      onTap: () => _selectType(IntakeTypeEntity.lunch),
                    ),
                    const SizedBox(width: 8),
                    _MealPill(
                      id: 'add-item-dinner',
                      label: s.dinnerLabel,
                      selected: _selectedType == IntakeTypeEntity.dinner,
                      accent: accent,
                      palette: palette,
                      onTap: () => _selectType(IntakeTypeEntity.dinner),
                    ),
                    const SizedBox(width: 8),
                    _MealPill(
                      id: 'add-item-snack',
                      label: s.snackLabel,
                      selected: _selectedType == IntakeTypeEntity.snack,
                      accent: accent,
                      palette: palette,
                      onTap: () => _selectType(IntakeTypeEntity.snack),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // Recently Eaten (1-Tap Logging)
              _buildRecentSection(context, palette, accent),
              // Secondary Quick Actions
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionChip(
                      id: 'add-item-water',
                      icon: Icons.water_drop_rounded,
                      iconColor: palette.proteinColor,
                      label: s.logWaterDialogTitle,
                      palette: palette,
                      onTap: _openWaterDialog,
                    ),
                  ),
                  if (widget.showActivityTracking) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionChip(
                        id: 'add-item-activity',
                        icon: Icons.local_fire_department_rounded,
                        iconColor: palette.carbsColor,
                        label: s.activityLabel,
                        palette: palette,
                        onTap: _openAddActivity,
                      ),
                    ),
                  ],
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionChip(
                      id: 'add-item-recipes',
                      icon: Icons.menu_book_rounded,
                      label: s.recipesLabel,
                      palette: palette,
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushNamed(NavigationOptions.recipesRoute);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectType(IntakeTypeEntity type) {
    HapticFeedback.selectionClick();
    setState(() => _selectedType = type);
  }

  Widget _buildRecentSection(
    BuildContext context,
    AppPalette palette,
    Color accent,
  ) {
    if (!locator.isRegistered<GetIntakeUsecase>()) {
      return const SizedBox.shrink();
    }
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;

    return FutureBuilder<List<IntakeEntity>>(
      future: locator<GetIntakeUsecase>().getRecentIntake(),
      builder: (context, snapshot) {
        final intakes = snapshot.data;
        if (intakes == null || intakes.isEmpty) {
          return const SizedBox.shrink();
        }
        final recent = intakes.take(4).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.recentlyAddedLabel,
              style: textTheme.labelMedium?.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: palette.canvas,
                borderRadius: Dimens.borderRadiusM,
                border: Border.all(
                  color: palette.border,
                  width: Dimens.hairline,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, intake) in recent.indexed) ...[
                    if (i > 0) Divider(height: 1, color: palette.border),
                    InkWell(
                      onTap: () => _openMealDetail(intake),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    intake.meal.name ?? '?',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: palette.textStrong,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${intake.amount.round()} ${intake.unit} · ${EnergyDisplay.formatWithUnit(context, intake.totalKcal)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: palette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Semantics(
                              identifier: 'quick-log-recent-${i + 1}',
                              button: true,
                              label: s.addLabel,
                              child: Material(
                                color: accent.withValues(alpha: 0.14),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _loggingQuickItem
                                      ? null
                                      : () => _quickLogIntake(intake),
                                  child: SizedBox(
                                    width: 34,
                                    height: 34,
                                    child: Icon(
                                      Icons.add_rounded,
                                      size: 20,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        );
      },
    );
  }

  Future<void> _quickLogIntake(IntakeEntity intake) async {
    if (_loggingQuickItem || !locator.isRegistered<MealDetailBloc>()) return;
    setState(() => _loggingQuickItem = true);
    HapticFeedback.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final mealName = intake.meal.name ?? S.of(context).addLabel;

    try {
      await withTrackedDayLockOnProfile(() async {
        await locator<MealDetailBloc>().addIntake(
          context,
          intake.unit,
          intake.amount.toString(),
          _selectedType,
          intake.meal,
          widget.day,
        );
      });
      if (locator.isRegistered<HomeBloc>()) {
        locator<HomeBloc>().add(const LoadItemsEvent());
      }
      if (locator.isRegistered<DiaryBloc>()) {
        locator<DiaryBloc>().add(const LoadDiaryYearEvent());
      }
      if (locator.isRegistered<CalendarDayBloc>()) {
        locator<CalendarDayBloc>().add(RefreshCalendarDayEvent());
      }
      if (mounted) {
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(content: Text('$mealName · ${S.of(context).infoAddedIntakeLabel}')),
        );
      }
    } finally {
      if (mounted) setState(() => _loggingQuickItem = false);
    }
  }

  void _openMealDetail(IntakeEntity intake) {
    Navigator.of(context).pop();
    Navigator.of(context).pushNamed(
      NavigationOptions.mealDetailRoute,
      arguments: MealDetailScreenArguments(
        intake.meal,
        _selectedType,
        widget.day,
        widget.usesImperialUnits,
      ),
    );
  }

  void _openSearch(String query) {
    final trimmed = query.trim();
    Navigator.of(context).pop();
    Navigator.of(context).pushNamed(
      NavigationOptions.addMealRoute,
      arguments: AddMealScreenArguments(
        _selectedAddMealType,
        widget.day,
        initialQuery: trimmed.isEmpty ? null : trimmed,
      ),
    );
  }

  void _openScanner() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
    Navigator.of(context).pushNamed(
      NavigationOptions.scannerRoute,
      arguments: ScannerScreenArguments(widget.day, _selectedType),
    );
  }

  void _openAddActivity() {
    Navigator.of(context).pop();
    Navigator.of(context).pushNamed(
      NavigationOptions.addActivityRoute,
      arguments: AddActivityScreenArguments(day: widget.day),
    );
  }

  void _openWaterDialog() {
    final rootNavigator = Navigator.of(context);
    final imperial = widget.usesImperialUnits;
    rootNavigator.pop();
    showDialog<void>(
      context: rootNavigator.context,
      builder: (_) => LogWaterDialog(usesImperialUnits: imperial),
    );
  }
}

class _MealPill extends StatelessWidget {
  final String id;
  final String label;
  final bool selected;
  final Color accent;
  final AppPalette palette;
  final VoidCallback onTap;

  const _MealPill({
    required this.id,
    required this.label,
    required this.selected,
    required this.accent,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.durationShort,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : palette.surfaceMuted,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected ? accent : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? accent : palette.textStrong,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final String? id;
  final IconData icon;
  final Color? iconColor;
  final String label;
  final AppPalette palette;
  final VoidCallback onTap;

  const _QuickActionChip({
    this.id,
    required this.icon,
    this.iconColor,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: palette.surfaceMuted,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: iconColor ?? palette.textStrong),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: palette.textStrong,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (id == null) return child;
    return Semantics(identifier: id, button: true, child: child);
  }
}
