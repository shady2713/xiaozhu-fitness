import 'package:flutter_test/flutter_test.dart';
import 'package:xiaozhu_fitness/app/xiaozhu_app.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  testWidgets('renders starter shell and toggles readiness state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      XiaozhuFitnessApp(
        storage: MemoryKeyValueStorage(),
        fixtureId: 'fitness-starter@1',
        usePersistedState: false,
      ),
    );

    expect(find.text('小主轻健身'), findsOneWidget);
    expect(find.text('你好，小主体验官'), findsOneWidget);
    expect(find.text('每日轻目标 15 分钟'), findsOneWidget);
    expect(find.text('当前状态：待热身启动'), findsOneWidget);

    await tester.tap(find.text('标记今日已就绪'));
    await tester.pump();

    expect(find.text('当前状态：今日已就绪'), findsOneWidget);
    expect(find.text('重置今日状态'), findsOneWidget);
  });

  testWidgets('loads fitness-ready@1 synthetic fixture state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      XiaozhuFitnessApp(
        storage: MemoryKeyValueStorage(),
        fixtureId: 'fitness-ready@1',
        usePersistedState: false,
      ),
    );

    expect(find.text('你好，轻健身新伙伴'), findsOneWidget);
    expect(find.text('每日轻目标 20 分钟'), findsOneWidget);
    expect(find.text('当前状态：今日已就绪'), findsOneWidget);
  });
}
