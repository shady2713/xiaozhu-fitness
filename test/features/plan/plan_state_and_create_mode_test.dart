import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/plan/weekly_plan_state.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('WeeklyScheduleState decouples rest/overwritten days from completedDays and generates per-day default titles', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    expect(controller.weeklySchedule.completedCount, 2);
    expect(controller.weeklySchedule.isDayCompleted(0), isTrue);
    expect(controller.weeklySchedule.isDayCompleted(1), isTrue);
    final int initialLogs = controller.workoutLogs.length;
    final int initialStreak = controller.streakDays;
    final int initialMinutes = controller.monthMinutes;

    // Setting completed Monday (day 0) to rest removes completed state from schedule, preserves history
    final WeeklyScheduleActionResult restRes = controller.setDayAsRest(0);
    expect(restRes.changed, isTrue);
    expect(controller.weeklySchedule.sessionForDay(0), isNull);
    expect(controller.weeklySchedule.isDayCompleted(0), isFalse);
    expect(controller.weeklySchedule.completedDays.contains(0), isFalse);
    expect(controller.weeklySchedule.completedCount, 1);
    expect(controller.workoutLogs.length, initialLogs);
    expect(controller.streakDays, initialStreak);
    expect(controller.monthMinutes, initialMinutes);
    expect(controller.trainedExerciseIdsForDay(0), isNotEmpty);

    // Overwriting completed Tuesday (day 1) with new workout clears stale completion
    final WeeklyScheduleActionResult overwriteRes = controller
        .saveManualDayPlan(
          dayIndices: const <int>{1},
          title: '全新周二计划',
          exerciseIds: const <String>['box-squat'],
          setsPerExercise: 3,
        );
    expect(overwriteRes.changed, isTrue);
    expect(controller.weeklySchedule.isDayCompleted(1), isFalse);
    expect(controller.weeklySchedule.completedCount, 0);
    expect(controller.trainedExerciseIdsForDay(1), isNotEmpty);

    // Multi-day save with empty title generates distinct weekday default titles per day
    final WeeklyScheduleActionResult multiRes = controller.saveManualDayPlan(
      dayIndices: const <int>{3, 4},
      title: '   ',
      exerciseIds: const <String>['dead-bug', 'glute-bridge'],
      setsPerExercise: 3,
      primaryDayIndex: 3,
    );
    expect(multiRes.changed, isTrue);
    expect(controller.weeklySchedule.sessionForDay(3)?.title, '周四自定义训练');
    expect(controller.weeklySchedule.sessionForDay(4)?.title, '周五自定义训练');

    // Stale JSON with completedDay pointing to null slot is sanitized on load
    final WeeklyScheduleState sanitized = WeeklyScheduleState.fromJson(
      <String, dynamic>{
        ...controller.weeklySchedule.toJson(),
        'completedDays': <int>[0, 6],
      },
      fallback: controller.weeklySchedule,
    );
    expect(sanitized.isDayCompleted(0), isFalse);
    expect(sanitized.isDayCompleted(6), isFalse);
    expect(sanitized.completedCount, 0);

    controller.dispose();
  });

  testWidgets(
    'PlanManagerPage distinguishes blank create mode from day edit, generates per-day titles, and avoids rest+completed conflict',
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

      // Open PlanManagerPage from Today
      await tester.tap(find.text('排课 / 建计划'));
      await tester.pumpAndSettle();
      expect(find.text('每周 5 练 · 已完成 2 练'), findsOneWidget);

      // Tap top '新建计划' -> opens blank create mode pre-selecting first rest day (Thursday)
      await tester.tap(find.text('新建计划'));
      await tester.pumpAndSettle();
      expect(find.text('新建计划'), findsOneWidget);
      expect(find.text('动作清单（0）'), findsOneWidget);
      expect(find.text('设为休息日'), findsNothing);

      // Multi-select Friday in addition to pre-selected Thursday, keep title blank
      await tester.tap(find.text('周五'));
      await tester.pump();
      expect(find.text('默认：周四自定义训练 / 周五自定义训练'), findsOneWidget);

      // Pick 1 exercise and save
      await tester.tap(find.text('选动作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('核心'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('死虫式'));
      await tester.pump();
      await tester.tap(find.text('确认已选（1 个动作）'));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('保存计划'));
      await tester.pumpAndSettle();

      // Verify per-day default titles appear on Thursday and Friday cards
      expect(find.text('周四自定义训练'), findsOneWidget);
      expect(find.text('周五自定义训练'), findsOneWidget);

      // Set completed Monday (day 0) to rest -> completed count drops from 2 to 1 and no rest+completed badge
      final Finder restButtons = find.text('休息');
      await tester.ensureVisible(restButtons.first);
      await tester.tap(restButtons.first);
      await tester.pumpAndSettle();

      expect(find.text('每周 5 练 · 已完成 1 练'), findsOneWidget);
      expect(find.text('已完成'), findsOneWidget);
    },
  );
}
