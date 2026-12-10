import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/app_theme.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('light and dark themes expose v1 design tokens and extensions', () {
    final ThemeData light = buildXiaozhuTheme();
    final ThemeData dark = buildXiaozhuDarkTheme();

    expect(light.colorScheme.surface, const Color(0xFFFBF8F3));
    expect(light.colorScheme.primary, const Color(0xFFA8462A));
    expect(light.colorScheme.primaryContainer, const Color(0xFFF08A63));
    expect(light.colorScheme.secondaryContainer, const Color(0xFFF2BE72));

    expect(dark.colorScheme.surface, const Color(0xFF1A1411));
    expect(dark.colorScheme.primary, const Color(0xFFFFB296));
    expect(dark.colorScheme.onSurface, const Color(0xFFF7EEE7));
    expect(light.textTheme.bodyMedium?.fontFamily, kXiaozhuFontFamily);
    expect(light.textTheme.headlineLarge?.fontFamily, kXiaozhuFontFamily);
    expect(dark.textTheme.bodyMedium?.fontFamily, kXiaozhuFontFamily);
    expect(dark.textTheme.headlineLarge?.fontFamily, kXiaozhuFontFamily);

    final XzColors? lightExt = light.extension<XzColors>();
    final XzColors? darkExt = dark.extension<XzColors>();
    expect(lightExt, isNotNull);
    expect(darkExt, isNotNull);
    expect(lightExt!.card, const Color(0xFFFFFFFF));
    expect(darkExt!.card, const Color(0xFF241C18));

    final XzColors lerpedColors = lightExt.lerp(darkExt, 0.5);
    expect(lerpedColors.card, isNot(lightExt.card));

    final XzShadows? lightShadows = light.extension<XzShadows>();
    final XzShadows? darkShadows = dark.extension<XzShadows>();
    expect(lightShadows, isNotNull);
    expect(darkShadows, isNotNull);
    expect(lightShadows!.lerp(darkShadows, 0.5).level1, isNotEmpty);
  });

  test(
    'MemoryKeyValueStorage reads/writes strings, JSON, and handles bad JSON',
    () async {
      final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
      await storage.setString('k1', 'hello');
      expect(storage.getString('k1'), 'hello');

      await storage.setJson('profile', <String, dynamic>{'nickname': '小满'});
      expect(storage.getJson('profile')?['nickname'], '小满');

      await storage.setString('broken', '{not-json');
      expect(storage.getJson('broken'), isNull);

      await storage.remove('k1');
      expect(storage.getString('k1'), isNull);
    },
  );

  test('ShellController persists dark mode, rest sound, and profile JSON', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    expect(controller.isDarkMode, isFalse);
    expect(controller.restSoundEnabled, isTrue);

    controller.toggleDarkMode(true);
    controller.toggleRestSound(false);
    controller.updateProfileCard(nickname: '晨光小满', signature: '每日轻运动');
    controller.selectPresetAvatar('kitty');

    final ShellController restored = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    expect(restored.isDarkMode, isTrue);
    expect(restored.restSoundEnabled, isFalse);
    expect(restored.profile.nickname, '晨光小满');
    expect(restored.profile.signature, '每日轻运动');
    expect(restored.profile.avatar.presetId, 'kitty');
  });

  testWidgets('switches across 4 tabs and centered AI coach dock button', (
    WidgetTester tester,
  ) async {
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

    expect(find.text('小主轻健身'), findsOneWidget);

    await tester.tap(find.text('蜕变'));
    await tester.pumpAndSettle();
    expect(find.text('里程碑徽章'), findsOneWidget);

    await tester.tap(find.text('动作'));
    await tester.pumpAndSettle();
    expect(find.text('动作库'), findsOneWidget);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('深色外观模式'), findsOneWidget);

    await tester.tap(find.text('AI私教'));
    await tester.pumpAndSettle();
    expect(find.text('AI 私教'), findsOneWidget);

    await tester.tap(find.text('今日'));
    await tester.pumpAndSettle();
    expect(find.text('小主轻健身'), findsOneWidget);
  });
}
