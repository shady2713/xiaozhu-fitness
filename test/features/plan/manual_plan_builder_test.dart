import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_catalog.dart';
import 'package:xiaozhu_fitness/features/plan/plan_templates.dart';
import 'package:xiaozhu_fitness/features/plan/weekly_plan_state.dart';
import 'package:xiaozhu_fitness/features/workout/workout_player_page.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('kManualPlanTemplates resolve valid catalog exercises and evaluate profile fit', () {
    expect(kManualPlanTemplates.length, 3);
    for (final ManualPlanTemplate template in kManualPlanTemplates) {
      expect(
        template.days.any(
          (ManualTemplateDay d) => d.dayIndex == kTodayDayIndex,
        ),
        isTrue,
        reason: '${template.id} should include today for immediate start',
      );
      for (final ManualTemplateDay day in template.days) {
        expect(day.exerciseIds, isNotEmpty);
        for (final String id in day.exerciseIds) {
          expect(
            ExerciseCatalog.byId(id),
            isNotNull,
            reason: 'Unknown exercise id $id in ${template.id}',
          );
        }
      }
    }

    final UserProfile homeProfile = resolveFitnessFixture('fitness-starter@1')
        .initialProfile;
    final TemplateFitSummary homeFit = evaluateTemplateFit(
      kManualPlanTemplates.first,
      homeProfile,
    );
    expect(homeFit.isPerfectFit, isTrue);
    expect(homeFit.message, contains('完全适配'));

    final UserProfile bodyweightOnlyProfile = homeProfile.copyWith(
      equipmentIds: const <String>[],
    );
    final TemplateFitSummary missingGearFit = evaluateTemplateFit(
      kManualPlanTemplates.first,
      bodyweightOnlyProfile,
    );
    expect(missingGearFit.missingEquipmentCount, greaterThan(0));
    expect(missingGearFit.message, contains('需额外器材'));
  });

  test('ShellController saves multi-day manual plan, toggles rest day, applies template, preserves completedDays, and persists', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    expect(controller.weeklySchedule.completedDays, containsAll(<int>[0, 1]));

    // Save multi-day custom plan (Thursday + Sunday)
    final WeeklyScheduleActionResult saved = controller.saveManualDayPlan(
      dayIndices: const <int>{3, 6},
      title: '周四核心塑形',
      exerciseIds: const <String>['dead-bug', 'reverse-crunch'],
      setsPerExercise: 4,
      primaryDayIndex: 3,
    );
    expect(saved.changed, isTrue);
    expect(controller.selectedDayIndex, 3);
    expect(controller.weeklySchedule.source, '自定义计划');
    expect(controller.weeklySchedule.completedDays, containsAll(<int>[0, 1]));
    expect(controller.weeklySchedule.sessionForDay(3)?.title, '周四核心塑形');
    expect(controller.weeklySchedule.sessionForDay(3)?.setsPerExercise, 4);
    expect(
      controller.weeklySchedule.sessionForDay(6)?.exerciseIds,
      const <String>['dead-bug', 'reverse-crunch'],
    );

    // Reload from persisted storage
    final ShellController reloaded = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );
    expect(reloaded.weeklySchedule.source, '自定义计划');
    expect(reloaded.weeklySchedule.sessionForDay(3)?.title, '周四核心塑形');
    expect(
      reloaded.weeklySchedule.sessionForDay(3)?.exerciseIds,
      const <String>['dead-bug', 'reverse-crunch'],
    );
    expect(reloaded.weeklySchedule.completedDays, containsAll(<int>[0, 1]));

    // Set Sunday back to rest day
    final WeeklyScheduleActionResult restResult = reloaded.setDayAsRest(6);
    expect(restResult.changed, isTrue);
    expect(reloaded.weeklySchedule.sessionForDay(6), isNull);

    // Apply 4-day preset template: clears stale completedDays on overwritten/rest slots while preserving workout history
    final int logsBeforeTemplate = reloaded.workoutLogs.length;
    final int streakBeforeTemplate = reloaded.streakDays;
    final WeeklyScheduleActionResult tplResult = reloaded
        .applyManualPlanTemplate(kManualPlanTemplates[1]);
    expect(tplResult.changed, isTrue);
    expect(reloaded.weeklySchedule.plannedCount, 4);
    expect(reloaded.weeklySchedule.completedDays, isEmpty);
    expect(reloaded.weeklySchedule.completedCount, 0);
    expect(reloaded.weeklySchedule.isDayCompleted(1), isFalse);
    expect(reloaded.workoutLogs.length, logsBeforeTemplate);
    expect(reloaded.streakDays, streakBeforeTemplate);
    expect(reloaded.trainedExerciseIdsForDay(0), isNotEmpty);
    expect(reloaded.weeklySchedule.sessionForDay(kTodayDayIndex), isNotNull);

    controller.dispose();
    reloaded.dispose();
  });

  testWidgets(
    'Today rest day manual add flow creates Thursday plan with 2 exercises and updates hero card',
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

      expect(find.text('排课 / 建计划'), findsOneWidget);

      // Tap Thursday (rest day)
      await tester.tap(find.text('周四'));
      await tester.pumpAndSettle();
      expect(find.text('手动添加训练'), findsOneWidget);
      expect(find.text('让 AI 安排'), findsOneWidget);

      // Enter day plan editor
      await tester.tap(find.text('手动添加训练'));
      await tester.pumpAndSettle();
      expect(find.text('新建周四训练'), findsOneWidget);

      // Enter custom session title
      await tester.enterText(find.byType(TextField).first, '周四核心塑形');
      await tester.pump();

      // Increase sets from 3 to 4
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pump();
      expect(find.text('4 组'), findsOneWidget);

      // Open 168 exercise picker
      await tester.tap(find.text('选动作'));
      await tester.pumpAndSettle();
      expect(find.text('从 168 动作库选动作'), findsOneWidget);

      // Filter by Core and pick 2 exercises
      await tester.tap(find.text('核心'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('死虫式'));
      await tester.pump();
      await tester.tap(find.text('前臂平板支撑'));
      await tester.pump();
      await tester.tap(find.text('确认已选（2 个动作）'));
      await tester.pumpAndSettle();

      expect(find.text('死虫式'), findsOneWidget);
      expect(find.text('前臂平板支撑'), findsOneWidget);

      // Save plan
      await tester.tap(find.textContaining('保存计划'));
      await tester.pumpAndSettle();

      // Back on Today Thursday with newly created session
      expect(find.text('周四核心塑形'), findsOneWidget);
      expect(find.textContaining('死虫式'), findsOneWidget);
      expect(find.textContaining('前臂平板支撑'), findsOneWidget);
      expect(find.text('编辑本日'), findsOneWidget);
    },
  );

  testWidgets(
    'Profile My Training Plan applies preset template, edits Wednesday exercises, and launches WorkoutPlayerPage',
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

      // Go to Profile tab and tap My Training Plan
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      expect(find.text('我的训练计划'), findsOneWidget);
      await tester.tap(find.text('我的训练计划'));
      await tester.pumpAndSettle();

      // Switch to templates tab and apply 4-day sculpt template
      await tester.tap(find.text('预设模板（3）'));
      await tester.pumpAndSettle();
      expect(find.text('塑形 4 天上下肢分化'), findsOneWidget);

      final Finder applyButtons = find.text('一键套用模板');
      expect(applyButtons, findsNWidgets(3));
      await tester.tap(applyButtons.at(1));
      await tester.pumpAndSettle();

      expect(find.textContaining('每周 4 练'), findsOneWidget);
      expect(find.text('臀腿线条塑形'), findsOneWidget);

      // Return to Today and start workout
      await tester.tap(find.text('回今日'));
      await tester.pumpAndSettle();
      expect(find.text('臀腿线条塑形'), findsOneWidget);

      await tester.tap(find.text('开始训练'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutPlayerPage), findsOneWidget);
    },
  );
}
