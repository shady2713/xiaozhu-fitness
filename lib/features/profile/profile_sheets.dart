import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../fixtures/fitness_fixtures.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/xz_avatar.dart';
import '../../shared/widgets/xz_option_widgets.dart';

typedef AvatarImageBytesPicker = Future<Uint8List?> Function();

Future<Uint8List?> defaultPickAvatarBytes() async {
  final ImagePicker picker = ImagePicker();
  final XFile? file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 512,
    maxHeight: 512,
    imageQuality: 85,
  );
  if (file == null) {
    return null;
  }
  return file.readAsBytes();
}

Future<void> showAvatarProfileSheet(
  BuildContext context, {
  required ShellController controller,
  AvatarImageBytesPicker? pickImageBytes,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _AvatarProfileSheet(
        controller: controller,
        pickImageBytes: pickImageBytes ?? defaultPickAvatarBytes,
      );
    },
  );
}

Future<void> showBodyMetricsSheet(
  BuildContext context, {
  required ShellController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _BodyMetricsSheet(controller: controller);
    },
  );
}

Future<void> showGoalIntensitySheet(
  BuildContext context, {
  required ShellController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _GoalIntensitySheet(controller: controller);
    },
  );
}

Future<void> showLimitationsSheet(
  BuildContext context, {
  required ShellController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _LimitationsSheet(controller: controller);
    },
  );
}

Future<void> showEquipmentSheet(
  BuildContext context, {
  required ShellController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _EquipmentSheet(controller: controller);
    },
  );
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({
    required this.semanticsId,
    required this.title,
    required this.body,
    this.footer,
  });

  final String semanticsId;
  final String title;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final double viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return Semantics(
      identifier: semanticsId,
      container: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: XzSpacing.sp2),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  XzSpacing.sp5,
                  XzSpacing.sp3,
                  XzSpacing.sp3,
                  XzSpacing.sp2,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(title, style: theme.textTheme.titleLarge),
                    ),
                    Semantics(
                      identifier: 'sheet-close-button',
                      button: true,
                      container: true,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: colors.surfaceContainerHigh,
                          foregroundColor: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    XzSpacing.sp5,
                    XzSpacing.sp2,
                    XzSpacing.sp5,
                    XzSpacing.sp4,
                  ),
                  child: body,
                ),
              ),
              if (footer != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    XzSpacing.sp5,
                    XzSpacing.sp3,
                    XzSpacing.sp5,
                    XzSpacing.sp5,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarProfileSheet extends StatefulWidget {
  const _AvatarProfileSheet({
    required this.controller,
    required this.pickImageBytes,
  });

  final ShellController controller;
  final AvatarImageBytesPicker pickImageBytes;

  @override
  State<_AvatarProfileSheet> createState() => _AvatarProfileSheetState();
}

class _AvatarProfileSheetState extends State<_AvatarProfileSheet> {
  static const int _maxAvatarBytes = 5 * 1024 * 1024;

  late final TextEditingController _nameController;
  late final TextEditingController _signController;
  String? _errorText;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.controller.profile.nickname,
    );
    _signController = TextEditingController(
      text: widget.controller.profile.signature,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _signController.dispose();
    super.dispose();
  }

  Future<void> _handleUploadPhoto() async {
    if (_uploading) {
      return;
    }
    setState(() {
      _uploading = true;
      _errorText = null;
    });
    try {
      final Uint8List? bytes = await widget.pickImageBytes();
      if (!mounted) {
        return;
      }
      if (bytes == null || bytes.isEmpty) {
        setState(() => _uploading = false);
        return;
      }
      if (bytes.length > _maxAvatarBytes) {
        setState(() {
          _uploading = false;
          _errorText = '图片超过 5 MB，请换一张小一点的图片';
        });
        return;
      }
      widget.controller.setCustomAvatarBase64(base64Encode(bytes));
      setState(() {
        _uploading = false;
        _errorText = null;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _uploading = false;
        _errorText = '无法读取本地图片，请重试或选择预设头像';
      });
    }
  }

  bool _saving = false;

  Future<void> _handleSave() async {
    if (_saving) {
      return;
    }
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = '昵称不能为空';
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });
    final bool saved = await widget.controller.saveProfileCard(
      nickname: name,
      signature: _signController.text,
    );
    if (!mounted) {
      return;
    }
    if (!saved) {
      setState(() {
        _saving = false;
        _errorText = widget.controller.lastStorageError ?? '本地保存失败，请检查存储空间后重试';
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? child) {
        final AvatarConfig currentAvatar = widget.controller.profile.avatar;

        return _SheetScaffold(
          semanticsId: 'avatar-profile-sheet',
          title: '头像与名片',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  XzAvatar(avatar: currentAvatar, size: 76),
                  const SizedBox(width: XzSpacing.sp4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          identifier: 'avatar-upload-button',
                          button: true,
                          container: true,
                          child: FilledButton.tonalIcon(
                            onPressed: _uploading ? null : _handleUploadPhoto,
                            style: FilledButton.styleFrom(
                              backgroundColor: xzColors.primarySoft,
                              foregroundColor: xzColors.onPrimarySoft,
                            ),
                            icon: const Icon(Icons.upload_rounded, size: 18),
                            label: Text(_uploading ? '读取中...' : '本地相册上传'),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '图片仅保存在本机，不会上传外部服务器',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: XzSpacing.sp2),
                Semantics(
                  identifier: 'avatar-profile-error',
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
              const SizedBox(height: XzSpacing.sp4),
              Text(
                '精选风格头像',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: XzSpacing.sp2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: kPresetAvatars.map((PresetAvatarMeta meta) {
                  final bool selected =
                      !currentAvatar.isCustom &&
                      currentAvatar.presetId == meta.id;
                  return Semantics(
                    identifier: 'avatar-preset-${meta.id}',
                    label: '${meta.label}头像',
                    button: true,
                    selected: selected,
                    container: true,
                    child: GestureDetector(
                      onTap: () =>
                          widget.controller.selectPresetAvatar(meta.id),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? colors.primary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: XzAvatar(
                              avatar: AvatarConfig.preset(meta.id),
                              size: 46,
                            ),
                          ),
                          if (selected)
                            Positioned(
                              right: -1,
                              bottom: -1,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colors.primary,
                                ),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: colors.onPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: XzSpacing.sp4),
              Text(
                '昵称',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Semantics(
                identifier: 'profile-nickname-input',
                container: true,
                child: TextField(
                  controller: _nameController,
                  maxLength: 12,
                  decoration: const InputDecoration(
                    hintText: '输入你的昵称',
                    counterText: '',
                  ),
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() => _errorText = null);
                    }
                  },
                ),
              ),
              const SizedBox(height: XzSpacing.sp3),
              Text(
                '个性签名',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Semantics(
                identifier: 'profile-signature-input',
                container: true,
                child: TextField(
                  controller: _signController,
                  maxLength: 30,
                  decoration: const InputDecoration(
                    hintText: '写一句鼓励自己的话',
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
          footer: Semantics(
            identifier: 'profile-save-button',
            button: true,
            container: true,
            child: FilledButton(
              onPressed: _saving ? null : () => unawaited(_handleSave()),
              child: Text(_saving ? '保存中...' : '保存名片'),
            ),
          ),
        );
      },
    );
  }
}

class _BodyMetricsSheet extends StatefulWidget {
  const _BodyMetricsSheet({required this.controller});

  final ShellController controller;

  @override
  State<_BodyMetricsSheet> createState() => _BodyMetricsSheetState();
}

class _BodyMetricsSheetState extends State<_BodyMetricsSheet> {
  late BodyGender _gender;
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  late final TextEditingController _ageController;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final UserProfile profile = widget.controller.profile;
    _gender = profile.gender;
    _heightController = TextEditingController(
      text: profile.heightCm == profile.heightCm.roundToDouble()
          ? profile.heightCm.round().toString()
          : profile.heightCm.toStringAsFixed(1),
    );
    _weightController = TextEditingController(
      text: profile.weightKg.toStringAsFixed(1),
    );
    _ageController = TextEditingController(text: profile.age.toString());
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  double get _liveBmi {
    final double? height = double.tryParse(_heightController.text.trim());
    final double? weight = double.tryParse(_weightController.text.trim());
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

  Future<void> _handleSave() async {
    if (_saving) {
      return;
    }
    final double? height = double.tryParse(_heightController.text.trim());
    final double? weight = double.tryParse(_weightController.text.trim());
    final int? age = int.tryParse(_ageController.text.trim());
    final String? error = UserProfile.validateBodyMetrics(
      heightCm: height,
      weightKg: weight,
      age: age,
    );
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });
    final bool saved = await widget.controller.saveBodyMetrics(
      gender: _gender,
      heightCm: height!,
      weightKg: weight!,
      age: age!,
    );
    if (!mounted) {
      return;
    }
    if (!saved) {
      setState(() {
        _saving = false;
        _errorText = widget.controller.lastStorageError ?? '本地保存失败，请检查存储空间后重试';
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final double bmi = _liveBmi;

    return _SheetScaffold(
      semanticsId: 'body-metrics-sheet',
      title: '身体参数',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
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
              onChanged: (BodyGender value) => setState(() => _gender = value),
              idPrefix: 'body-gender',
            ),
          ),
          const SizedBox(height: XzSpacing.sp4),
          Row(
            children: <Widget>[
              Expanded(
                child: _SheetNumberInput(
                  semanticsId: 'body-metrics-height-input',
                  label: '身高 cm',
                  controller: _heightController,
                  allowDecimal: true,
                  onChanged: (_) => setState(() => _errorText = null),
                ),
              ),
              const SizedBox(width: XzSpacing.sp2),
              Expanded(
                child: _SheetNumberInput(
                  semanticsId: 'body-metrics-weight-input',
                  label: '体重 kg',
                  controller: _weightController,
                  allowDecimal: true,
                  onChanged: (_) => setState(() => _errorText = null),
                ),
              ),
              const SizedBox(width: XzSpacing.sp2),
              Expanded(
                child: _SheetNumberInput(
                  semanticsId: 'body-metrics-age-input',
                  label: '年龄',
                  controller: _ageController,
                  allowDecimal: false,
                  onChanged: (_) => setState(() => _errorText = null),
                ),
              ),
            ],
          ),
          const SizedBox(height: XzSpacing.sp3),
          Text(
            'BMI ${bmi > 0 ? bmi.toStringAsFixed(1) : '—'} · ${UserProfile.classifyBmi(bmi)}',
            style: xzTabular(theme.textTheme.bodyMedium)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          if (_errorText != null) ...<Widget>[
            const SizedBox(height: XzSpacing.sp2),
            Semantics(
              identifier: 'body-metrics-error',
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
        ],
      ),
      footer: Semantics(
        identifier: 'body-metrics-save-button',
        button: true,
        container: true,
        child: FilledButton(
          onPressed: _saving ? null : () => unawaited(_handleSave()),
          child: Text(_saving ? '保存中...' : '保存并同步'),
        ),
      ),
    );
  }
}

class _SheetNumberInput extends StatelessWidget {
  const _SheetNumberInput({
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
            style: xzTabular(theme.textTheme.titleMedium),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _GoalIntensitySheet extends StatelessWidget {
  const _GoalIntensitySheet({required this.controller});

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final UserProfile profile = controller.profile;
        return _SheetScaffold(
          semanticsId: 'goal-intensity-sheet',
          title: '目标与强度',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...FitnessGoal.values.map((FitnessGoal goal) {
                return XzOptionCard(
                  semanticsId: 'sheet-goal-${goal.id}',
                  title: goal.label,
                  subtitle: goal.description,
                  selected: profile.goal == goal,
                  onTap: () => controller.updateGoalAndIntensity(
                    goal: goal,
                    intensity: profile.intensity,
                  ),
                );
              }),
              const XzSectionHeader(title: '能接受的强度'),
              ...TrainingIntensity.values.map((TrainingIntensity item) {
                return XzOptionCard(
                  semanticsId: 'sheet-intensity-${item.id}',
                  title: item.label,
                  subtitle:
                      '${item.description} · ${item.sets} 组，休息 ${item.restSeconds} 秒',
                  selected: profile.intensity == item,
                  onTap: () => controller.updateGoalAndIntensity(
                    goal: profile.goal,
                    intensity: item,
                  ),
                );
              }),
            ],
          ),
          footer: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('好了'),
          ),
        );
      },
    );
  }
}

class _LimitationsSheet extends StatefulWidget {
  const _LimitationsSheet({required this.controller});

  final ShellController controller;

  @override
  State<_LimitationsSheet> createState() => _LimitationsSheetState();
}

class _LimitationsSheetState extends State<_LimitationsSheet> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.controller.profile.limitationNote,
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? child) {
        final UserProfile profile = widget.controller.profile;
        return _SheetScaffold(
          semanticsId: 'limitations-sheet',
          title: '身体限制与护关节',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...BodyLimitation.values.map((BodyLimitation item) {
                return XzOptionCard(
                  semanticsId: 'sheet-limitation-${item.id}',
                  title: item.label,
                  subtitle: item.guardTip,
                  selected: profile.limitations.contains(item),
                  multiSelect: true,
                  onTap: () => widget.controller.toggleLimitation(item),
                );
              }),
              const SizedBox(height: XzSpacing.sp3),
              Text(
                '备注',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _noteController,
                maxLength: 120,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: '哪些动作或姿势让你不舒服',
                  counterText: '',
                ),
                onChanged: widget.controller.updateLimitationNote,
              ),
              const SizedBox(height: XzSpacing.sp2),
              Text('这里只用于避开动作，不能代替医生的评估。', style: theme.textTheme.bodySmall),
            ],
          ),
          footer: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('好了'),
          ),
        );
      },
    );
  }
}

class _EquipmentSheet extends StatelessWidget {
  const _EquipmentSheet({required this.controller});

  final ShellController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final UserProfile profile = controller.profile;
        return _SheetScaffold(
          semanticsId: 'equipment-sheet',
          title: '我的器材',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                '场景预设',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: XzSpacing.sp2),
              Wrap(
                spacing: XzSpacing.sp2,
                runSpacing: 10,
                children: TrainingScene.presetOptions.map((
                  TrainingScene scene,
                ) {
                  return XzFilterPill(
                    semanticsId: 'sheet-scene-${scene.id}',
                    label: scene.label,
                    selected: profile.scene == scene,
                    onTap: () => controller.applyScene(scene),
                  );
                }).toList(),
              ),
              const XzSectionHeader(title: '手边可用', trailing: '徒手始终可用'),
              Wrap(
                spacing: XzSpacing.sp2,
                runSpacing: 10,
                children: kEquipmentCatalog.map((EquipmentItem item) {
                  return XzFilterPill(
                    semanticsId: 'sheet-equipment-${item.id}',
                    label: item.label,
                    selected: profile.equipmentIds.contains(item.id),
                    onTap: () => controller.toggleEquipment(item.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: XzSpacing.sp4),
              Text(
                '当前可做 ${controller.supportedExerciseCount} / ${kSampleExercises.length} 个示例动作',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          footer: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('好了'),
          ),
        );
      },
    );
  }
}
