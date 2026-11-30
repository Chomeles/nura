import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/add_item_bottom_sheet.dart';
import 'package:opennutritracker/core/presentation/widgets/demo_mode_banner.dart';
import 'package:opennutritracker/core/presentation/widgets/home_appbar.dart';
import 'package:opennutritracker/core/presentation/widgets/main_appbar.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/health_rationale_service.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/meal_type_suggester.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/diary/diary_page.dart';
import 'package:opennutritracker/features/home/home_page.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Ultra-clean 2-tab shell (Heute | Tagebuch) with a central floating "+"
/// quick-log button. Profile, Trends, Recipes, Weight & Settings live cleanly
/// behind the top-right avatar button in [NuraHubScreen].
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _selectedPageIndex = 0;
  bool _isDemoData = false;
  bool _checkingHealthRationale = false;

  late List<Widget> _bodyPages;
  late List<PreferredSizeWidget> _appbarPages;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadConfigDrivenUi();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _maybeOpenHealthRationale();
    }
  }

  Future<void> _loadConfigDrivenUi() async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!mounted) return;
    setState(() => _isDemoData = config.isDemoData);
    await _maybeOpenHealthRationale();
  }

  Future<void> _maybeOpenHealthRationale() async {
    if (_checkingHealthRationale) return;
    _checkingHealthRationale = true;
    final bool requested;
    try {
      requested = await HealthRationaleService.consumePendingRequest();
    } finally {
      _checkingHealthRationale = false;
    }
    if (!requested || !mounted) return;
    await Navigator.of(context).pushNamed(NavigationOptions.healthSyncRoute);
  }

  @override
  void didChangeDependencies() {
    _bodyPages = const [
      HomePage(),
      DiaryPage(),
    ];
    _appbarPages = [
      const HomeAppbar(),
      MainAppbar(
        title: S.of(context).diaryLabel,
        iconData: Icons.calendar_today_rounded,
      ),
    ];
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final accent = Theme.of(context).colorScheme.primary;
    final onAccent = Theme.of(context).colorScheme.onPrimary;

    return Scaffold(
      appBar: _appbarPages[_selectedPageIndex],
      body: Column(
        children: [
          if (_isDemoData) const DemoModeBanner(),
          Expanded(
            child: IndexedStack(
              index: _selectedPageIndex,
              children: _bodyPages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(
              top: BorderSide(color: palette.border, width: Dimens.hairline),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: Dimens.spacing20,
            vertical: 10,
          ),
          child: Row(
            children: [
              Expanded(
                child: _NavTabButton(
                  id: 'nav-home',
                  icon: Icons.wb_sunny_outlined,
                  selectedIcon: Icons.wb_sunny_rounded,
                  label: S.of(context).homeLabel,
                  selected: _selectedPageIndex == 0,
                  palette: palette,
                  accent: accent,
                  onTap: () => _setPage(0),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
                child: Semantics(
                  identifier: 'fab-add-item',
                  button: true,
                  label: S.of(context).addLabel,
                  child: Material(
                    color: accent,
                    shape: const CircleBorder(),
                    elevation: isDark ? 0 : 4,
                    shadowColor: accent.withValues(alpha: 0.35),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _onFabPressed(context);
                      },
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: Icon(
                          Icons.add_rounded,
                          size: 30,
                          color: onAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _NavTabButton(
                  id: 'nav-diary',
                  icon: Icons.calendar_month_outlined,
                  selectedIcon: Icons.calendar_month_rounded,
                  label: S.of(context).diaryLabel,
                  selected: _selectedPageIndex == 1,
                  palette: palette,
                  accent: accent,
                  onTap: () => _setPage(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _setPage(int selectedIndex) {
    if (_selectedPageIndex == selectedIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPageIndex = selectedIndex;
    });
  }

  Future<void> _onFabPressed(BuildContext context) async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!context.mounted) return;
    final logicalDay = locator.isRegistered<HomeBloc>()
        ? locator<HomeBloc>().currentDay
        : DateTime.now();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) {
        return AddItemBottomSheet(
          day: logicalDay,
          showActivityTracking: config.showActivityTracking,
          usesImperialUnits: config.usesImperialFoodUnits,
          suggestedType: MealTypeSuggester.suggestFromTime(
            DateTime.now(),
            mealSharesPct: config.mealKcalSharesPct,
          ),
        );
      },
    );
  }
}

class _NavTabButton extends StatelessWidget {
  final String id;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final AppPalette palette;
  final Color accent;
  final VoidCallback onTap;

  const _NavTabButton({
    required this.id,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.palette,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? accent : palette.textMuted;
    return Semantics(
      identifier: id,
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: Dimens.borderRadiusM,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.durationShort,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.11)
                : Colors.transparent,
            borderRadius: Dimens.borderRadiusM,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? selectedIcon : icon, color: color, size: 24),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
