import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/app_theme.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/widgets/muscle_map/muscle_map.dart';

void main() {
  test(
    'all four anatomical models match design viewBoxes and cache parsed paths',
    () {
      expect(
        MuscleMapPathCache.modelFor(
          BodyGender.male,
          MuscleMapSide.front,
        ).viewBox.rect,
        const Rect.fromLTWH(0, 95, 727, 1280),
      );
      expect(
        MuscleMapPathCache.modelFor(
          BodyGender.male,
          MuscleMapSide.back,
        ).viewBox.rect,
        const Rect.fromLTWH(718, 95, 727, 1280),
      );
      expect(
        MuscleMapPathCache.modelFor(
          BodyGender.female,
          MuscleMapSide.front,
        ).viewBox.rect,
        const Rect.fromLTWH(0, 0, 650, 1450),
      );
      expect(
        MuscleMapPathCache.modelFor(
          BodyGender.female,
          MuscleMapSide.back,
        ).viewBox.rect,
        const Rect.fromLTWH(823, 0, 650, 1450),
      );

      for (final BodyGender gender in BodyGender.values) {
        for (final MuscleMapSide side in MuscleMapSide.values) {
          final Map<String, List<Path>> first = MuscleMapPathCache.pathsFor(
            gender,
            side,
          );
          final Map<String, List<Path>> second = MuscleMapPathCache.pathsFor(
            gender,
            side,
          );
          expect(identical(first, second), isTrue);
          expect(first, isNotEmpty);
          for (final List<Path> paths in first.values) {
            expect(paths, isNotEmpty);
          }
        }
      }
    },
  );

  test('coordinate transform round-trips and hit-tests clickable parts while ignoring inert parts', () {
    const Size canvasSize = Size(160, 280);

    for (final BodyGender gender in BodyGender.values) {
      final Offset? chestPoint = MuscleMapPathCache.findHitPointInCanvas(
        gender: gender,
        side: MuscleMapSide.front,
        canvasSize: canvasSize,
        part: 'chest',
      );
      expect(chestPoint, isNotNull);
      expect(
        MuscleMapPathCache.hitTestGroup(
          gender: gender,
          side: MuscleMapSide.front,
          canvasSize: canvasSize,
          localPosition: chestPoint!,
        ),
        'chest',
      );

      final Offset? glutePoint = MuscleMapPathCache.findHitPointInCanvas(
        gender: gender,
        side: MuscleMapSide.back,
        canvasSize: canvasSize,
        part: 'gluteal',
      );
      expect(glutePoint, isNotNull);
      expect(
        MuscleMapPathCache.hitTestGroup(
          gender: gender,
          side: MuscleMapSide.back,
          canvasSize: canvasSize,
          localPosition: glutePoint!,
        ),
        'glutes',
      );

      final Offset? headPoint = MuscleMapPathCache.findHitPointInCanvas(
        gender: gender,
        side: MuscleMapSide.front,
        canvasSize: canvasSize,
        part: 'head',
      );
      expect(headPoint, isNotNull);
      expect(
        MuscleMapPathCache.hitTestGroup(
          gender: gender,
          side: MuscleMapSide.front,
          canvasSize: canvasSize,
          localPosition: headPoint!,
        ),
        isNull,
      );
    }

    final MuscleMapModelData maleFront = MuscleMapPathCache.modelFor(
      BodyGender.male,
      MuscleMapSide.front,
    );
    final MuscleMapTransform transform = MuscleMapTransform.fit(
      maleFront.viewBox,
      canvasSize,
    );
    const Offset sample = Offset(360, 420);
    final Offset roundTripped = transform.toViewBox(transform.toCanvas(sample));
    expect(roundTripped.dx, closeTo(sample.dx, 0.001));
    expect(roundTripped.dy, closeTo(sample.dy, 0.001));
  });

  testWidgets(
    'MuscleMap renders all modes and invokes onGroupTap on direct path tap',
    (WidgetTester tester) async {
      String? tappedGroup;
      String? tappedPart;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildXiaozhuTheme(),
          darkTheme: buildXiaozhuDarkTheme(),
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SizedBox(
                  height: 240,
                  child: MuscleMap(
                    key: const ValueKey<String>('interactive-map'),
                    gender: BodyGender.female,
                    side: MuscleMapSide.front,
                    mode: MuscleMapMode.interactive,
                    hotParts: const <String>{'chest'},
                    recoverParts: const <String>{'abs'},
                    selectedGroupId: 'chest',
                    onGroupTap: (String group) => tappedGroup = group,
                    onPartTap: (String part) => tappedPart = part,
                    semanticsId: 'test-muscle-map',
                  ),
                ),
                const SizedBox(
                  height: 60,
                  child: MuscleMap(
                    gender: BodyGender.male,
                    side: MuscleMapSide.back,
                    mode: MuscleMapMode.thumbnail,
                    hotParts: <String>{'gluteal'},
                  ),
                ),
                const SizedBox(
                  height: 120,
                  child: MuscleMap(
                    gender: BodyGender.female,
                    side: MuscleMapSide.front,
                    mode: MuscleMapMode.hero,
                    hotParts: <String>{'quadriceps'},
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final Finder mapFinder = find.byKey(
        const ValueKey<String>('interactive-map'),
      );
      final Rect mapRect = tester.getRect(mapFinder);
      final Offset? chestLocal = MuscleMapPathCache.findHitPointInCanvas(
        gender: BodyGender.female,
        side: MuscleMapSide.front,
        canvasSize: mapRect.size,
        part: 'chest',
      );
      expect(chestLocal, isNotNull);

      await tester.tapAt(mapRect.topLeft + chestLocal!);
      await tester.pump();

      expect(tappedPart, 'chest');
      expect(tappedGroup, 'chest');
    },
  );
}
