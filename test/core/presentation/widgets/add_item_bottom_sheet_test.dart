import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/add_item_bottom_sheet.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

class _FakeGetIntakeUsecase extends Fake implements GetIntakeUsecase {
  final List<IntakeEntity> recent;
  _FakeGetIntakeUsecase(this.recent);

  @override
  Future<List<IntakeEntity>> getRecentIntake() async => recent;
}

class _RecordingMealDetailBloc extends Fake implements MealDetailBloc {
  final List<(MealEntity, IntakeTypeEntity, String, DateTime)> logged = [];

  @override
  Future<void> addIntake(
    BuildContext context,
    String unit,
    String amountText,
    IntakeTypeEntity type,
    MealEntity meal,
    DateTime day,
  ) async {
    logged.add((meal, type, amountText, day));
  }
}

IntakeEntity _recentIntake(String id, String name) => IntakeEntity(
      id: id,
      unit: 'g',
      amount: 100,
      type: IntakeTypeEntity.breakfast,
      meal: MealEntity(
        code: id,
        name: name,
        url: null,
        mealQuantity: '100',
        mealUnit: 'g',
        servingQuantity: null,
        servingUnit: null,
        servingSize: null,
        nutriments: MealNutrimentsEntity(
          energyKcal100: 150,
          carbohydrates100: 20,
          fat100: 5,
          proteins100: 8,
          sugars100: null,
          saturatedFat100: null,
          fiber100: null,
        ),
        source: MealSourceEntity.custom,
      ),
      dateTime: DateTime(2026, 11, 30, 8),
    );

Widget _wrap(Widget child) => ChangeNotifierProvider(
      create: (_) => EnergyUnitProvider(usesKilojoules: false),
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.supportedLocales,
        home: Scaffold(body: child),
      ),
    );

void main() {
  tearDown(() async => locator.reset());

  testWidgets('hides Activity chip when showActivityTracking is false',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        AddItemBottomSheet(
          day: DateTime(2026, 11, 30),
          showActivityTracking: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.local_fire_department_rounded), findsNothing);
    expect(find.byIcon(Icons.water_drop_rounded), findsOneWidget);
  });

  testWidgets('1-tap "+" logs a recent food under the selected meal type',
      (tester) async {
    final day = DateTime(2026, 11, 30);
    final mealBloc = _RecordingMealDetailBloc();
    locator.registerSingleton<GetIntakeUsecase>(
      _FakeGetIntakeUsecase([_recentIntake('m1', 'Haferflocken')]),
    );
    locator.registerSingleton<MealDetailBloc>(mealBloc);

    await tester.pumpWidget(
      _wrap(
        AddItemBottomSheet(
          day: day,
          suggestedType: IntakeTypeEntity.lunch,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Haferflocken'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(mealBloc.logged.length, 1);
    expect(mealBloc.logged.first.$1.name, 'Haferflocken');
    expect(mealBloc.logged.first.$2, IntakeTypeEntity.lunch);
    expect(mealBloc.logged.first.$3, '100.0');
    expect(mealBloc.logged.first.$4, day);
  });
}
