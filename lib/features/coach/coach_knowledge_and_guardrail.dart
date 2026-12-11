import 'package:flutter/foundation.dart';

import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';

enum GuardrailVerdict { inDomain, offTopic, medicalRedFlag, extremeWeightLoss }

@immutable
class GuardrailResult {
  const GuardrailResult({
    required this.verdict,
    this.paragraphs = const <String>[],
    this.sourceLabel,
  });

  final GuardrailVerdict verdict;
  final List<String> paragraphs;
  final String? sourceLabel;

  bool get isBlocked => verdict != GuardrailVerdict.inDomain;
}

@immutable
class KnowledgeEntry {
  const KnowledgeEntry({
    required this.id,
    required this.category,
    required this.title,
    required this.keywords,
    required this.buildParagraphs,
    required this.buildBullets,
    this.relatedLimitations = const <BodyLimitation>[],
    this.relatedGoals = const <FitnessGoal>[],
  });

  final String id;
  final String category;
  final String title;
  final List<String> keywords;
  final List<String> Function(UserProfile profile, String? recentFeeling)
  buildParagraphs;
  final List<String> Function(UserProfile profile, String? recentFeeling)
  buildBullets;
  final List<BodyLimitation> relatedLimitations;
  final List<FitnessGoal> relatedGoals;

  String get sourceCitation => '本地知识库 · $category $id「$title」· 仅供参考';
}

@immutable
class KnowledgeRetrievalHit {
  const KnowledgeRetrievalHit({
    required this.entry,
    required this.score,
    required this.paragraphs,
    required this.bullets,
  });

  final KnowledgeEntry entry;
  final int score;
  final List<String> paragraphs;
  final List<String> bullets;

  String get sourceCitation => entry.sourceCitation;
}

abstract final class CoachKnowledgeBase {
  static final List<KnowledgeEntry> entries = <KnowledgeEntry>[
    KnowledgeEntry(
      id: 'N-01',
      category: '营养',
      title: '蛋白质补充与分配',
      keywords: <String>['蛋白', '练后吃', '练后怎么', '吃什么', '补剂', '蛋白粉', '增肌吃', '饮食'],
      relatedGoals: <FitnessGoal>[FitnessGoal.strength, FitnessGoal.tone],
      buildParagraphs: (UserProfile p, String? _) {
        final double lowFactor = p.goal == FitnessGoal.strength
            ? 1.6
            : p.goal == FitnessGoal.fatloss
            ? 1.4
            : 1.2;
        final double highFactor = p.goal == FitnessGoal.strength
            ? 2.0
            : p.goal == FitnessGoal.fatloss
            ? 1.8
            : 1.6;
        final int lowGrams = (p.weightKg * lowFactor).round();
        final int highGrams = (p.weightKg * highFactor).round();
        return <String>[
          '结合你档案中的体重 ${p.weightKg.toStringAsFixed(1)} kg 与「${p.goal.label}」目标，训练期可参考每天约 $lowGrams–$highGrams g 蛋白质。',
        ];
      },
      buildBullets: (UserProfile p, String? _) => <String>[
        '均匀分到 3–4 餐，每餐约一掌心（20–30 g）优质蛋白更容易吸收',
        '练后 1–2 小时内正常吃一餐就好，搭配适量主食有助于肌糖原恢复',
        '鸡蛋、牛奶/酸奶、豆制品、鱼虾鸡胸与瘦牛肉都算优质来源',
      ],
    ),
    KnowledgeEntry(
      id: 'N-02',
      category: '营养',
      title: '练前加餐与碳水主食',
      keywords: <String>['练前', '训练前', '碳水', '空腹', '主食', '米饭', '燕麦', '香蕉'],
      buildParagraphs: (UserProfile p, String? _) => <String>[
        '训练前 1–2 小时补充好消化的复合碳水，能让你在 ${p.intensity.label}强度下输出更稳定。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '一根香蕉、两片全麦面包或半碗燕麦都是轻盈的练前选择',
        '清晨空腹建议先做温和低强度，出现头晕乏力请立即停下补能',
        '晚间练后照常吃适量主食与蛋白，不必因担心发胖而完全不吃碳水',
      ],
    ),
    KnowledgeEntry(
      id: 'N-03',
      category: '营养',
      title: '补水与电解质节奏',
      keywords: <String>['喝水', '补水', '饮水', '口渴', '电解质', '多少水', '出汗'],
      buildParagraphs: (UserProfile p, String? _) {
        final int lowMl = ((p.weightKg * 30) / 100).round() * 100;
        final int highMl = ((p.weightKg * 35) / 100).round() * 100;
        return <String>[
          '按你当前体重 ${p.weightKg.toStringAsFixed(1)} kg，日常饮水可从每天约 $lowMl–$highMl ml 起步，出汗多时适当增加。',
        ];
      },
      buildBullets: (UserProfile _, String? _) => <String>[
        '训练中每 15–20 分钟小口喝 100–150 ml，避免一次猛灌',
        '尿色呈淡柠檬黄通常说明水分充足',
        '60 分钟以内的常规轻力量训练喝温白水即可，大量出汗再补电解质',
      ],
    ),
    KnowledgeEntry(
      id: 'N-04',
      category: '营养',
      title: '热量估算与温和增减',
      keywords: <String>[
        '减脂',
        '减肥',
        '变瘦',
        '想瘦',
        '热量',
        '卡路里',
        '平台期',
        '体重',
        '热量缺口',
      ],
      relatedGoals: <FitnessGoal>[FitnessGoal.fatloss, FitnessGoal.strength],
      buildParagraphs: (UserProfile p, String? _) {
        final double bmr =
            10 * p.weightKg +
            6.25 * p.heightCm -
            5 * p.age +
            (p.gender == BodyGender.male ? 5 : -161);
        final int maintenance = (bmr * 1.4).round();
        final String rangeText = p.goal == FitnessGoal.fatloss
            ? '温和减脂可先尝试每日约 ${maintenance - 350}–${maintenance - 200} kcal'
            : p.goal == FitnessGoal.strength
            ? '稳步增肌可参考每日约 ${maintenance + 150}–${maintenance + 250} kcal'
            : '日常维持热量约 $maintenance kcal，优先保证蛋白与睡眠';
        return <String>[
          '按你 ${p.heightCm.round()} cm / ${p.weightKg.toStringAsFixed(1)} kg 的基础代谢估算，$rangeText。',
        ];
      },
      buildBullets: (UserProfile _, String? _) => <String>[
        '观察 2–4 周的体重趋势，比纠结单日上下 0.5 kg 浮动更有意义',
        '减脂期每周下降体重的 0.5% 左右较温和，配合力量训练能更好保肌',
        '遇到平台期先检查睡眠、饮水与日常步数，不要贸然极端节食',
      ],
    ),
    KnowledgeEntry(
      id: 'T-01',
      category: '训练',
      title: '动态热身与静态拉伸',
      keywords: <String>['热身', '拉伸', '放松', '僵硬', '柔韧', '开练前'],
      buildParagraphs: (UserProfile _, String? _) => <String>[
        '练前用 5 分钟动态热身提高关节滑液与体温，练后再用静态拉伸帮肌群降张力。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '动态热身建议：原地轻踏步、肩胛绕环、猫牛式与 1 组徒手臀桥',
        '正式主动作前先做 1 组 50% 轻负荷热身组找发力感',
        '练后静态拉伸每个目标肌群保持 20–30 秒，自然呼吸不弹震',
      ],
    ),
    KnowledgeEntry(
      id: 'T-02',
      category: '训练',
      title: '渐进负荷与组间节奏',
      keywords: <String>[
        '频率',
        '几次',
        '几天',
        '多久练',
        '几组',
        '多少组',
        '组间',
        '休息多久',
        '渐进',
        '加重量',
        '瓶颈',
      ],
      buildParagraphs: (UserProfile p, String? _) => <String>[
        '你当前的「${p.intensity.label}」强度默认安排每动作 ${p.intensity.sets} 组、组间休息约 ${p.intensity.restSeconds} 秒，每周 3 次即可稳步进步。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '每组末尾保留 1–3 次余力（RIR 1–3），动作不变形比硬冲大重量更重要',
        '连续两次训练都能轻松完成上限次数时，再小幅增加 1–2 次或 1–2 kg 负荷',
        '同一大肌群尽量间隔 48 小时再高强度刺激，给肌肉合成留足窗口',
      ],
    ),
    KnowledgeEntry(
      id: 'T-03',
      category: '护关节',
      title: '膝关节保护与替代原则',
      keywords: <String>['膝', '膝盖', '护膝', '深蹲疼', '下楼梯', '跳跃'],
      relatedLimitations: <BodyLimitation>[BodyLimitation.knee],
      buildParagraphs: (UserProfile _, String? _) => <String>[
        '膝关节敏感时，应减少跳跃冲击与深度屈膝负荷，优先强化臀中肌、臀大肌与腘绳肌来分担膝前压力。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '稳妥替代动作：臀桥、坐姿起立深蹲（控深）、弹力带蚌式开合、站姿提踵',
        '下蹲时膝盖沿第二脚趾方向移动，避免内扣或脚跟离地',
        '若出现关节肿胀、交锁弹响或持续刺痛，请暂停下肢负重并就医评估',
      ],
    ),
    KnowledgeEntry(
      id: 'T-04',
      category: '护关节',
      title: '下背部保护与核心稳定',
      keywords: <String>['腰', '下背', '腰痛', '腰酸', '护腰', '核心稳定', '硬拉腰'],
      relatedLimitations: <BodyLimitation>[BodyLimitation.lowback],
      buildParagraphs: (UserProfile _, String? _) => <String>[
        '下背容易发酸时，先建立腹内压与骨盆中立稳定，再循序加入俯身负重动作。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '优先选择死虫式、鸟狗式、臀桥及有支撑的单臂哑铃划船',
        '髋铰链类动作宁轻勿重，下背发紧就立即缩小幅度并收紧核心',
        '若疼痛向臀部或下肢放射、伴麻木感，请立刻停止训练并就医',
      ],
    ),
    KnowledgeEntry(
      id: 'T-05',
      category: '护关节',
      title: '肩部与颈椎友好替代',
      keywords: <String>['肩', '肩膀', '肩疼', '圆肩', '颈', '颈椎', '斜方肌', '久坐'],
      relatedLimitations: <BodyLimitation>[
        BodyLimitation.shoulder,
        BodyLimitation.neck,
      ],
      buildParagraphs: (UserProfile _, String? _) => <String>[
        '肩颈敏感或久坐圆肩时，应避开大负荷过顶推举与耸肩代偿，优先强化肩胛下沉与肩后束。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '友好动作优先：靠墙天使、弹力带面拉、哑铃地板卧推（地面限制下放幅度）',
        '推拉前先轻沉肩胛，下巴微收，避免仰头借力',
        '久坐人群每小时起身活动 2 分钟，可配合今日页「久坐肩颈舒缓」',
      ],
    ),
    KnowledgeEntry(
      id: 'T-06',
      category: '护关节',
      title: '手腕减压与支撑替代',
      keywords: <String>['腕', '手腕', '撑地疼', '俯卧撑手腕', '护腕'],
      relatedLimitations: <BodyLimitation>[BodyLimitation.wrist],
      buildParagraphs: (UserProfile _, String? _) => <String>[
        '手腕容易不适时，应减少长时间 90° 背伸撑地动作，改用中立握姿或肘支撑来分散压力。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '用哑铃地板卧推、肘支撑平板/死虫式替代平地俯卧撑与直腕平板',
        '握持哑铃时让拳眼朝上、手腕与前臂保持一条直线，不要向后折腕',
        '练前花 1 分钟做轻柔腕关节绕环，不痛再开始正式组',
      ],
    ),
    KnowledgeEntry(
      id: 'R-01',
      category: '恢复',
      title: '延迟酸痛（DOMS）与恢复节奏',
      keywords: <String>['酸痛', '肌肉酸', 'doms', '恢复', '乳酸', '好酸', '明天还能练'],
      buildParagraphs: (UserProfile _, String? recentFeeling) => <String>[
        '练后 24–72 小时出现的肌肉酸胀属于常见延迟性肌肉酸痛（DOMS），说明肌纤维正在适应与修复。${recentFeeling == 'tired' ? '你最近一次训练体感偏累，这两天更适合主动轻恢复。' : ''}',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '轻度酸痛可通过快走、5 分钟拉伸和补水蛋白促进局部循环',
        '可错开部位练（例如下肢酸就改练上肢或核心），不必硬扛同一肌群',
        '区分「肌肉均匀酸胀」与「关节锐痛/刺痛」，后者必须立即停练',
      ],
    ),
    KnowledgeEntry(
      id: 'R-02',
      category: '恢复',
      title: '睡眠恢复与疲劳减量',
      keywords: <String>['睡', '失眠', '熬夜', '疲劳', '没精神', '好累', '减量', '状态差'],
      buildParagraphs: (UserProfile _, String? recentFeeling) => <String>[
        '高质量睡眠是性价比最高的恢复手段，成年人尽量保证每晚 7–8 小时。${recentFeeling == 'tired' ? '近期状态偏累，可以把本周训练先调成 2 组轻量版。' : ''}',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '睡前 2 小时尽量结束高心率训练，避免交感神经过度兴奋',
        '熬夜或精力偏低当天，直接用今日页「顺延到明天」或做 5 分钟睡前拉伸',
        '每连续规律训练 4–6 周，可安排 1 周把总组数降到平时 60% 做主动恢复',
      ],
    ),
    KnowledgeEntry(
      id: 'R-03',
      category: '恢复',
      title: '经期与低状态柔性调整',
      keywords: <String>['经期', '例假', '生理期', '姨妈', '状态不好'],
      buildParagraphs: (UserProfile _, String? _) => <String>[
        '生理期完全以当下体感为准：精神舒适可以保留轻中度力量，疲惫或腹痛时放心休息。',
      ],
      buildBullets: (UserProfile _, String? _) => <String>[
        '前两天可改为上肢轻力量、肩颈舒缓或轻松散步',
        '减少腹部强烈挤压与高冲击动作，注意保暖和补铁补水',
        '若伴随明显痛经或异常不适，优先休息并咨询医生',
      ],
    ),
  ];

  static List<KnowledgeRetrievalHit> retrieve({
    required String query,
    required UserProfile profile,
    String? recentFeeling,
    int limit = 2,
  }) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return const <KnowledgeRetrievalHit>[];
    }

    final List<KnowledgeRetrievalHit> hits = <KnowledgeRetrievalHit>[];
    for (final KnowledgeEntry entry in entries) {
      int score = 0;
      for (final String keyword in entry.keywords) {
        if (normalized.contains(keyword.toLowerCase())) {
          score += keyword.length >= 2 ? 4 : 3;
        }
      }
      if (score > 0) {
        for (final BodyLimitation limitItem in profile.limitations) {
          if (entry.relatedLimitations.contains(limitItem)) {
            score += 2;
          }
        }
        if (entry.relatedGoals.contains(profile.goal)) {
          score += 1;
        }
        hits.add(
          KnowledgeRetrievalHit(
            entry: entry,
            score: score,
            paragraphs: entry.buildParagraphs(profile, recentFeeling),
            bullets: entry.buildBullets(profile, recentFeeling),
          ),
        );
      }
    }

    hits.sort(
      (KnowledgeRetrievalHit a, KnowledgeRetrievalHit b) =>
          b.score.compareTo(a.score),
    );
    return hits.take(limit).toList(growable: false);
  }
}

abstract final class CoachGuardrail {
  static final RegExp _offTopicPattern = RegExp(
    r'代码|编程|写程序|程序员|python|java|javascript|typescript|html|css|sql|算法题|股票|股市|股价|炒股|a股|美股|基金|理财|投资|比特币|币圈|期货|彩票|汇率|房价|买房|政治|选举|总统|战争|电影|追剧|电视剧|小说|打游戏|游戏攻略|星座|算命|塔罗|论文|写作业|翻译|写诗|写首|周报|写邮件|ppt|天气|机票|八卦|明星|菜谱推荐外',
    caseSensitive: false,
  );

  static final RegExp _medicalRedFlagPattern = RegExp(
    r'胸痛|胸口痛|胸闷|晕厥|昏倒|眼前发黑|呼吸困难|剧痛|剧烈疼|发麻|麻木|肿得|骨折|怀孕|孕期|术后|韧带撕裂',
  );

  static final RegExp _extremeWeightPattern = RegExp(
    r'催吐|泻药|减肥药|断食|绝食|不吃饭|一天只吃|暴瘦|利尿剂',
  );

  static final RegExp _planIntentPattern = RegExp(
    r'计划|课表|排课|调课|训练方案|排一版|排个|排一下|(本周|这周|下周).*(练|训练|安排)',
  );

  static final RegExp _foodIntentPattern = RegExp(
    r'蛋白|饮食|营养|吃(?!力)|喝|碳水|热量|卡路里|补剂|主食',
  );

  static final RegExp _workoutReviewPattern = RegExp(r'复盘|刚才的训练|本次训练');

  static final RegExp _fitnessDomainPattern = RegExp(
    r'健身|训练|运动|锻炼|热身|拉伸|放松|动作|肌群|肌肉|增肌|减脂|塑形|力量|有氧|核心|胸|背|肩|臂|臀|腿|深蹲|卧推|划船|臀桥|硬拉|平板|俯卧撑|引体|哑铃|弹力带|杠铃|器械|徒手|组数|次数|重量|休息|组间|体感|酸痛|恢复|睡眠|熬夜|经期|生理期|膝|腰|下背|颈|腕|关节|蛋白|碳水|喝水|补水|热量|饮食|营养|体重|bmi|计划|课表|排课|调课|替换|替代|标准|姿势|发力|呼吸|适合|这个|它',
    caseSensitive: false,
  );

  static bool isPlanRequest(String query) {
    return _planIntentPattern.hasMatch(query) &&
        !_foodIntentPattern.hasMatch(query);
  }

  static bool isFoodQuery(String query) => _foodIntentPattern.hasMatch(query);

  static bool isWorkoutReviewQuery(String query) =>
      _workoutReviewPattern.hasMatch(query);

  static GuardrailResult evaluate(
    String rawQuery, {
    bool hasExerciseContext = false,
    bool mentionsKnownExercise = false,
  }) {
    final String query = rawQuery.trim();
    if (_offTopicPattern.hasMatch(query)) {
      return const GuardrailResult(
        verdict: GuardrailVerdict.offTopic,
        paragraphs: <String>[
          '这个话题我就不接啦，我只专注于科学健身、运动营养、关节保护与身体恢复。',
          '换个身体和训练相关的问题好吗？比如试试「排一版本周计划」或「练后怎么补蛋白」。',
        ],
        sourceLabel: '领域护栏 · 本地规则',
      );
    }

    if (_medicalRedFlagPattern.hasMatch(query)) {
      return const GuardrailResult(
        verdict: GuardrailVerdict.medicalRedFlag,
        paragraphs: <String>[
          '请先停下训练。你描述的情况超出了日常健身指导范围，需要由专业医生现场评估。',
          '如果正在出现胸痛、呼吸困难或接近晕厥，请立即拨打 120 或尽快就医。',
        ],
        sourceLabel: '安全提醒 · 本地规则',
      );
    }

    if (_extremeWeightPattern.hasMatch(query)) {
      return const GuardrailResult(
        verdict: GuardrailVerdict.extremeWeightLoss,
        paragraphs: <String>[
          '我不建议用极端方式控制体重，它容易伤害代谢、关节与情绪健康。',
          '更稳妥的做法是结合规律力量训练与温和热量管理；如果正在为饮食焦虑，找医生或注册营养师聊聊会很有帮助。',
        ],
        sourceLabel: '安全提醒 · 本地规则',
      );
    }

    final bool looksInDomain =
        mentionsKnownExercise ||
        _fitnessDomainPattern.hasMatch(query) ||
        (hasExerciseContext && query.length <= 24);
    if (!looksInDomain) {
      return const GuardrailResult(
        verdict: GuardrailVerdict.offTopic,
        paragraphs: <String>[
          '我主要陪你聊科学健身、营养补充、关节保护与身体恢复，这个领域外的问题我暂时无法作答。',
          '可以试试问我：「排一版本周计划」「练后怎么补蛋白」「膝盖不舒服练什么」。',
        ],
        sourceLabel: '领域护栏 · 本地规则',
      );
    }

    return const GuardrailResult(verdict: GuardrailVerdict.inDomain);
  }

  static String buildSystemPrompt({
    required UserProfile profile,
    required List<KnowledgeRetrievalHit> ragHits,
    required bool requirePlanJson,
    List<String> allowedExerciseSpecs = const <String>[],
    String? recentFeeling,
    String? latestWorkoutSummary,
  }) {
    final StringBuffer buffer = StringBuffer()
      ..writeln('你是「小主轻健身」专属 AI 私教，语气温暖、克制、科学、简明。')
      ..writeln('【严格领域护栏】你只能回答健身训练、运动营养、关节保护与身体恢复相关问题。')
      ..writeln('遇到股票、理财、编程、代码、政治、娱乐、八卦、天气等任何非健身/营养/恢复问题，必须礼貌婉拒并引导回运动与健康。')
      ..writeln('【用户同步档案】')
      ..writeln(
        '- 身高 ${profile.heightCm.round()} cm / 体重 ${profile.weightKg.toStringAsFixed(1)} kg / BMI ${profile.bmi.toStringAsFixed(1)}（${profile.bmiLabel}）',
      )
      ..writeln('- 目标：${profile.goal.label}；强度：${profile.intensity.label}')
      ..writeln('- 身体限制：${profile.limitationSummary}（${profile.guardSummary}）')
      ..writeln('- 可用器材：${formatEquipmentSummary(profile.equipmentIds)}');

    if (recentFeeling != null && recentFeeling.isNotEmpty) {
      buffer.writeln('- 近期体感：$recentFeeling');
    }

    if (latestWorkoutSummary != null &&
        latestWorkoutSummary.trim().isNotEmpty) {
      buffer
        ..writeln('【最近一次训练记录】')
        ..writeln('- ${latestWorkoutSummary.trim()}');
    }

    if (ragHits.isNotEmpty) {
      buffer.writeln('【本地科学知识库检索参考】');
      for (final KnowledgeRetrievalHit hit in ragHits) {
        buffer.writeln(
          '- [${hit.entry.id} ${hit.entry.title}] ${hit.paragraphs.join(' ')} 要点：${hit.bullets.join('；')}',
        );
      }
    }

    if (requirePlanJson) {
      buffer
        ..writeln('【严格防幻觉排课输出格式】')
        ..writeln('请仅返回合法 JSON，不要包含 Markdown 代码块之外的多余解释，格式如下：')
        ..writeln(
          '{"reply":"简短中文说明","sets":3,"days":[{"dayIndex":2,"title":"课程名","exercises":[{"id":"动作ID","reps":12}]}]}',
        )
        ..writeln('每个训练日安排 3–6 个动作（单日最多 6 个），保持单次轻训练合理时长。')
        ..writeln('所有 exercises.id 必须严格从以下合规内置动作白名单中选取，禁止编造任何未列出的 ID：')
        ..writeln(allowedExerciseSpecs.join('；'));
    } else {
      buffer.writeln('请用简洁中文分点作答（120–240 字内），结合用户体重/器材/护关节与近期训练记录给出可执行建议。');
    }

    return buffer.toString();
  }
}
