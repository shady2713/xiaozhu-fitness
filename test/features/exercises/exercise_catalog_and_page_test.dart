import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_catalog.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_models.dart';
import 'package:xiaozhu_fitness/features/exercises/exercises_controller.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';
import 'package:xiaozhu_fitness/shared/widgets/muscle_map/muscle_map.dart';

void main() {
  test('curated Chinese exercise catalog has 150-180 valid exercises across all 7 groups', () {
    final List<ExerciseEntry> all = ExerciseCatalog.all;
    expect(all.length, inInclusiveRange(150, 180));

    final Set<String> seenIds = <String>{};
    final Set<String> seenNames = <String>{};
    final Set<String> validEquipIds = kEquipmentCatalog
        .map((EquipmentItem e) => e.id)
        .toSet();
    final Set<String> validGroupIds = kMuscleGroups
        .map((MuscleGroup g) => g.id)
        .toSet();

    for (final ExerciseEntry item in all) {
      expect(seenIds.add(item.id), isTrue, reason: 'Duplicate id: ${item.id}');
      expect(
        seenNames.add(item.name),
        isTrue,
        reason: 'Duplicate name: ${item.name}',
      );
      expect(validGroupIds.contains(item.muscleGroupId), isTrue);
      expect(item.primaryParts, isNotEmpty);
      for (final String part in item.allAnatomyParts) {
        expect(
          kAnatomyPartToGroupId.containsKey(part),
          isTrue,
          reason: 'Unknown anatomy part $part on ${item.id}',
        );
      }
      for (final String equipId in item.requiredEquipmentIds) {
        expect(
          validEquipIds.contains(equipId),
          isTrue,
          reason: 'Unknown equipment $equipId on ${item.id}',
        );
      }
      expect(item.steps.length, greaterThanOrEqualTo(3));
      expect(item.commonMistakes.length, greaterThanOrEqualTo(2));
      expect(item.tip.trim(), isNotEmpty);
      expect(item.alternativeIds.length, greaterThanOrEqualTo(2));
      for (final String altId in item.alternativeIds) {
        final ExerciseEntry? alt = ExerciseCatalog.byId(altId);
        expect(
          alt,
          isNotNull,
          reason: 'Missing alternative $altId on ${item.id}',
        );
        expect(alt!.id, isNot(item.id));
        expect(
          alt.muscleGroupId,
          item.muscleGroupId,
          reason: 'Cross-group alternative $altId on ${item.id}',
        );
      }
    }

    // All 7 muscle groups covered
    for (final MuscleGroup group in kMuscleGroups) {
      final int groupCount = all
          .where((ExerciseEntry e) => e.muscleGroupId == group.id)
          .length;
      expect(groupCount, greaterThanOrEqualTo(20));
    }

    // All baseline sample exercise IDs preserved
    for (final ExerciseItem sample in kSampleExercises) {
      expect(ExerciseCatalog.byId(sample.id), isNotNull);
    }

    // All 3 exercise types and 3 difficulty levels covered
    for (final ExerciseCategoryType type in ExerciseCategoryType.values) {
      expect(all.any((ExerciseEntry e) => e.exerciseType == type), isTrue);
    }
    for (final ExerciseDifficulty diff in ExerciseDifficulty.values) {
      expect(all.any((ExerciseEntry e) => e.difficulty == diff), isTrue);
    }
  });

  test(
    'ExercisesController filters by owned equipment, muscle group, and query',
    () {
      final ExercisesController controller = ExercisesController();
      final List<String> homeGear = <String>['mat', 'dumbbell', 'band'];

      expect(controller.ownedEquipmentOnly, isTrue);
      final int homeCount = controller.filteredExercises(homeGear).length;
      expect(homeCount, greaterThan(60));
      expect(homeCount, lessThan(ExerciseCatalog.all.length));

      controller.toggleOwnedEquipmentOnly(false);
      expect(
        controller.filteredExercises(homeGear).length,
        ExerciseCatalog.all.length,
      );

      controller.selectGroup('glutes');
      expect(controller.selectedGroupId, 'glutes');
      expect(controller.mapSide, MuscleMapSide.back);
      final List<ExerciseEntry> gluteItems = controller.filteredExercises(
        homeGear,
      );
      expect(gluteItems, isNotEmpty);
      expect(
        gluteItems.every((ExerciseEntry e) => e.muscleGroupId == 'glutes'),
        isTrue,
      );

      // Selecting the same group again resets to all
      controller.selectGroup('glutes');
      expect(controller.selectedGroupId, 'all');

      controller.setSearchQuery('杠铃卧推');
      final List<ExerciseEntry> searchItems = controller.filteredExercises(
        homeGear,
      );
      expect(
        searchItems.map((ExerciseEntry e) => e.id),
        contains('bench-press'),
      );
    },
  );

  testWidgets(
    'Exercises tab filters, opens detail sheet, switches alternative, and asks coach',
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

      await tester.tap(find.text('动作'));
      await tester.pumpAndSettle();

      expect(find.text('动作库'), findsOneWidget);
      expect(find.text('仅看已有器材'), findsOneWidget);

      // Toggle gender and side
      await tester.tap(find.text('男'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('背').first);
      await tester.pumpAndSettle();

      // Filter by glutes pill (visible directly in Wrap)
      await tester.tap(find.text('臀').first);
      await tester.pumpAndSettle();
      expect(find.text('臀桥'), findsOneWidget);

      // Turn off owned-only switch and search for barbell gym exercise
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      await tester.tap(find.text('全部'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '杠铃卧推');
      await tester.pumpAndSettle();

      // Open exercise detail sheet
      final Finder benchPressRow = find.descendant(
        of: find.byType(InkWell),
        matching: find.text('杠铃卧推'),
      );
      await tester.tap(benchPressRow);
      await tester.pumpAndSettle();

      expect(find.text('标准要点'), findsOneWidget);
      expect(find.text('常见误区'), findsOneWidget);
      expect(find.text('同肌群替代动作'), findsOneWidget);
      expect(find.text('问私教'), findsOneWidget);

      // Switch to an alternative inside the sheet
      final Finder altTile = find.text('哑铃地板卧推');
      await tester.ensureVisible(altTile);
      await tester.tap(altTile);
      await tester.pumpAndSettle();

      // Tap Ask Coach and verify transition to AI Coach tab with context banner
      await tester.tap(find.text('问私教'));
      await tester.pumpAndSettle();

      expect(find.text('AI 私教'), findsOneWidget);
      expect(find.text('正在问：哑铃地板卧推'), findsOneWidget);
      expect(find.text('预设提问：哑铃地板卧推怎么做更标准？'), findsOneWidget);

      // Clear context banner
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('正在问：哑铃地板卧推'), findsNothing);
    },
  );
}
