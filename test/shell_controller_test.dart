import 'package:flutter_test/flutter_test.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('resolveFitnessFixture returns default fixture for unknown id', () {
    final FitnessShellFixture fallback = resolveFitnessFixture('unknown-id');
    expect(fallback.id, defaultFitnessFixtureId);
    expect(fallback.nickname, '小主体验官');
  });

  test('ShellController toggles readiness and persists state', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController controller = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: false,
    );

    expect(controller.isReady, isFalse);

    int notifyCount = 0;
    controller.addListener(() {
      notifyCount += 1;
    });

    controller.toggleReadiness();
    expect(controller.isReady, isTrue);
    expect(notifyCount, 1);
    expect(storage.getBool('shell.ready.fitness-starter@1'), isTrue);

    final ShellController restored = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );
    expect(restored.isReady, isTrue);
  });
}
