import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/app_theme.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/coach/coach_controller.dart';
import 'package:xiaozhu_fitness/features/plan/weekly_plan_state.dart';
import 'package:xiaozhu_fitness/features/workout/relax_player_sheet.dart';
import 'package:xiaozhu_fitness/features/workout/workout_player_page.dart';
import 'package:xiaozhu_fitness/features/workout/workout_session_controller.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('WorkoutSessionController manages set check, rest +15s/skip, add set, swap, completion & feeling', () async {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController shell = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );
    final WorkoutSessionPlan session = shell.weeklySchedule.sessionForDay(
      kTodayDayIndex,
    )!;
    final WorkoutSessionController workout = WorkoutSessionController(
      shellController: shell,
      session: session,
      autoStartTimers: false,
    );

    // Default 3 sets for moderate intensity
    expect(workout.currentItem.sets.length, 3);
    expect(workout.isResting, isFalse);

    // Cannot finish before completing at least one set
    expect(workout.finishWorkout(), isFalse);
    expect(workout.notice, contains('至少一组'));

    // Check first set -> triggers rest countdown
    workout.toggleSetDone(0);
    expect(workout.currentItem.sets[0].done, isTrue);
    expect(workout.isResting, isTrue);
    final int initialRest = workout.restRemainingSeconds;

    // +15s and -15s adjust rest countdown
    workout.shiftRest(15);
    expect(workout.restRemainingSeconds, initialRest + 15);
    workout.shiftRest(-15);
    expect(workout.restRemainingSeconds, initialRest);

    // Skip rest clears rest bar
    workout.skipRest();
    expect(workout.isResting, isFalse);

    // Add a set
    workout.addSet();
    expect(workout.currentItem.sets.length, 4);

    // Swap exercise to same-muscle compliant alternative
    final String beforeId = workout.currentItem.exerciseId;
    final String swapMsg = workout.swapCurrentExercise();
    expect(swapMsg, contains('已换为'));
    expect(workout.currentItem.exerciseId, isNot(beforeId));

    // Finish workout updates shell streak, completed day, logs, and persists feeling
    final int streakBefore = shell.streakDays;
    expect(workout.finishWorkout(), isTrue);
    expect(workout.isFinished, isTrue);
    expect(shell.weeklySchedule.isDayCompleted(kTodayDayIndex), isTrue);
    expect(shell.streakDays, streakBefore + 1);
    expect(shell.workoutLogs.first.sessionTitle, session.title);

    workout.selectFeeling('tired');
    expect(shell.weeklySchedule.recentFeeling, 'tired');
    expect(shell.workoutLogs.first.feeling, 'tired');

    // Coach review references latest workout log and feeling
    final CoachController coach = CoachController(shellController: shell);
    await coach.sendMessage('帮我复盘刚才的训练');
    expect(coach.messages.last.sourceLabel, '本地训练记录 · 完赛复盘');
    expect(coach.messages.last.paragraphs.join(' '), contains(session.title));
    expect(coach.messages.last.paragraphs.join(' '), contains('偏累'));

    coach.dispose();
    workout.dispose();
    shell.dispose();
  });

  test(
    'WorkoutSessionController supports timed exercise intra-set countdown',
    () {
      final ShellController shell = ShellController(
        fixture: resolveFitnessFixture('fitness-starter@1'),
        storage: MemoryKeyValueStorage(),
        usePersistedState: false,
      );
      const WorkoutSessionPlan timedSession = WorkoutSessionPlan(
        dayIndex: kTodayDayIndex,
        title: '核心稳定',
        estimatedMinutes: 15,
        exerciseIds: <String>['plank'],
        setsPerExercise: 2,
      );
      final WorkoutSessionController workout = WorkoutSessionController(
        shellController: shell,
        session: timedSession,
        autoStartTimers: false,
      );

      workout.updateSetReps(0, 5);
      workout.startSetTimer(0);
      expect(workout.activeSetTimerIndex, 0);
      expect(workout.setTimerRemainingSeconds, 5);

      for (int i = 0; i < 5; i += 1) {
        workout.tickSetTimer();
      }
      expect(workout.activeSetTimerIndex, isNull);
      expect(workout.currentItem.sets[0].done, isTrue);
      expect(workout.isResting, isTrue);

      workout.dispose();
      shell.dispose();
    },
  );

  testWidgets(
    'WorkoutPlayerPage completes full flow from Today -> check set -> rest -> swap -> finish -> feeling -> Today',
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

      // Tap 开始训练
      await tester.tap(find.text('开始训练'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutPlayerPage), findsOneWidget);
      expect(find.text('臀桥'), findsOneWidget);

      // Check first set -> rest bar appears
      await tester.tap(find.bySemanticsLabel('完成第 1 组'));
      await tester.pump();
      expect(find.text('组间休息，喘口气'), findsOneWidget);

      // Tap +15s and Skip
      await tester.tap(find.text('+15s'));
      await tester.pump();
      await tester.tap(find.text('跳过'));
      await tester.pump();
      expect(find.text('组间休息，喘口气'), findsNothing);

      // Swap exercise
      await tester.tap(find.text('换替代动作'));
      await tester.pump();
      expect(find.textContaining('已换为'), findsOneWidget);

      // Finish workout -> summary view
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      expect(find.text('练完啦'), findsOneWidget);

      // Select feeling 刚好 and return to Today
      await tester.ensureVisible(find.text('刚好'));
      await tester.tap(find.text('刚好'));
      await tester.pump();
      await tester.ensureVisible(find.text('收好记录，回到今日'));
      await tester.tap(find.text('收好记录，回到今日'));
      await tester.pumpAndSettle();

      expect(find.textContaining('今日训练 · 已完成'), findsOneWidget);
      expect(find.text('13 天'), findsOneWidget);
    },
  );

  testWidgets('RelaxPlayerSheet opens from Today and records completion', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: MemoryKeyValueStorage(),
      usePersistedState: false,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildXiaozhuTheme(),
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return FilledButton(
                onPressed: () => showRelaxPlayerSheet(
                  context,
                  routine: kNeckRelaxRoutine,
                  controller: controller,
                  autoStart: false,
                ),
                child: const Text('打开舒缓'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开舒缓'));
    await tester.pumpAndSettle();
    expect(find.text('久坐肩颈舒缓'), findsOneWidget);
    expect(find.text('05:00'), findsOneWidget);

    await tester.tap(find.text('完成舒缓'));
    await tester.pumpAndSettle();
    expect(controller.relaxCount, 1);
  });
}
