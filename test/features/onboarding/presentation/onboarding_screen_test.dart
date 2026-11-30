import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/onboarding/domain/entity/user_data_mask_entity.dart';
import 'package:opennutritracker/features/onboarding/onboarding_screen.dart';
import 'package:opennutritracker/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

class _StubOnboardingBloc extends Fake implements OnboardingBloc {
  @override
  UserDataMaskEntity userSelection = UserDataMaskEntity();

  final bool seedImperial;
  UserEntity? savedUser;
  bool? savedHeightImperial;
  BodyWeightUnit? savedWeightUnit;
  bool? savedFoodImperial;

  _StubOnboardingBloc({this.seedImperial = false});

  @override
  OnboardingState get state => OnboardingLoadedState();

  @override
  Stream<OnboardingState> get stream => const Stream.empty();

  @override
  void resetSelection() {
    userSelection = UserDataMaskEntity(
      heightUsesImperial: seedImperial,
      bodyWeightUnit: seedImperial ? BodyWeightUnit.lb : BodyWeightUnit.kg,
      foodUsesImperial: seedImperial,
    );
  }

  @override
  void add(OnboardingEvent event) {}

  @override
  double? getOverviewCalorieGoal() => 2050;

  @override
  double? getOverviewProteinGoal() => 130;

  @override
  double? getOverviewCarbsGoal() => 225;

  @override
  double? getOverviewFatGoal() => 68;

  @override
  Future<void> saveOnboardingData(
    UserEntity userEntity,
    bool hasAcceptedDataCollection,
    bool heightImperial,
    BodyWeightUnit bodyWeightUnit,
    bool foodImperial, {
    required AppThemeEntity appTheme,
    required Map<String, bool> foodSourceToggles,
    required bool dailyReminderEnabled,
    required Locale reminderLocale,
    required bool useMaterialYou,
    required int? accentColor,
  }) async {
    savedUser = userEntity;
    savedHeightImperial = heightImperial;
    savedWeightUnit = bodyWeightUnit;
    savedFoodImperial = foodImperial;
  }
}

Widget _app() => MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.supportedLocales,
      routes: {
        NavigationOptions.mainRoute: (_) => const Scaffold(body: Text('MAIN')),
      },
      home: const OnboardingScreen(),
    );

void main() {
  tearDown(() async => locator.reset());

  testWidgets('3-step onboarding completes and preserves imperial region units',
      (tester) async {
    final bloc = _StubOnboardingBloc(seedImperial: true);
    locator.registerSingleton<OnboardingBloc>(bloc);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // Step 1: pick lose weight -> Next
    await tester.tap(find.byIcon(Icons.trending_down_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    // Step 2: imperial units auto-seeded -> Next
    expect(find.text('in'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    // Step 3: plan preview & finish
    expect(find.text('2050'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(bloc.savedUser, isNotNull);
    expect(bloc.savedUser!.goal, UserWeightGoalEntity.loseWeight);
    expect(bloc.savedHeightImperial, isTrue);
    expect(bloc.savedWeightUnit, BodyWeightUnit.lb);
    expect(bloc.savedFoodImperial, isTrue);
    expect(find.text('MAIN'), findsOneWidget);
  });
}
