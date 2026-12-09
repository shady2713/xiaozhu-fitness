import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/app_theme.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/widgets/muscle_map/muscle_map.dart';

void main() {
  test('all four MIT continuous silhouettes parse, cache by identity, and overlap model viewBoxes', () {
    for (final BodyGender gender in BodyGender.values) {
      for (final MuscleMapSide side in MuscleMapSide.values) {
        final Path first = MuscleMapPathCache.silhouetteFor(gender, side);
        final Path second = MuscleMapPathCache.silhouetteFor(gender, side);
        expect(identical(first, second), isTrue);

        final Rect bounds = first.getBounds();
        expect(bounds.isEmpty, isFalse);
        expect(bounds.width, greaterThan(400));
        expect(bounds.height, greaterThan(1000));

        final MuscleMapViewBox viewBox = MuscleMapPathCache.modelFor(
          gender,
          side,
        ).viewBox;
        expect(bounds.overlaps(viewBox.rect), isTrue);
      }
    }
  });

  test('XzColors exposes distinct light/dark silhouette and coral highlight tokens without black selection', () {
    expect(XzColors.light.muscleSelect, isNot(const Color(0xFF2B231E)));
    expect(
      XzColors.light.muscleSilhouetteFill,
      isNot(XzColors.dark.muscleSilhouetteFill),
    );
    expect(
      XzColors.light.muscleSilhouetteStroke,
      isNot(XzColors.dark.muscleSilhouetteStroke),
    );
    expect(XzColors.light.muscleHotLight, isNot(XzColors.light.muscleHot));
    expect(XzColors.dark.muscleHotLight, isNot(XzColors.dark.muscleHot));

    final XzColors mid = XzColors.light.lerp(XzColors.dark, 0.5);
    expect(
      mid.muscleSilhouetteFill,
      isNot(XzColors.light.muscleSilhouetteFill),
    );
    expect(mid.muscleGlow, isNot(XzColors.dark.muscleGlow));
  });

  testWidgets(
    'MuscleMap renders 3-layer sculpted silhouette across light/dark themes and exposes MIT silhouette semantics marker',
    (WidgetTester tester) async {
      for (final ThemeMode themeMode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildXiaozhuTheme(),
            darkTheme: buildXiaozhuDarkTheme(),
            themeMode: themeMode,
            home: Scaffold(
              body: Row(
                children: const <Widget>[
                  SizedBox(
                    height: 220,
                    child: MuscleMap(
                      gender: BodyGender.male,
                      side: MuscleMapSide.back,
                      mode: MuscleMapMode.interactive,
                      hotParts: <String>{
                        'upper-back',
                        'trapezius',
                        'lower-back',
                      },
                      recoverParts: <String>{'gluteal'},
                      selectedGroupId: 'back',
                      semanticsId: 'test-male-back',
                    ),
                  ),
                  SizedBox(
                    height: 220,
                    child: MuscleMap(
                      gender: BodyGender.female,
                      side: MuscleMapSide.front,
                      mode: MuscleMapMode.regular,
                      hotParts: <String>{'chest'},
                      recoverParts: <String>{'abs'},
                      semanticsId: 'test-female-front',
                      semanticsLabel: '正面肌群热力图，已激活：胸，恢复中：核心',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        final SemanticsHandle handle = tester.ensureSemantics();
        try {
          final Finder maleSemantics = find.bySemanticsLabel(
            RegExp('男性背面肌群图.*已选：背.*${MuscleMap.silhouetteSemanticsMarker}'),
          );
          expect(maleSemantics, findsOneWidget);

          final Finder femaleSemantics = find.bySemanticsLabel(
            RegExp('正面肌群热力图.*${MuscleMap.silhouetteSemanticsMarker}'),
          );
          expect(femaleSemantics, findsOneWidget);
        } finally {
          handle.dispose();
        }
      }
    },
  );
}
