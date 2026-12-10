import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/features/progress/progress_models.dart';
import 'package:xiaozhu_fitness/features/progress/weight_trend_chart.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('ShellController deduplicates same-day weight logs and retains a 28-day sorted window', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    // Fixture sampleWeights already ends on 2026-12-09 (6 unique dates)
    expect(controller.weightHistory.length, 6);
    expect(controller.weightHistory.last.dateIso, '2026-12-09');
    expect(controller.weightHistory.last.weightKg, 54.2);

    // Logging twice on the same date updates in place without creating duplicates
    expect(controller.addWeightEntry(54.0), isTrue);
    expect(controller.weightHistory.length, 6);
    expect(controller.weightHistory.last.weightKg, 54.0);

    expect(controller.addWeightEntry(53.7), isTrue);
    expect(controller.weightHistory.length, 6);
    expect(controller.weightHistory.last.weightKg, 53.7);
    expect(controller.profile.weightKg, 53.7);

    // Logging 30 distinct daily entries retains the most recent 28 days (4-week window)
    for (int i = 0; i < 30; i += 1) {
      final DateTime day = DateTime(2026, 12, 10 + i);
      final String iso =
          '${day.year.toString().padLeft(4, '0')}-'
          '${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}';
      expect(controller.addWeightEntry(55.0 - i * 0.05, dateIso: iso), isTrue);
    }

    expect(controller.weightHistory.length, kWeightHistoryMaxDays);
    expect(controller.weightHistory.length, 28);
    for (int i = 1; i < controller.weightHistory.length; i += 1) {
      expect(
        controller.weightHistory[i - 1].dateIso.compareTo(
          controller.weightHistory[i].dateIso,
        ),
        lessThan(0),
      );
    }

    final WeightTrendSummary trend = computeWeightTrend(
      controller.weightHistory,
    );
    expect(trend.recordDays, 28);
    expect(trend.windowLabel, contains('2–4 周'));
    expect(trend.windowLabel, contains('28 天'));
    expect(trend.deltaKg, lessThan(-0.5));

    controller.dispose();
  });

  testWidgets(
    'WeightTrendChart displays 2-4 week window caption and deduplicated day count',
    (WidgetTester tester) async {
      final List<WeightEntry> entries = <WeightEntry>[
        const WeightEntry(dateIso: '2026-11-20', weightKg: 55.6),
        const WeightEntry(dateIso: '2026-12-09', weightKg: 54.2),
        const WeightEntry(dateIso: '2026-12-09', weightKg: 53.9),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: WeightTrendChart(entries: entries)),
        ),
      );

      expect(find.textContaining('近 2–4 周窗口（最多 28 天）'), findsOneWidget);
      expect(find.textContaining('已记 2 天'), findsOneWidget);
      expect(find.textContaining('11/20–12/9'), findsOneWidget);
    },
  );
}
