import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/xz_option_widgets.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.controller});

  final ShellController controller;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _step = 1;
  String? _errorText;
  late BodyGender _gender;
  late FitnessGoal _goal;
  late TrainingIntensity _intensity;
  late List<BodyLimitation> _limitations;
  late TrainingScene _scene;
  late List<String> _equipmentIds;

  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  late final TextEditingController _ageController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final UserProfile initial = widget.controller.profile;
    _gender = initial.gender;
    _goal = initial.goal;
    _intensity = initial.intensity;
    _limitations = List<BodyLimitation>.from(initial.limitations);
    _scene = initial.scene;
    _equipmentIds = List<String>.from(initial.equipmentIds);

    _heightController = TextEditingController(
      text: _formatNumber(initial.heightCm),
    );
    _weightController = TextEditingController(
      text: initial.weightKg.toStringAsFixed(1),
    );
    _ageController = TextEditingController(text: initial.age.toString());
    _noteController = TextEditingController(text: initial.limitationNote);
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
  }

  double? get _parsedHeight {
    final double? parsed = double.tryParse(_heightController.text.trim());
    return parsed != null && parsed.isFinite ? parsed : null;
  }

  double? get _parsedWeight {
    final double? parsed = double.tryParse(_weightController.text.trim());
    return parsed != null && parsed.isFinite ? parsed : null;
  }

  int? get _parsedAge => int.tryParse(_ageController.text.trim());

  double get _liveBmi {
    final double? height = _parsedHeight;
    final double? weight = _parsedWeight;
    if (height == null ||
        weight == null ||
        !height.isFinite ||
        !weight.isFinite ||
        height <= 0 ||
        weight <= 0) {
      return 0;
    }
    return UserProfile.calculateBmi(heightCm: height, weightKg: weight);
  }

  void _handleNext() {
    if (_step == 1) {
      final String? validationError = UserProfile.validateBodyMetrics(
        heightCm: _parsedHeight,
        weightKg: _parsedWeight,
        age: _parsedAge,
      );
      if (validationError != null) {
        setState(() {
          _errorText = validationError;
        });
        return;
      }
      setState(() {
        _errorText = null;
        _step = 2;
      });
      return;
    }

    if (_step < 4) {
      setState(() {
        _errorText = null;
        _step += 1;
      });
      return;
    }

    final String? validationError = UserProfile.validateBodyMetrics(
      heightCm: _parsedHeight,
      weightKg: _parsedWeight,
      age: _parsedAge,
    );
    if (validationError != null) {
      setState(() {
        _step = 1;
        _errorText = validationError;
      });
      return;
    }

    final UserProfile completed = widget.controller.profile.copyWith(
      gender: _gender,
      heightCm: _parsedHeight!,
      weightKg: _parsedWeight!,
      age: _parsedAge!,
      goal: _goal,
      intensity: _intensity,
      limitations: _limitations,
      limitationNote: _noteController.text.trim(),
      scene: _scene,
      equipmentIds: _equipmentIds,
      onboardingCompleted: true,
    );
    widget.controller.completeOnboarding(completed);
  }

  void _handleBack() {
    if (_step <= 1) {
      return;
    }
    setState(() {
      _errorText = null;
      _step -= 1;
    });
  }

  void _toggleLimitation(BodyLimitation item) {
    setState(() {
      if (_limitations.contains(item)) {
        _limitations.remove(item);
      } else {
        _limitations.add(item);
      }
    });
  }

  void _selectScene(TrainingScene scene) {
    setState(() {
      _scene = scene;
      _equipmentIds = List<String>.from(scene.defaultEquipmentIds);
    });
  }

  void _toggleEquipment(String equipmentId) {
    setState(() {
      if (_equipmentIds.contains(equipmentId)) {
        _equipmentIds.remove(equipmentId);
      } else {
        _equipmentIds.add(equipmentId);
      }
      _scene = TrainingScene.inferFromEquipment(_equipmentIds);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XzSpacing.sp6,
                    XzSpacing.sp2,
                    XzSpacing.sp3,
                    0,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Semantics(
                              identifier: 'app-title',
                              container: true,
                              child: Text(
                                '小主轻健身',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '第 $_step / 4 步 · 约 30 秒',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        identifier: 'onboarding-skip-button',
                        button: true,
                        container: true,
                        child: TextButton(
                          onPressed: widget.controller.skipOnboarding,
                          child: const Text('跳过引导'),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XzSpacing.sp6,
                    vertical: XzSpacing.sp2,
                  ),
                  child: Row(
                    children: List<Widget>.generate(4, (int index) {
                      final bool filled = index < _step;
                      return Expanded(
                        child: Container(
                          height: 6,
                          margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: filled
                                ? colors.primaryContainer
                                : colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(XzSpacing.sp6),
                    child: Semantics(
                      identifier: 'onboarding-step-$_step',
                      container: true,
                      child: _buildStepBody(context),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    XzSpacing.sp6,
                    XzSpacing.sp3,
                    XzSpacing.sp6,
                    XzSpacing.sp5,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (_step > 1) ...<Widget>[
                        Semantics(
                          identifier: 'onboarding-back-button',
                          button: true,
                          container: true,
                          child: FilledButton.tonal(
                            onPressed: _handleBack,
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.surfaceContainerHigh,
                              foregroundColor: colors.onSurface,
                            ),
                            child: const Text('上一步'),
                          ),
                        ),
                        const SizedBox(width: XzSpacing.sp3),
                      ],
                      Expanded(
                        child: Semantics(
                          identifier: 'onboarding-next-button',
                          button: true,
                          container: true,
                          child: FilledButton(
                            onPressed: _handleNext,
                            child: Text(_step < 4 ? '继续' : '完成建档'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(BuildContext context) {
    switch (_step) {
      case 1:
        return _buildStep1(context);
      case 2:
        return _buildStep2(context);
      case 3:
        return _buildStep3(context);
      case 4:
      default:
        return _buildStep4(context);
    }
  }

  Widget _buildStep1(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final double bmi = _liveBmi;
    final String bmiText = bmi > 0 ? bmi.toStringAsFixed(1) : '—';
    final String bmiTag = UserProfile.classifyBmi(bmi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('先认识一下你', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text(
          '只用来调节训练强度，随时都能改。',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: XzSpacing.sp5),
        Text(
          '人体图偏好',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: XzGenderToggle(
            selected: _gender,
            onChanged: (BodyGender next) {
              setState(() {
                _gender = next;
              });
            },
            idPrefix: 'onboarding-gender',
          ),
        ),
        const SizedBox(height: XzSpacing.sp4),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetricNumberField(
                semanticsId: 'onboarding-height-input',
                label: '身高 cm',
                controller: _heightController,
                allowDecimal: true,
                onChanged: (_) => setState(() => _errorText = null),
              ),
            ),
            const SizedBox(width: XzSpacing.sp2),
            Expanded(
              child: _MetricNumberField(
                semanticsId: 'onboarding-weight-input',
                label: '体重 kg',
                controller: _weightController,
                allowDecimal: true,
                onChanged: (_) => setState(() => _errorText = null),
              ),
            ),
            const SizedBox(width: XzSpacing.sp2),
            Expanded(
              child: _MetricNumberField(
                semanticsId: 'onboarding-age-input',
                label: '年龄',
                controller: _ageController,
                allowDecimal: false,
                onChanged: (_) => setState(() => _errorText = null),
              ),
            ),
          ],
        ),
        if (_errorText != null) ...<Widget>[
          const SizedBox(height: XzSpacing.sp2),
          Semantics(
            identifier: 'onboarding-error',
            container: true,
            child: Text(
              _errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: XzSpacing.sp5),
        Center(
          child: Semantics(
            identifier: 'onboarding-bmi-value',
            container: true,
            child: Container(
              width: 184,
              height: 184,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(0, -0.4),
                  radius: 0.9,
                  colors: <Color>[xzColors.secondarySoft, xzColors.primarySoft],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    'BMI',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: xzColors.onPrimarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    bmiText,
                    style: xzTabular(
                      theme.textTheme.displayLarge,
                    ).copyWith(color: xzColors.onPrimarySoft, height: 60 / 52),
                  ),
                  Text(
                    bmiTag,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: xzColors.onPrimarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('想往哪个方向走', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text(
          '没有标准答案，选现在最想要的。',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: XzSpacing.sp4),
        ...FitnessGoal.values.map((FitnessGoal item) {
          return XzOptionCard(
            semanticsId: 'onboarding-goal-${item.id}',
            title: item.label,
            subtitle: item.description,
            selected: _goal == item,
            onTap: () => setState(() => _goal = item),
          );
        }),
        const XzSectionHeader(title: '能接受的强度'),
        ...TrainingIntensity.values.map((TrainingIntensity item) {
          return XzOptionCard(
            semanticsId: 'onboarding-intensity-${item.id}',
            title: item.label,
            subtitle:
                '${item.description} · ${item.sets} 组，休息 ${item.restSeconds} 秒',
            selected: _intensity == item,
            onTap: () => setState(() => _intensity = item),
          );
        }),
      ],
    );
  }

  Widget _buildStep3(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('哪里需要被照顾', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text(
          '可多选。排课时会避开不合适的动作。',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: XzSpacing.sp4),
        ...BodyLimitation.values.map((BodyLimitation item) {
          return XzOptionCard(
            semanticsId: 'onboarding-limitation-${item.id}',
            title: item.label,
            subtitle: item.guardTip,
            selected: _limitations.contains(item),
            multiSelect: true,
            onTap: () => _toggleLimitation(item),
          );
        }),
        const SizedBox(height: XzSpacing.sp3),
        Text(
          '备注（选填）',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          identifier: 'onboarding-limitation-note-input',
          container: true,
          child: TextField(
            controller: _noteController,
            maxLength: 120,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: '例如：久坐后腰有点紧',
              counterText: '',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep4(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('在哪儿练，手边有什么', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text(
          '先选场景，再按实际情况增减。',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: XzSpacing.sp4),
        Wrap(
          spacing: XzSpacing.sp2,
          runSpacing: 10,
          children: TrainingScene.presetOptions.map((TrainingScene scene) {
            return XzFilterPill(
              semanticsId: 'onboarding-scene-${scene.id}',
              label: scene.label,
              selected: _scene == scene,
              onTap: () => _selectScene(scene),
            );
          }).toList(),
        ),
        const XzSectionHeader(title: '可用器材', trailing: '徒手始终可用'),
        Wrap(
          spacing: XzSpacing.sp2,
          runSpacing: 10,
          children: kEquipmentCatalog.map((EquipmentItem item) {
            return XzFilterPill(
              semanticsId: 'onboarding-equipment-${item.id}',
              label: item.label,
              selected: _equipmentIds.contains(item.id),
              onTap: () => _toggleEquipment(item.id),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _MetricNumberField extends StatelessWidget {
  const _MetricNumberField({
    required this.semanticsId,
    required this.label,
    required this.controller,
    required this.allowDecimal,
    required this.onChanged,
  });

  final String semanticsId;
  final String label;
  final TextEditingController controller;
  final bool allowDecimal;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          identifier: semanticsId,
          container: true,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.numberWithOptions(
              decimal: allowDecimal,
            ),
            inputFormatters: <TextInputFormatter>[
              allowDecimal
                  ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
                  : FilteringTextInputFormatter.digitsOnly,
            ],
            textAlign: TextAlign.center,
            style: xzTabular(theme.textTheme.titleLarge)
                .copyWith(fontWeight: FontWeight.w700),
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
            ),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
