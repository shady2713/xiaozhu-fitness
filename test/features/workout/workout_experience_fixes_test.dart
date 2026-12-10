import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/app_theme.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/features/plan/weekly_plan_state.dart';
import 'package:xiaozhu_fitness/features/workout/workout_player_page.dart';
import 'package:xiaozhu_fitness/features/workout/workout_session_controller.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('WorkoutSessionController initializes 1 to 6 sets without truncating to 2-4', () {
    final ShellController shell = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: MemoryKeyValueStorage(),
      usePersistedState: false,
    );
    addTearDown(shell.dispose);

    for (final int plannedSets in <int>[1, 5, 6]) {
      final WorkoutSessionPlan session = WorkoutSessionPlan(
        dayIndex: kTodayDayIndex,
        title: '自定义 $plannedSets 组',
        estimatedMinutes: 25,
        exerciseIds: const <String>['db-floor-press'],
        setsPerExercise: plannedSets,
      );
      final WorkoutSessionController workout = WorkoutSessionController(
        shellController: shell,
        session: session,
        autoStartTimers: false,
      );
      expect(workout.currentItem.sets.length, plannedSets);
      workout.dispose();
    }

    // Mark recent feeling as tired: 1 stays 1, 5 becomes 4, 6 becomes 5.
    shell.updateLatestWorkoutFeeling('tired');

    final Map<int, int> tiredExpected = <int, int>{1: 1, 5: 4, 6: 5};
    for (final MapEntry<int, int> entry in tiredExpected.entries) {
      final WorkoutSessionController workout = WorkoutSessionController(
        shellController: shell,
        session: WorkoutSessionPlan(
          dayIndex: kTodayDayIndex,
          title: '疲劳减量 ${entry.key} 组',
          estimatedMinutes: 25,
          exerciseIds: const <String>['db-floor-press'],
          setsPerExercise: entry.key,
        ),
        autoStartTimers: false,
      );
      expect(workout.currentItem.sets.length, entry.value);
      workout.dispose();
    }
  });

  test('WorkoutSessionController wires restSoundEnabled on natural rest completion and skips on mute or manual skip', () {
    final ShellController shell = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: MemoryKeyValueStorage(),
      usePersistedState: false,
    );
    addTearDown(shell.dispose);

    int alertCalls = 0;
    final WorkoutSessionController workout = WorkoutSessionController(
      shellController: shell,
      session: const WorkoutSessionPlan(
        dayIndex: kTodayDayIndex,
        title: '提示音测试',
        estimatedMinutes: 20,
        exerciseIds: <String>['db-floor-press'],
        setsPerExercise: 3,
      ),
      autoStartTimers: false,
      onRestAlert: () async {
        alertCalls += 1;
      },
    );
    addTearDown(workout.dispose);

    // 1. Sound enabled + natural countdown completion -> triggers alert
    expect(shell.restSoundEnabled, isTrue);
    workout.toggleSetDone(0);
    expect(workout.isResting, isTrue);
    final int restSecs = workout.restRemainingSeconds;
    for (int i = 0; i < restSecs; i += 1) {
      workout.tickRestTimer();
    }
    expect(workout.isResting, isFalse);
    expect(alertCalls, 1);
    expect(workout.restAlertPlayedCount, 1);
    expect(workout.lastRestCueStatus, RestCueStatus.alerted);
    expect(workout.notice, contains('已提示音提醒'));

    // 2. Sound muted + natural countdown completion -> skips alert
    shell.toggleRestSound(false);
    workout.toggleSetDone(1);
    final int mutedRestSecs = workout.restRemainingSeconds;
    for (int i = 0; i < mutedRestSecs; i += 1) {
      workout.tickRestTimer();
    }
    expect(workout.isResting, isFalse);
    expect(alertCalls, 1);
    expect(workout.restAlertPlayedCount, 1);
    expect(workout.lastRestCueStatus, RestCueStatus.muted);
    expect(workout.notice, contains('已静音'));

    // 3. Sound re-enabled + manual skipRest -> does not trigger alert
    shell.toggleRestSound(true);
    workout.toggleSetDone(2);
    workout.skipRest();
    expect(alertCalls, 1);
    expect(workout.restAlertPlayedCount, 1);
    expect(workout.lastRestCueStatus, RestCueStatus.none);
  });

  test('WorkoutSessionController aligns summaryMinutes with 240-minute WorkoutLog cap', () {
    final ShellController shell = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: MemoryKeyValueStorage(),
      usePersistedState: false,
    );
    addTearDown(shell.dispose);

    final WorkoutSessionController workout = WorkoutSessionController(
      shellController: shell,
      session: const WorkoutSessionPlan(
        dayIndex: kTodayDayIndex,
        title: '超长时长测试',
        estimatedMinutes: 300,
        exerciseIds: <String>['db-floor-press'],
        setsPerExercise: 2,
      ),
      autoStartTimers: false,
      initialElapsedSeconds: 300 * 60,
    );
    addTearDown(workout.dispose);

    workout.toggleSetDone(0);
    expect(workout.finishWorkout(), isTrue);
    expect(workout.summaryMinutes, 240);
    expect(shell.workoutLogs.first.durationMinutes, 240);
  });

  testWidgets(
    'WorkoutPlayerPage keeps focus across multi-digit decimal weight and reps input and renders 5 sets',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ShellController shell = ShellController(
        fixture: resolveFitnessFixture('fitness-starter@1'),
        storage: MemoryKeyValueStorage(),
        usePersistedState: false,
      );
      addTearDown(shell.dispose);

      const WorkoutSessionPlan fiveSetSession = WorkoutSessionPlan(
        dayIndex: kTodayDayIndex,
        title: '上肢 5 组训练',
        estimatedMinutes: 30,
        exerciseIds: <String>['db-floor-press'],
        setsPerExercise: 5,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildXiaozhuTheme(),
          home: WorkoutPlayerPage(
            shellController: shell,
            session: fiveSetSession,
            autoStartTimers: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 5 set rows render (not truncated to 4)
      expect(find.bySemanticsLabel('完成第 5 组'), findsOneWidget);

      final Finder row0WeightField = find.byType(TextField).at(0);
      final Finder row0RepsField = find.byType(TextField).at(1);

      // Focus weight field and enter '12.5' character-by-character without losing focus
      await tester.tap(row0WeightField);
      await tester.pump();
      FocusNode? weightFocus = tester
          .widget<TextField>(row0WeightField)
          .focusNode;
      expect(weightFocus?.hasFocus, isTrue);

      for (final String step in <String>['1', '12', '12.', '12.5']) {
        tester.testTextInput.enterText(step);
        await tester.pump();
        weightFocus = tester.widget<TextField>(row0WeightField).focusNode;
        expect(
          weightFocus?.hasFocus,
          isTrue,
          reason: 'Weight input lost focus after typing "$step"',
        );
        expect(
          tester.widget<TextField>(row0WeightField).controller?.text,
          step,
        );
      }

      // Focus reps field and enter '15' character-by-character without losing focus
      await tester.tap(row0RepsField);
      await tester.pump();
      FocusNode? repsFocus = tester.widget<TextField>(row0RepsField).focusNode;
      expect(repsFocus?.hasFocus, isTrue);

      for (final String step in <String>['1', '15']) {
        tester.testTextInput.enterText(step);
        await tester.pump();
        repsFocus = tester.widget<TextField>(row0RepsField).focusNode;
        expect(
          repsFocus?.hasFocus,
          isTrue,
          reason: 'Reps input lost focus after typing "$step"',
        );
        expect(tester.widget<TextField>(row0RepsField).controller?.text, step);
      }

      // Check set 1 and finish -> saved ExerciseLastRecord matches 12.5 kg & 15 reps
      await tester.tap(find.bySemanticsLabel('完成第 1 组'));
      await tester.pump();
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      final ExerciseLastRecord? savedRecord = shell.lastRecordForExercise(
        'db-floor-press',
      );
      expect(savedRecord, isNotNull);
      expect(savedRecord!.weightKg, 12.5);
      expect(savedRecord.reps, 15);
    },
  );

  testWidgets(
    'WorkoutPlayerPage intercepts system back via PopScope when sets are checked',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ShellController shell = ShellController(
        fixture: resolveFitnessFixture('fitness-starter@1'),
        storage: MemoryKeyValueStorage(),
        usePersistedState: false,
      );
      addTearDown(shell.dispose);

      const WorkoutSessionPlan session = WorkoutSessionPlan(
        dayIndex: kTodayDayIndex,
        title: '返回拦截测试',
        estimatedMinutes: 20,
        exerciseIds: <String>['glute-bridge'],
        setsPerExercise: 3,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildXiaozhuTheme(),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return FilledButton(
                  onPressed: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => WorkoutPlayerPage(
                          shellController: shell,
                          session: session,
                          autoStartTimers: false,
                        ),
                      ),
                    );
                  },
                  child: const Text('进入跟练'),
                );
              },
            ),
          ),
        ),
      );

      // Without progress, system back exits immediately
      await tester.tap(find.text('进入跟练'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutPlayerPage), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutPlayerPage), findsNothing);

      // With set 1 checked, system back opens exit confirmation sheet
      await tester.tap(find.text('进入跟练'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('完成第 1 组'));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('先退出本次跟练？'), findsOneWidget);

      // Tap '继续跟练' -> remains on WorkoutPlayerPage with progress intact
      await tester.tap(find.text('继续跟练'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutPlayerPage), findsOneWidget);
      expect(find.text('组间休息，喘口气'), findsOneWidget);

      // System back again -> tap '放弃记录并返回今日' -> pops page
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('先退出本次跟练？'), findsOneWidget);
      await tester.tap(find.text('放弃记录并返回今日'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutPlayerPage), findsNothing);
    },
  );

  testWidgets(
    'WorkoutPlayerPage rest bar and natural rest completion notice reflect restSoundEnabled',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ShellController shell = ShellController(
        fixture: resolveFitnessFixture('fitness-starter@1'),
        storage: MemoryKeyValueStorage(),
        usePersistedState: false,
      );
      addTearDown(shell.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildXiaozhuTheme(),
          home: WorkoutPlayerPage(
            shellController: shell,
            session: const WorkoutSessionPlan(
              dayIndex: kTodayDayIndex,
              title: '休息提醒界面测试',
              estimatedMinutes: 20,
              exerciseIds: <String>['glute-bridge'],
              setsPerExercise: 3,
            ),
            autoStartTimers: true,
          ),
        ),
      );
      await tester.pump();

      // Default sound enabled -> rest bar shows 提示音已开
      await tester.tap(find.bySemanticsLabel('完成第 1 组'));
      await tester.pump();
      expect(find.text('提示音已开'), findsOneWidget);

      // Natural rest completion shows alerted notice & badge
      await tester.pump(const Duration(seconds: 76));
      expect(find.textContaining('已提示音提醒'), findsOneWidget);
      expect(find.text('已提醒'), findsOneWidget);

      // Mute sound -> rest bar shows 已静音 & natural completion shows muted notice
      shell.toggleRestSound(false);
      await tester.tap(find.bySemanticsLabel('完成第 2 组'));
      await tester.pump();
      expect(find.text('已静音'), findsOneWidget);

      await tester.pump(const Duration(seconds: 76));
      expect(find.textContaining('休息结束（已静音）'), findsOneWidget);
    },
  );
}
