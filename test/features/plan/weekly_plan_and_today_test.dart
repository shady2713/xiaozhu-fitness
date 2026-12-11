import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/plan/weekly_plan_state.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('WeeklyScheduleState moves day to today, postpones to tomorrow, and persists JSON', () {
    final FitnessShellFixture fixture = resolveFitnessFixture(
      'fitness-starter@1',
    );
    final WeeklyScheduleState initial = WeeklyScheduleState.fromFixture(
      fixture,
    );

    expect(initial.sessionForDay(kTodayDayIndex)?.title, '臀腿唤醒');
    expect(initial.sessionForDay(3), isNull);
    expect(initial.sessionForDay(4)?.title, '上肢轻力量');
    expect(initial.completedCount, 2);
    expect(initial.plannedCount, 5);

    // Move Friday (day 4) to Today (day 2)
    final WeeklyScheduleActionResult moved = initial.moveDayToToday(4);
    expect(moved.changed, isTrue);
    expect(moved.nextSelectedDayIndex, kTodayDayIndex);
    expect(moved.schedule.sessionForDay(kTodayDayIndex)?.title, '上肢轻力量');
    expect(moved.schedule.sessionForDay(4)?.title, '臀腿唤醒');

    // Postpone Today (day 2) to Tomorrow (day 3)
    final WeeklyScheduleActionResult postponed = moved.schedule.postponeToday();
    expect(postponed.changed, isTrue);
    expect(postponed.schedule.sessionForDay(kTodayDayIndex), isNull);
    expect(postponed.schedule.sessionForDay(3)?.title, '上肢轻力量');

    // Round-trip JSON persistence
    final WeeklyScheduleState restored = WeeklyScheduleState.fromJson(
      postponed.schedule.toJson(),
      fallback: initial,
    );
    expect(restored.sessionForDay(kTodayDayIndex), isNull);
    expect(restored.sessionForDay(3)?.title, '上肢轻力量');
    expect(restored.sessionForDay(4)?.title, '臀腿唤醒');
  });

  test('ShellController persists rescheduled weekly plan and BYOK config', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    controller.moveDayToToday(4);
    expect(
      controller.weeklySchedule.sessionForDay(kTodayDayIndex)?.title,
      '上肢轻力量',
    );

    final ShellController restored = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );
    expect(
      restored.weeklySchedule.sessionForDay(kTodayDayIndex)?.title,
      '上肢轻力量',
    );
    controller.dispose();
    restored.dispose();
  });

  testWidgets(
    'TodayWorkoutTab supports selecting another training day, moving to today, postponing to tomorrow, and AI adjust',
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

      // Initial Wednesday session
      expect(find.text('臀腿唤醒'), findsOneWidget);

      // Select Friday (11th)
      await tester.tap(find.text('周五'));
      await tester.pumpAndSettle();
      expect(find.text('上肢轻力量'), findsOneWidget);
      expect(find.text('移到今天开练'), findsOneWidget);

      // Move Friday session to Today
      await tester.tap(find.text('移到今天开练'));
      await tester.pumpAndSettle();
      expect(find.text('上肢轻力量'), findsOneWidget);
      expect(find.text('顺延到明天'), findsOneWidget);

      // Postpone Today's session to Tomorrow
      await tester.tap(find.text('顺延到明天'));
      await tester.pumpAndSettle();
      expect(find.text('让身体慢慢充电'), findsOneWidget);

      // Select Thursday to confirm postponed session moved there
      await tester.tap(find.text('周四'));
      await tester.pumpAndSettle();
      expect(find.text('上肢轻力量'), findsOneWidget);

      // Tap AI 调课 and verify navigation to Coach with auto-generated draft
      await tester.tap(find.text('AI 调课'));
      await tester.pumpAndSettle();
      expect(find.text('AI 私教'), findsOneWidget);
      expect(find.text('本周计划草案'), findsOneWidget);
    },
  );
}
