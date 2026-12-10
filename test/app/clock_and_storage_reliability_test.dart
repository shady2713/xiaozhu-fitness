import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/profile/profile_sheets.dart';
import 'package:xiaozhu_fitness/features/progress/weight_trend_chart.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('ShellController uses injected nowProvider for date headings, week strip, workout logs, and weights', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final DateTime customDate = DateTime(2027, 3, 18); // Thursday
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
      nowProvider: () => customDate,
    );

    expect(controller.todayDayIndex, 3);
    expect(controller.selectedDayIndex, 3);
    expect(controller.todayDateIso, '2027-03-18');
    expect(controller.todayHeadingLabel, '3 月 18 日 · 周四');
    expect(controller.currentWeekLabel, '本周 3/15 – 3/21');
    expect(controller.currentWeekDayDates, <int>[15, 16, 17, 18, 19, 20, 21]);

    final WorkoutLog log = controller.completeWorkout(
      dayIndex: 3,
      sessionTitle: '周四自定义',
      durationMinutes: 20,
      completedSets: 3,
      exerciseIds: const <String>['dead-bug'],
      records: const <String, ExerciseLastRecord>{},
    );
    expect(log.dateIso, '2027-03-18');
    expect(log.id, startsWith('log-2027-03-18-'));

    expect(controller.addWeightEntry(53.9), isTrue);
    expect(controller.weightHistory.last.dateIso, '2027-03-18');
    expect(controller.weightHistory.last.weightKg, 53.9);

    controller.dispose();
  });

  testWidgets(
    'XiaozhuFitnessApp uses deterministic fixture clock when fixtureId is provided and respects injected nowProvider',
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
      expect(find.text('12 月 9 日 · 周三'), findsOneWidget);

      await tester.pumpWidget(
        XiaozhuFitnessApp(
          key: const ValueKey<String>('custom-clock-app'),
          storage: MemoryKeyValueStorage(),
          usePersistedState: false,
          nowProvider: () => DateTime(2027, 4, 2), // Friday
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('4 月 2 日 · 周五'), findsOneWidget);
    },
  );

  test('ShellController rolls back and reports error when storage writes fail, and self-heals partial multi-key writes on reload', () async {
    final MemoryKeyValueStorage failingStorage = MemoryKeyValueStorage(
      failWrites: true,
    );
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: failingStorage,
      usePersistedState: true,
    );

    final double initialWeight = controller.profile.weightKg;
    final String initialName = controller.profile.nickname;

    expect(await controller.saveWeightEntry(52.5), isFalse);
    expect(controller.profile.weightKg, initialWeight);
    expect(controller.lastStorageError, isNotNull);

    expect(
      await controller.saveBodyMetrics(
        gender: BodyGender.female,
        heightCm: 168,
        weightKg: 55.5,
        age: 29,
      ),
      isFalse,
    );
    expect(controller.profile.weightKg, initialWeight);
    expect(controller.lastStorageError, isNotNull);

    expect(
      await controller.saveProfileCard(nickname: '新昵称', signature: '新签名'),
      isFalse,
    );
    expect(controller.profile.nickname, initialName);
    expect(controller.lastStorageError, isNotNull);

    controller.dispose();

    // Simulate half-saved workout completion (progress.v1 write fails while coupled snapshot succeeds)
    final MemoryKeyValueStorage partialWorkoutStorage = MemoryKeyValueStorage(
      shouldFailWrite: (String key) => key.startsWith('progress.v1.'),
    );
    final ShellController workoutCtrl = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: partialWorkoutStorage,
      usePersistedState: true,
    );
    workoutCtrl.completeWorkout(
      dayIndex: 2,
      sessionTitle: '臀腿唤醒',
      durationMinutes: 25,
      completedSets: 9,
      exerciseIds: const <String>['glute-bridge'],
      records: const <String, ExerciseLastRecord>{},
    );
    await Future<void>.delayed(Duration.zero);

    expect(
      partialWorkoutStorage.getJson('progress.v1.fitness-starter@1'),
      isNull,
    );
    final ShellController reloadedWorkout = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: partialWorkoutStorage,
      usePersistedState: true,
    );
    expect(reloadedWorkout.weeklySchedule.isDayCompleted(2), isTrue);
    expect(reloadedWorkout.streakDays, workoutCtrl.streakDays);
    expect(reloadedWorkout.monthMinutes, workoutCtrl.monthMinutes);
    expect(reloadedWorkout.workoutLogs.first.sessionTitle, '臀腿唤醒');

    workoutCtrl.dispose();
    reloadedWorkout.dispose();

    // Simulate half-saved weight update (weights.v1 write fails while coupled snapshot succeeds)
    final MemoryKeyValueStorage partialWeightStorage = MemoryKeyValueStorage(
      shouldFailWrite: (String key) => key.startsWith('weights.v1.'),
    );
    final ShellController weightCtrl = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: partialWeightStorage,
      usePersistedState: true,
    );
    expect(await weightCtrl.saveWeightEntry(53.3), isTrue);
    expect(
      partialWeightStorage.getJson('weights.v1.fitness-starter@1'),
      isNull,
    );

    final ShellController reloadedWeight = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: partialWeightStorage,
      usePersistedState: true,
    );
    expect(reloadedWeight.profile.weightKg, 53.3);
    expect(reloadedWeight.weightHistory.last.weightKg, 53.3);
    expect(reloadedWeight.weightLogged, isTrue);

    weightCtrl.dispose();
    reloadedWeight.dispose();
  });

  testWidgets(
    'WeightLogSheet and BodyMetricsSheet stay open and display error feedback when storage writes fail',
    (WidgetTester tester) async {
      final MemoryKeyValueStorage failingStorage = MemoryKeyValueStorage(
        failWrites: true,
      );
      final ShellController controller = ShellController(
        fixture: resolveFitnessFixture('fitness-starter@1'),
        storage: failingStorage,
        usePersistedState: true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => Column(
                children: <Widget>[
                  ElevatedButton(
                    onPressed: () =>
                        showWeightLogSheet(context, controller: controller),
                    child: const Text('open-weight'),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        showBodyMetricsSheet(context, controller: controller),
                    child: const Text('open-metrics'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open-weight'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '53.5');
      await tester.tap(find.text('保存记录'));
      await tester.pumpAndSettle();

      // Sheet remains open with explicit storage error
      expect(find.text('记录体重'), findsOneWidget);
      expect(find.textContaining('本地保存失败'), findsOneWidget);

      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('open-metrics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存并同步'));
      await tester.pumpAndSettle();

      expect(find.text('身体参数'), findsOneWidget);
      expect(find.textContaining('本地保存失败'), findsOneWidget);
    },
  );
}
