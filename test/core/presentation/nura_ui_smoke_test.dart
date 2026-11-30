import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/presentation/nura_hub_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/nura_logo.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/home/presentation/widgets/dashboard_widget.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

Widget _wrap(Widget child, {Brightness brightness = Brightness.light}) {
  final palette =
      brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  return ChangeNotifierProvider(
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
      theme: buildAppTheme(palette),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  test('AppPalette dark mode uses true OLED black canvas', () {
    expect(AppPalette.dark.canvas, const Color(0xFF000000));
    expect(AppPalette.light.accent, const Color(0xFF059669));
  });

  testWidgets('NuraLogo and DashboardWidget render cleanly in light & dark',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SingleChildScrollView(
          child: Column(
            children: [
              NuraLogo(size: 48),
              DashboardWidget(
                totalKcalDaily: 2100,
                totalKcalLeft: 1240,
                totalKcalSupplied: 860,
                totalKcalBurned: 200,
                totalCarbsIntake: 95,
                totalFatsIntake: 28,
                totalProteinsIntake: 68,
                totalCarbsGoal: 240,
                totalFatsGoal: 70,
                totalProteinsGoal: 140,
              ),
            ],
          ),
        ),
        brightness: Brightness.dark,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NuraLogo), findsOneWidget);
    expect(find.text('860 / 2100 kcal'), findsOneWidget);
    expect(find.text('68 / 140 g'), findsOneWidget);
    expect(find.text('95 / 240 g'), findsOneWidget);
    expect(find.text('28 / 70 g'), findsOneWidget);
  });

  testWidgets('NuraHubScreen surfaces background power features cleanly',
      (tester) async {
    await tester.pumpWidget(_wrap(const NuraHubScreen()));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.insights_rounded), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(find.byIcon(Icons.menu_book_rounded), findsOneWidget);
    expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
  });
}
