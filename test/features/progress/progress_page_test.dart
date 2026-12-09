import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/progress/progress_models.dart';
import 'package:xiaozhu_fitness/features/progress/weight_trend_chart.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';
import 'package:xiaozhu_fitness/shared/widgets/muscle_map/muscle_map.dart';

void main() {
  test('computeMuscleHeatState separates recovering (yesterday/today) from hot (earlier week)', () {
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: MemoryKeyValueStorage(),
      usePersistedState: false,
    );

    final MuscleHeatState heat = computeMuscleHeatState(controller);
    // Day 0 (Monday) had upper-back/chest/deltoids -> hot; Day 1 (Tuesday) had abs/gluteal -> recover
    expect(heat.recoverParts, isNotEmpty);
    expect(heat.hotParts, isNotEmpty);
    expect(heat.hotParts.intersection(heat.recoverParts), isEmpty);

    controller.dispose();
  });

  test('addWeightEntry persists weight history across ShellController reloads and unlocks badge', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    expect(controller.weightLogged, isFalse);
    expect(controller.addWeightEntry(54.0), isTrue);
    expect(controller.profile.weightKg, 54.0);
    expect(controller.weightHistory.last.weightKg, 54.0);
    expect(controller.weightLogged, isTrue);

    final ShellController reloaded = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );
    expect(reloaded.profile.weightKg, 54.0);
    expect(reloaded.weightHistory.last.weightKg, 54.0);
    expect(reloaded.weightLogged, isTrue);

    final List<MilestoneBadge> badges = computeMilestoneBadges(reloaded);
    final MilestoneBadge weightBadge = badges.firstWhere(
      (MilestoneBadge b) => b.id == 'weight-log',
    );
    expect(weightBadge.unlocked, isTrue);

    controller.dispose();
    reloaded.dispose();
  });

  testWidgets(
    'ProgressPage renders front/back MuscleMap, badge wall, history, and adds weight entry',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        XiaozhuFitnessApp(
          storage: MemoryKeyValueStorage(),
          fixtureId: 'fitness-starter@1',
          usePersistedState: true,
        ),
      );

      // Navigate to 蜕变 tab
      await tester.tap(find.text('蜕变'));
      await tester.pumpAndSettle();

      expect(find.byType(MuscleMap), findsNWidgets(2));
      expect(find.byType(WeightTrendChart), findsOneWidget);
      expect(find.text('正面'), findsOneWidget);
      expect(find.text('背面'), findsOneWidget);
      expect(find.text('里程碑徽章'), findsOneWidget);
      expect(find.text('初次开练'), findsOneWidget);
      expect(find.text('最近训练记录'), findsOneWidget);

      // Open weight log sheet and save 54.0 kg
      await tester.ensureVisible(find.text('记录今天的体重'));
      await tester.tap(find.text('记录今天的体重'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '54.0');
      await tester.tap(find.text('保存记录'));
      await tester.pumpAndSettle();

      expect(find.textContaining('当前 54.0 kg'), findsOneWidget);
    },
  );
}
