import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('UserProfile.validateBodyMetrics and ShellController reject NaN and non-finite inputs safely', () async {
    expect(
      UserProfile.validateBodyMetrics(
        heightCm: double.nan,
        weightKg: 54.0,
        age: 28,
      ),
      '身高请填 100–230 cm',
    );
    expect(
      UserProfile.validateBodyMetrics(
        heightCm: double.infinity,
        weightKg: 54.0,
        age: 28,
      ),
      '身高请填 100–230 cm',
    );
    expect(
      UserProfile.validateBodyMetrics(
        heightCm: 165,
        weightKg: double.nan,
        age: 28,
      ),
      '体重请填 30–250 kg',
    );
    expect(
      UserProfile.validateBodyMetrics(
        heightCm: 165,
        weightKg: double.negativeInfinity,
        age: 28,
      ),
      '体重请填 30–250 kg',
    );
    expect(UserProfile.calculateBmi(heightCm: double.nan, weightKg: 54.0), 0);
    expect(
      UserProfile.calculateBmi(heightCm: 165, weightKg: double.infinity),
      0,
    );

    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    final double beforeHeight = controller.profile.heightCm;
    final double beforeWeight = controller.profile.weightKg;

    controller.updateBodyMetrics(
      gender: BodyGender.female,
      heightCm: double.nan,
      weightKg: 54.0,
      age: 28,
    );
    expect(controller.profile.heightCm, beforeHeight);

    expect(
      await controller.saveBodyMetrics(
        gender: BodyGender.female,
        heightCm: 165,
        weightKg: double.nan,
        age: 28,
      ),
      isFalse,
    );
    expect(controller.profile.weightKg, beforeWeight);
    expect(controller.addWeightEntry(double.nan), isFalse);
    expect(await controller.saveWeightEntry(double.infinity), isFalse);

    controller.dispose();
  });

  testWidgets(
    'Body metrics sheet intercepts NaN input with clear validation error and stays open without crashing',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        XiaozhuFitnessApp(
          storage: MemoryKeyValueStorage(),
          fixtureId: 'fitness-starter@1',
          usePersistedState: false,
        ),
      );

      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('身高 cm'));
      await tester.pumpAndSettle();
      expect(find.text('身体参数'), findsOneWidget);

      final Finder fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'NaN');
      await tester.pump();
      await tester.tap(find.text('保存并同步'));
      await tester.pumpAndSettle();

      expect(find.text('身体参数'), findsOneWidget);
      expect(find.text('身高请填 100–230 cm'), findsOneWidget);

      // Restore valid height and enter NaN into weight
      await tester.enterText(fields.at(0), '165');
      await tester.enterText(fields.at(1), 'NaN');
      await tester.pump();
      await tester.tap(find.text('保存并同步'));
      await tester.pumpAndSettle();

      expect(find.text('身体参数'), findsOneWidget);
      expect(find.text('体重请填 30–250 kg'), findsOneWidget);
    },
  );
}
