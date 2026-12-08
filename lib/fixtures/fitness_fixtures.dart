/// Pure synthetic public-safe fixtures for 小主轻健身.
/// Never place real personal data, secrets, or internal URLs here.
class FitnessShellFixture {
  const FitnessShellFixture({
    required this.id,
    required this.nickname,
    required this.tagline,
    required this.dailyGoalMinutes,
    required this.initialReady,
  });

  final String id;
  final String nickname;
  final String tagline;
  final int dailyGoalMinutes;
  final bool initialReady;
}

const String defaultFitnessFixtureId = 'fitness-starter@1';

const Map<String, FitnessShellFixture> fitnessShellFixtures =
    <String, FitnessShellFixture>{
      'fitness-starter@1': FitnessShellFixture(
        id: 'fitness-starter@1',
        nickname: '小主体验官',
        tagline: '轻盈开启每日微运动',
        dailyGoalMinutes: 15,
        initialReady: false,
      ),
      'fitness-ready@1': FitnessShellFixture(
        id: 'fitness-ready@1',
        nickname: '轻健身新伙伴',
        tagline: '今天状态在线，随时开练',
        dailyGoalMinutes: 20,
        initialReady: true,
      ),
    };

FitnessShellFixture resolveFitnessFixture(String? fixtureId) {
  final String normalized = (fixtureId ?? '').trim();
  return fitnessShellFixtures[normalized] ??
      fitnessShellFixtures[defaultFitnessFixtureId]!;
}
