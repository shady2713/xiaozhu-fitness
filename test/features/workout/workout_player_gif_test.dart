import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/app_theme.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_gif_player.dart';
import 'package:xiaozhu_fitness/features/plan/weekly_plan_state.dart';
import 'package:xiaozhu_fitness/features/workout/workout_player_page.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  testWidgets(
    'WorkoutPlayerPage embeds compact expandable ExerciseGifPlayer and updates GIF on exercise swap',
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

      final WorkoutSessionPlan session = shell.weeklySchedule.sessionForDay(
        kTodayDayIndex,
      )!;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildXiaozhuTheme(),
          home: WorkoutPlayerPage(
            shellController: shell,
            session: session,
            autoStartTimers: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ExerciseGifPlayer), findsOneWidget);
      final Image beforeImage = tester.widget<Image>(find.byType(Image));
      expect(
        (beforeImage.image as AssetImage).assetName,
        'assets/exercises/glute-bridge.gif',
      );

      // Compact mode supports expand/collapse and pause/play
      expect(find.text('展开'), findsOneWidget);
      await tester.tap(find.text('展开'));
      await tester.pumpAndSettle();
      expect(find.text('收起'), findsOneWidget);

      await tester.tap(find.text('收起'));
      await tester.pumpAndSettle();
      expect(find.text('展开'), findsOneWidget);

      await tester.tap(find.text('暂停'));
      await tester.pump();
      expect(find.text('动作演示 · 已暂停'), findsOneWidget);

      // Swap alternative exercise -> GIF updates and auto-resumes
      await tester.tap(find.text('换替代动作'));
      await tester.pump();

      final Image afterImage = tester.widget<Image>(find.byType(Image));
      expect(
        (afterImage.image as AssetImage).assetName,
        isNot('assets/exercises/glute-bridge.gif'),
      );
      expect(find.text('动作演示 · 播放中'), findsOneWidget);

      // Set checking remains responsive
      await tester.tap(find.bySemanticsLabel('完成第 1 组'));
      await tester.pump();
      expect(find.text('组间休息，喘口气'), findsOneWidget);
    },
  );
}
