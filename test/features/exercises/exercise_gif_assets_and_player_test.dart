import 'dart:convert';
import 'dart:io';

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
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('kExerciseGifSlugById covers all 168 catalog exercises and matches mapping.json and bundled GIF files', () {
    final List<ExerciseEntry> all = ExerciseCatalog.all;
    expect(all.length, 168);
    expect(kExerciseGifSlugById.length, all.length);

    final File mappingFile = File('assets/exercises/mapping.json');
    expect(mappingFile.existsSync(), isTrue);
    final Map<String, dynamic> rawMapping =
        jsonDecode(mappingFile.readAsStringSync()) as Map<String, dynamic>;
    expect(rawMapping.length, all.length);

    final RegExp validAssetPattern = RegExp(
      r'^assets/exercises/[a-z0-9-]+\.gif$',
    );

    for (final ExerciseEntry entry in all) {
      final String? slug = exerciseGifSlugFor(entry.id);
      expect(slug, isNotNull, reason: 'Missing GIF slug for ${entry.id}');
      expect(slug, rawMapping[entry.id]);

      final String? path = exerciseGifAssetPath(entry.id);
      expect(path, isNotNull, reason: 'Missing GIF path for ${entry.id}');
      expect(
        validAssetPattern.hasMatch(path!),
        isTrue,
        reason: 'Invalid GIF asset path $path for ${entry.id}',
      );
      expect(
        File(path).existsSync(),
        isTrue,
        reason: 'Bundled GIF file missing on disk: $path',
      );
    }

    expect(exerciseGifSlugFor('non-existent-exercise'), isNull);
    expect(exerciseGifAssetPath('non-existent-exercise'), isNull);
  });

  testWidgets(
    'ExerciseGifPlayer applies light/dark theme tinting and toggles pause/play via TickerMode',
    (WidgetTester tester) async {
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

      expect(find.text('动作演示 · 播放中'), findsOneWidget);
      expect(find.text('暂停'), findsOneWidget);
      expect(find.text(kExerciseGifAttribution), findsOneWidget);

      final Image lightImage = tester.widget<Image>(find.byType(Image));
      expect(lightImage.color, kExerciseGifLightInk);
      expect(
        (lightImage.image as AssetImage).assetName,
        'assets/exercises/glute-bridge.gif',
      );

      final TickerMode playingTicker = tester.widget<TickerMode>(
        find
            .ancestor(of: find.byType(Image), matching: find.byType(TickerMode))
            .first,
      );
      expect(playingTicker.enabled, isTrue);

      // Pause playback -> freezes via TickerMode(enabled: false)
      await tester.tap(find.text('暂停'));
      await tester.pump();

      expect(find.text('动作演示 · 已暂停'), findsOneWidget);
      expect(find.text('播放'), findsOneWidget);
      expect(find.text('静帧定格'), findsOneWidget);

      final TickerMode pausedTicker = tester.widget<TickerMode>(
        find
            .ancestor(of: find.byType(Image), matching: find.byType(TickerMode))
            .first,
      );
      expect(pausedTicker.enabled, isFalse);

      // Resume playback
      await tester.tap(find.text('播放'));
      await tester.pump();
      expect(find.text('动作演示 · 播放中'), findsOneWidget);

      // Dark theme tint check
      await tester.pumpWidget(
        MaterialApp(
          theme: buildXiaozhuDarkTheme(),
          home: const Scaffold(
            body: ExerciseGifPlayer(
              exerciseId: 'frog-pump',
              exerciseName: '蛙式臀桥',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Image darkImage = tester.widget<Image>(find.byType(Image));
      expect(darkImage.color, kExerciseGifDarkInk);
      expect(
        (darkImage.image as AssetImage).assetName,
        'assets/exercises/frog-pump.gif',
      );
    },
  );

  testWidgets(
    'ExerciseGifPlayer respects MediaQuery.disableAnimationsOf(context)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: buildXiaozhuTheme(),
            home: const Scaffold(
              body: ExerciseGifPlayer(
                exerciseId: 'glute-bridge',
                exerciseName: '臀桥',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('动作演示 · 已定格（系统减弱动态）'), findsOneWidget);
      expect(find.text('静帧定格'), findsOneWidget);

      final TickerMode ticker = tester.widget<TickerMode>(
        find
            .ancestor(of: find.byType(Image), matching: find.byType(TickerMode))
            .first,
      );
      expect(ticker.enabled, isFalse);
    },
  );

  testWidgets(
    'Exercise detail sheet shows GIF player and updates GIF when switching alternative',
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

      final ExerciseEntry gluteBridge = ExerciseCatalog.byId('glute-bridge')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildXiaozhuTheme(),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return FilledButton(
                  onPressed: () => showExerciseDetailSheet(
                    context,
                    exercise: gluteBridge,
                    controller: controller,
                  ),
                  child: const Text('打开动作详情'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('打开动作详情'));
      await tester.pumpAndSettle();

      expect(find.byType(ExerciseGifPlayer), findsOneWidget);
      final Image initialImage = tester.widget<Image>(find.byType(Image));
      expect(
        (initialImage.image as AssetImage).assetName,
        'assets/exercises/glute-bridge.gif',
      );

      // Pause and resume inside sheet
      await tester.tap(find.text('暂停'));
      await tester.pump();
      expect(find.text('动作演示 · 已暂停'), findsOneWidget);

      await tester.tap(find.text('播放'));
      await tester.pump();
      expect(find.text('动作演示 · 播放中'), findsOneWidget);

      // Switch to alternative exercise -> GIF asset updates
      final Finder frogPumpAlt = find.text('蛙式臀桥');
      await tester.ensureVisible(frogPumpAlt);
      await tester.tap(frogPumpAlt);
      await tester.pumpAndSettle();

      final Image updatedImage = tester.widget<Image>(find.byType(Image));
      expect(
        (updatedImage.image as AssetImage).assetName,
        'assets/exercises/frog-pump.gif',
      );
    },
  );
}
