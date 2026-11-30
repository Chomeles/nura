import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:opennutritracker/core/presentation/widgets/nura_logo.dart';
import 'package:opennutritracker/features/onboarding/onboarding_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'fresh install boots cleanly into the Nura 3-step onboarding',
    (WidgetTester tester) async {
      final caught = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        caught.add(details);
        original?.call(details);
      };
      addTearDown(() => FlutterError.onError = original);

      await app.main();
      await tester.pumpAndSettle(const Duration(seconds: 30));

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(caught, isEmpty);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(NuraLogo), findsOneWidget);

      final ctx = tester.element(find.byType(OnboardingScreen));
      expect(find.text(S.of(ctx).onboardingWelcomeLabel), findsOneWidget);
    },
  );
}
