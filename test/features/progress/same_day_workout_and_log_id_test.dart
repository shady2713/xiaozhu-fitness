import 'package:flutter_test/flutter_test.dart';
import 'package:xiaozhu_fitness/app/shell_controller.dart';
import 'package:xiaozhu_fitness/features/plan/weekly_plan_state.dart';
import 'package:xiaozhu_fitness/features/progress/progress_models.dart';
import 'package:xiaozhu_fitness/fixtures/fitness_fixtures.dart';
import 'package:xiaozhu_fitness/shared/models/fitness_models.dart';
import 'package:xiaozhu_fitness/shared/storage/local_storage.dart';

void main() {
  test('completeWorkout merges trained exercises across same-day repeat workouts and preserves muscle heat state', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController shell = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    // First workout today: glutes
    shell.completeWorkout(
      dayIndex: kTodayDayIndex,
      sessionTitle: '臀部唤醒',
      durationMinutes: 15,
      completedSets: 3,
      exerciseIds: const <String>['glute-bridge'],
      records: const <String, ExerciseLastRecord>{},
    );

    // Second workout same day: upper back (different exercise)
    shell.completeWorkout(
      dayIndex: kTodayDayIndex,
      sessionTitle: '晚间补练上背',
      durationMinutes: 12,
      completedSets: 3,
      exerciseIds: const <String>['db-row'],
      records: const <String, ExerciseLastRecord>{},
    );

    final List<String> todayTrained = shell.trainedExerciseIdsForDay(
      kTodayDayIndex,
    );
    expect(todayTrained, containsAll(<String>['glute-bridge', 'db-row']));

    final MuscleHeatState heat = computeMuscleHeatState(shell);
    expect(heat.recoverParts, containsAll(<String>['gluteal', 'upper-back']));
    expect(heat.recoverGroups, containsAll(<String>['臀', '背']));

    // Persisted reload keeps merged same-day exercises
    final ShellController reloaded = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );
    expect(
      reloaded.trainedExerciseIdsForDay(kTodayDayIndex),
      containsAll(<String>['glute-bridge', 'db-row']),
    );
    final MuscleHeatState reloadedHeat = computeMuscleHeatState(reloaded);
    expect(
      reloadedHeat.recoverParts,
      containsAll(<String>['gluteal', 'upper-back']),
    );

    shell.dispose();
    reloaded.dispose();
  });

  test('completeWorkout generates globally unique WorkoutLog IDs before and after 20-log cap and across reloads', () {
    final MemoryKeyValueStorage storage = MemoryKeyValueStorage();
    final ShellController shell = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );

    final Set<String> generatedIds = <String>{};
    for (int i = 0; i < 25; i += 1) {
      final WorkoutLog log = shell.completeWorkout(
        dayIndex: kTodayDayIndex,
        sessionTitle: '训练 #$i',
        durationMinutes: 15,
        completedSets: 3,
        exerciseIds: const <String>['glute-bridge'],
        records: const <String, ExerciseLastRecord>{},
      );
      expect(
        generatedIds.add(log.id),
        isTrue,
        reason: 'Duplicate WorkoutLog id generated at iteration $i: ${log.id}',
      );
    }

    expect(shell.workoutLogs.length, 20);
    expect(shell.workoutLogs.map((WorkoutLog l) => l.id).toSet().length, 20);

    // Reload from persisted storage and create 5 more logs -> IDs remain unique
    final ShellController reloaded = ShellController(
      fixture: resolveFitnessFixture('fitness-starter@1'),
      storage: storage,
      usePersistedState: true,
    );
    for (int i = 25; i < 30; i += 1) {
      final WorkoutLog log = reloaded.completeWorkout(
        dayIndex: kTodayDayIndex,
        sessionTitle: '训练 #$i',
        durationMinutes: 15,
        completedSets: 3,
        exerciseIds: const <String>['db-row'],
        records: const <String, ExerciseLastRecord>{},
      );
      expect(
        generatedIds.add(log.id),
        isTrue,
        reason:
            'Duplicate WorkoutLog id after reload at iteration $i: ${log.id}',
      );
    }
    expect(generatedIds.length, 30);
    expect(reloaded.workoutLogs.map((WorkoutLog l) => l.id).toSet().length, 20);

    shell.dispose();
    reloaded.dispose();
  });
}
