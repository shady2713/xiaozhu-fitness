import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

// 1x1 transparent PNG bytes for testing custom local avatar upload.
final Uint8List _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  test(
    'UserProfile calculates BMI, validates bounds, and round-trips JSON',
    () {
      expect(
        UserProfile.calculateBmi(heightCm: 170, weightKg: 65),
        closeTo(22.49, 0.05),
      );
      expect(UserProfile.classifyBmi(17.5), '偏轻');
      expect(UserProfile.classifyBmi(22.5), '健康范围');
      expect(UserProfile.classifyBmi(25.5), '略高');
      expect(UserProfile.classifyBmi(29.0), '偏高');

      expect(
        UserProfile.validateBodyMetrics(heightCm: 90, weightKg: 55, age: 25),
        isNotNull,
      );
      expect(
        UserProfile.validateBodyMetrics(heightCm: 170, weightKg: 20, age: 25),
        isNotNull,
      );
      expect(
        UserProfile.validateBodyMetrics(heightCm: 170, weightKg: 60, age: 10),
        isNotNull,
      );
      expect(
        UserProfile.validateBodyMetrics(heightCm: 170, weightKg: 60, age: 28),
        isNull,
      );

      final UserProfile starter = resolveFitnessFixture('fitness-starter@1')
          .initialProfile;
      final UserProfile decoded = UserProfile.fromJson(
        starter.toJson(),
        fallback: starter,
      );
      expect(decoded.nickname, starter.nickname);
      expect(decoded.heightCm, starter.heightCm);
      expect(decoded.limitations, starter.limitations);
      expect(decoded.equipmentIds, starter.equipmentIds);
      expect(
        TrainingScene.inferFromEquipment(const <String>[
          'mat',
          'dumbbell',
          'band',
        ]),
        TrainingScene.home,
      );
    },
  );

  testWidgets(
    'completes 4-step onboarding and reflects BMI, knee guard, and gear in Profile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
      await tester.pumpWidget(
        XiaozhuFitnessApp(
          storage: storage,
          fixtureId: 'fitness-onboarding@1',
          usePersistedState: false,
        ),
      );

      expect(find.text('先认识一下你'), findsOneWidget);

      final Finder textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '170');
      await tester.enterText(textFields.at(1), '65');
      await tester.pump();

      expect(find.text('22.5'), findsOneWidget);
      expect(find.text('健康范围'), findsOneWidget);

      await tester.tap(find.text('继续'));
      await tester.pumpAndSettle();
      expect(find.text('想往哪个方向走'), findsOneWidget);

      await tester.tap(find.text('轻松减脂'));
      await tester.pump();
      await tester.tap(find.text('温和'));
      await tester.pump();
      await tester.tap(find.text('继续'));
      await tester.pumpAndSettle();

      expect(find.text('哪里需要被照顾'), findsOneWidget);
      await tester.tap(find.text('膝关节'));
      await tester.pump();
      await tester.tap(find.text('继续'));
      await tester.pumpAndSettle();

      expect(find.text('在哪儿练，手边有什么'), findsOneWidget);
      await tester.tap(find.text('居家角落'));
      await tester.pump();
      await tester.tap(find.text('完成建档'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();

      expect(find.text('170'), findsOneWidget);
      expect(find.text('65.0'), findsOneWidget);
      expect(find.text('22.5'), findsOneWidget);
      expect(find.text('膝关节'), findsOneWidget);
      expect(find.text('3 件'), findsOneWidget);
      expect(
        storage.getJson(
          'profile.v1.fitness-onboarding@1',
        )?['onboardingCompleted'],
        isTrue,
      );
    },
  );

  testWidgets(
    'edits avatar, uploads custom photo, updates nickname, and toggles dark theme',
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
          pickAvatarBytes: () async => _samplePngBytes,
        ),
      );

      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.photo_camera_outlined));
      await tester.pumpAndSettle();
      expect(find.text('头像与名片'), findsOneWidget);

      // Upload local photo via injected picker callback
      await tester.tap(find.text('本地相册上传'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsWidgets);

      // Switch back to a vector preset avatar
      await tester.tap(find.bySemanticsLabel('奶油猫头像'));
      await tester.pumpAndSettle();

      final Finder sheetInputs = find.byType(TextField);
      await tester.enterText(sheetInputs.at(0), '晨光小满');
      await tester.enterText(sheetInputs.at(1), '今天也要开心动起来');
      await tester.tap(find.text('保存名片'));
      await tester.pumpAndSettle();

      expect(find.text('晨光小满'), findsOneWidget);
      expect(find.text('今天也要开心动起来'), findsOneWidget);

      final Finder darkSwitch = find.byType(Switch).first;
      await tester.ensureVisible(darkSwitch);
      await tester.tap(darkSwitch);
      await tester.pumpAndSettle();

      expect(find.text('当前：深色暖可可'), findsOneWidget);
      final BuildContext scaffoldContext = tester.element(
        find.byType(Scaffold),
      );
      expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
      expect(
        Theme.of(scaffoldContext).colorScheme.surface,
        const Color(0xFF1A1411),
      );
    },
  );
}
