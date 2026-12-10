import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/app_theme.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_catalog.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_detail_sheet.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_gif_assets.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_gif_player.dart';
import 'package:xiaozhu_fitness/features/exercises/exercise_models.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';
import 'package:xiaozhu_fitness/shared/widgets/muscle_map/muscle_map_geometry.dart';

class _PendingAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => Completer<ByteData>().future;

  @override
  Future<ImmutableBuffer> loadBuffer(String key) =>
      Completer<ImmutableBuffer>().future;
}

class _FailingAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      Future<ByteData>.error(StateError('Simulated missing asset: $key'));

  @override
  Future<ImmutableBuffer> loadBuffer(String key) =>
      Future<ImmutableBuffer>.error(
        StateError('Simulated missing asset buffer: $key'),
      );
}

void main() {
  group('Joint-safe alternative filtering across all 168 exercises', () {
    test('alternativesFor strictly excludes conflicting exercises for every limitation across all 168 exercises', () {
      const List<String> homeGear = <String>['mat', 'dumbbell', 'band'];
      final List<List<BodyLimitation>> limitationSets = <List<BodyLimitation>>[
        for (final BodyLimitation lim in BodyLimitation.values)
          <BodyLimitation>[lim],
        BodyLimitation.values,
      ];

      for (final List<BodyLimitation> activeLimitations in limitationSets) {
        for (final ExerciseEntry exercise in ExerciseCatalog.all) {
          final List<ExerciseEntry> alts = ExerciseCatalog.alternativesFor(
            exercise,
            ownedEquipmentIds: homeGear,
            limitations: activeLimitations,
          );
          final int totalSafeInGroup = ExerciseCatalog.all
              .where(
                (ExerciseEntry item) =>
                    item.muscleGroupId == exercise.muscleGroupId &&
                    item.id != exercise.id &&
                    item.conflictingLimitations(activeLimitations).isEmpty,
              )
              .length;

          expect(
            alts.length,
            totalSafeInGroup >= 3 ? 3 : totalSafeInGroup,
            reason:
                'Expected safe alternatives for ${exercise.id} under $activeLimitations',
          );
          final Set<String> seen = <String>{};
          for (final ExerciseEntry alt in alts) {
            expect(seen.add(alt.id), isTrue);
            expect(alt.id, isNot(exercise.id));
            expect(alt.muscleGroupId, exercise.muscleGroupId);
            expect(
              alt.conflictingLimitations(activeLimitations),
              isEmpty,
              reason:
                  'Alternative ${alt.id} for ${exercise.id} conflicts with $activeLimitations',
            );
          }
        }
      }
    });

    test('previously all-conflicting exercises return 3 safe alternatives prioritizing owned equipment', () {
      const List<String> homeGear = <String>['mat', 'dumbbell', 'band'];

      for (final String kneeId in <String>[
        'db-reverse-lunge',
        'bulgarian-split-squat',
      ]) {
        final ExerciseEntry entry = ExerciseCatalog.byId(kneeId)!;
        final List<ExerciseEntry> alts = ExerciseCatalog.alternativesFor(
          entry,
          ownedEquipmentIds: homeGear,
          limitations: const <BodyLimitation>[BodyLimitation.knee],
        );
        expect(alts.length, 3);
        expect(
          alts.every(
            (ExerciseEntry alt) => alt.conflictingLimitations(
              const <BodyLimitation>[BodyLimitation.knee],
            ).isEmpty,
          ),
          isTrue,
        );
        expect(alts.first.isSupportedByEquipment(homeGear), isTrue);
      }

      for (final String shoulderId in <String>[
        'barbell-overhead-press',
        'seated-db-shoulder-press',
      ]) {
        final ExerciseEntry entry = ExerciseCatalog.byId(shoulderId)!;
        final List<ExerciseEntry> alts = ExerciseCatalog.alternativesFor(
          entry,
          ownedEquipmentIds: homeGear,
          limitations: const <BodyLimitation>[BodyLimitation.shoulder],
        );
        expect(alts.length, 3);
        expect(
          alts.every(
            (ExerciseEntry alt) => alt.conflictingLimitations(
              const <BodyLimitation>[BodyLimitation.shoulder],
            ).isEmpty,
          ),
          isTrue,
        );
        expect(alts.first.isSupportedByEquipment(homeGear), isTrue);
      }
    });

    testWidgets(
      'detail sheet hides conflicting tags for db-reverse-lunge and shows gentle empty state when no safe alternative exists',
      (WidgetTester tester) async {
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

        final ExerciseEntry lunge = ExerciseCatalog.byId('db-reverse-lunge')!;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) {
                  return FilledButton(
                    onPressed: () => showExerciseDetailSheet(
                      context,
                      exercise: lunge,
                      controller: controller,
                    ),
                    child: const Text('打开弓步蹲详情'),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('打开弓步蹲详情'));
        await tester.pumpAndSettle();

        expect(find.text('同肌群替代动作'), findsOneWidget);
        expect(find.textContaining('留意护关节'), findsNothing);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        const ExerciseEntry isolatedExercise = ExerciseEntry(
          id: 'isolated-knee-test',
          name: '测试受限动作',
          muscleGroupId: 'isolated-group-without-peers',
          primaryParts: <String>['quadriceps'],
          defaultSide: MuscleMapSide.front,
          requiredEquipmentIds: <String>[],
          difficulty: ExerciseDifficulty.beginner,
          exerciseType: ExerciseCategoryType.bodyweight,
          defaultReps: 10,
          unit: '次',
          avoidLimitations: <BodyLimitation>[BodyLimitation.knee],
          steps: <String>['步骤一', '步骤二', '步骤三'],
          commonMistakes: <String>['误区一', '误区二'],
          tip: '保持控制。',
          alternativeIds: <String>['db-reverse-lunge'],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) {
                  return FilledButton(
                    onPressed: () => showExerciseDetailSheet(
                      context,
                      exercise: isolatedExercise,
                      controller: controller,
                    ),
                    child: const Text('打开无替代详情'),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('打开无替代详情'));
        await tester.pumpAndSettle();

        expect(find.textContaining('当前肌群暂未找到完全避开你所选身体限制的替代动作'), findsOneWidget);
        expect(find.text('哑铃后撤弓步蹲'), findsNothing);
      },
    );
  });

  group('GIF overrides, approximate badge, and 3 explicit player states', () {
    test(
      'curated GIF overrides exist on disk and approximate flags are accurate',
      () {
        expect(resolvedExerciseGifSlugFor('glute-bridge-hold'), 'glute-bridge');
        expect(
          exerciseGifAssetPath('glute-bridge-hold'),
          'assets/exercises/glute-bridge.gif',
        );
        expect(
          resolvedExerciseGifSlugFor('band-chest-press'),
          'machine-chest-press',
        );
        expect(
          exerciseGifAssetPath('band-chest-press'),
          'assets/exercises/machine-chest-press.gif',
        );

        for (final MapEntry<String, String> entry
            in kExerciseGifSlugOverrides.entries) {
          final String path = '$kExerciseGifAssetDir/${entry.value}.gif';
          expect(
            File(path).existsSync(),
            isTrue,
            reason: 'Override GIF missing on disk for ${entry.key}: $path',
          );
        }

        for (final String approxId in <String>[
          'wall-angel',
          'db-pullover',
          'band-chest-press',
          'db-renegade-row',
          'glute-bridge-hold',
          'towel-isometric-curl',
          'triceps-floor-dip',
        ]) {
          expect(isApproximateExerciseGif(approxId), isTrue);
          expect(
            exerciseGifMatchTypeFor(approxId),
            ExerciseGifMatchType.approximate,
          );
        }

        expect(isApproximateExerciseGif('glute-bridge'), isFalse);
        expect(
          exerciseGifMatchTypeFor('glute-bridge'),
          ExerciseGifMatchType.exact,
        );
      },
    );

    testWidgets(
      'ExerciseGifPlayer shows approximate reference badge only for approximate exercises',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: const Scaffold(
              body: Column(
                children: <Widget>[
                  ExerciseGifPlayer(
                    exerciseId: 'wall-angel',
                    exerciseName: '靠墙天使展肩',
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text(kExerciseGifApproximateNotice), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: const Scaffold(
              body: ExerciseGifPlayer(
                exerciseId: 'db-pullover',
                exerciseName: '哑铃仰卧上拉',
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text(kExerciseGifApproximateNotice), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: const Scaffold(
              body: ExerciseGifPlayer(
                exerciseId: 'glute-bridge',
                exerciseName: '臀桥',
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text(kExerciseGifApproximateNotice), findsNothing);
      },
    );

    testWidgets(
      'ExerciseGifPlayer renders distinct copy for loading, error, and unavailable states',
      (WidgetTester tester) async {
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();

        // 1. Loading state (pending asset bundle)
        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: DefaultAssetBundle(
              bundle: _PendingAssetBundle(),
              child: const Scaffold(
                body: ExerciseGifPlayer(
                  exerciseId: 'glute-bridge',
                  exerciseName: '臀桥',
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text(kExerciseGifLoadingMessage), findsOneWidget);
        expect(find.text(kExerciseGifErrorMessage), findsNothing);
        expect(find.text(kExerciseGifEmptyMessage), findsNothing);

        // 2. Error state (failing asset bundle)
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: DefaultAssetBundle(
              bundle: _FailingAssetBundle(),
              child: const Scaffold(
                body: ExerciseGifPlayer(
                  exerciseId: 'frog-pump',
                  exerciseName: '蛙式臀桥',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(kExerciseGifErrorMessage), findsOneWidget);
        expect(find.text(kExerciseGifLoadingMessage), findsNothing);
        expect(find.text(kExerciseGifEmptyMessage), findsNothing);

        // 3. Unavailable state (unmapped exerciseId -> assetPath == null)
        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            home: const Scaffold(
              body: ExerciseGifPlayer(
                exerciseId: 'unmapped-custom-exercise',
                exerciseName: '自定义拉伸',
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text(kExerciseGifEmptyMessage), findsOneWidget);
        expect(find.text('动作演示 · 暂无示范'), findsOneWidget);
        expect(find.text('静帧定格'), findsNothing);
        expect(find.text(kExerciseGifLoadingMessage), findsNothing);
        expect(find.text(kExerciseGifErrorMessage), findsNothing);
      },
    );
  });

  group('Multi-keyword tokenized exercise search', () {
    test('supports forward, reverse, multi-space, Chinese separator, and cross-field queries', () {
      final List<ExerciseEntry> forward = ExerciseCatalog.filter(
        ownedEquipmentOnly: false,
        ownedEquipmentIds: const <String>[],
        query: '哑铃 臀',
      );
      final List<ExerciseEntry> reverse = ExerciseCatalog.filter(
        ownedEquipmentOnly: false,
        ownedEquipmentIds: const <String>[],
        query: '臀   哑铃',
      );
      final List<ExerciseEntry> chineseSep = ExerciseCatalog.filter(
        ownedEquipmentOnly: false,
        ownedEquipmentIds: const <String>[],
        query: '哑铃、臀',
      );

      expect(forward, isNotEmpty);
      expect(
        forward.map((ExerciseEntry e) => e.id).toSet(),
        containsAll(<String>['db-glute-bridge', 'db-romanian-deadlift']),
      );
      expect(
        reverse.map((ExerciseEntry e) => e.id).toSet(),
        equals(forward.map((ExerciseEntry e) => e.id).toSet()),
      );
      expect(
        chineseSep.map((ExerciseEntry e) => e.id).toSet(),
        equals(forward.map((ExerciseEntry e) => e.id).toSet()),
      );

      // Cross-field: exercise name + difficulty in either order
      final List<ExerciseEntry> beginnerSquats = ExerciseCatalog.filter(
        ownedEquipmentOnly: false,
        ownedEquipmentIds: const <String>[],
        query: '深蹲   入门',
      );
      final List<ExerciseEntry> beginnerSquatsReverse = ExerciseCatalog.filter(
        ownedEquipmentOnly: false,
        ownedEquipmentIds: const <String>[],
        query: '入门，深蹲',
      );
      expect(beginnerSquats, isNotEmpty);
      expect(
        beginnerSquats.every(
          (ExerciseEntry e) => e.difficulty == ExerciseDifficulty.beginner,
        ),
        isTrue,
      );
      expect(
        beginnerSquats.map((ExerciseEntry e) => e.id),
        containsAll(<String>['box-squat', 'bodyweight-squat']),
      );
      expect(
        beginnerSquatsReverse.map((ExerciseEntry e) => e.id).toSet(),
        equals(beginnerSquats.map((ExerciseEntry e) => e.id).toSet()),
      );

      // Separator-only query acts as empty query
      final List<ExerciseEntry> sepOnly = ExerciseCatalog.filter(
        ownedEquipmentOnly: false,
        ownedEquipmentIds: const <String>[],
        query: '  、 ， · ',
      );
      expect(sepOnly.length, ExerciseCatalog.all.length);

      // Impossible combination returns empty
      final List<ExerciseEntry> impossible = ExerciseCatalog.filter(
        ownedEquipmentOnly: false,
        ownedEquipmentIds: const <String>[],
        query: '哑铃 杠铃',
      );
      expect(impossible, isEmpty);
    });
  });
}
