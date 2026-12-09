import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';
import 'package:xiaozhu_fitness/shared/widgets/muscle_map/muscle_map.dart';

void main() {
  testWidgets(
    'Exercises tab renders upgraded 322dp anatomy stage with MIT silhouette and switches views cleanly',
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

      final SemanticsHandle semanticsHandle = tester.ensureSemantics();
      try {
        await tester.tap(find.text('动作'));
        await tester.pumpAndSettle();

        final Finder mapFinder = find.byType(MuscleMap).first;
        expect(mapFinder, findsOneWidget);
        final Rect mapRect = tester.getRect(mapFinder);
        expect(mapRect.height, greaterThanOrEqualTo(280));
        expect(mapRect.height, lessThanOrEqualTo(336));

        await tester.tap(find.text('男'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('背').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('背').last);
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(
            RegExp('男性背面肌群图.*已选：背.*${MuscleMap.silhouetteSemanticsMarker}'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('女'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('正'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('胸').first);
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(
            RegExp('女性正面肌群图.*已选：胸.*${MuscleMap.silhouetteSemanticsMarker}'),
          ),
          findsOneWidget,
        );
      } finally {
        semanticsHandle.dispose();
      }
    },
  );
}
