import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../coach/byok_client.dart';

Future<void> showByokConfigSheet(
  BuildContext context, {
  required ShellController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _ByokConfigSheet(controller: controller);
    },
  );
}

class _ByokConfigSheet extends StatefulWidget {
  const _ByokConfigSheet({required this.controller});

  final ShellController controller;

  @override
  State<_ByokConfigSheet> createState() => _ByokConfigSheetState();
}

class _ByokConfigSheetState extends State<_ByokConfigSheet> {
  late ByokProvider _provider;
  late Map<ByokProvider, ByokProviderProfile> _draftProfiles;
  late final TextEditingController _baseUrlController;
  late final TextEditingController _modelController;
  late final TextEditingController _apiKeyController;
  bool _obscureKey = true;
  int _formResetTick = 0;
  String? _errorText;
  String? _feedbackText;

  @override
  void initState() {
    super.initState();
    final ByokConfig current = widget.controller.byokConfig;
    _provider = current.provider;
    _draftProfiles = <ByokProvider, ByokProviderProfile>{
      for (final ByokProvider item in ByokProvider.values)
        if (current.savedProfileFor(item) != null)
          item: current.savedProfileFor(item)!,
    };
    _baseUrlController = TextEditingController(text: current.baseUrl);
    _modelController = TextEditingController(text: current.model);
    _apiKeyController = TextEditingController(text: current.apiKey);
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _modelController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  void _handleSwitchProvider(ByokProvider nextProvider) {
    if (_provider == nextProvider) {
      return;
    }
    final String currentBaseUrl = _baseUrlController.text.trim();
    final String currentModel = _modelController.text.trim();
    if (currentBaseUrl.isNotEmpty || currentModel.isNotEmpty) {
      _draftProfiles[_provider] = ByokProviderProfile(
        baseUrl: currentBaseUrl,
        model: currentModel,
      );
    }

    final ByokProviderProfile? targetSaved = _draftProfiles[nextProvider];
    final String nextBaseUrl =
        targetSaved != null && targetSaved.baseUrl.trim().isNotEmpty
        ? targetSaved.baseUrl.trim()
        : nextProvider.defaultBaseUrl;
    final String nextModel =
        targetSaved != null && targetSaved.model.trim().isNotEmpty
        ? targetSaved.model.trim()
        : nextProvider.defaultModel;

    setState(() {
      _provider = nextProvider;
      _baseUrlController.text = nextBaseUrl;
      _modelController.text = nextModel;
      _errorText = null;
      _feedbackText = null;
    });
  }

  void _handleSave() {
    final String baseUrl = _baseUrlController.text.trim();
    final String model = _modelController.text.trim();
    final String apiKey = _apiKeyController.text.trim();

    final String? urlError = ByokConfig.validateBaseUrl(
      baseUrl,
      provider: _provider,
    );
    if (urlError != null) {
      setState(() {
        _errorText = urlError;
        _feedbackText = null;
      });
      return;
    }

    if (model.isEmpty) {
      setState(() {
        _errorText = '请填写模型名称';
        _feedbackText = null;
      });
      return;
    }

    if (apiKey.isEmpty) {
      setState(() {
        _errorText = '请填写 API Key，或直接点击「切回本地兜底」';
        _feedbackText = null;
      });
      return;
    }

    final Map<String, ByokProviderProfile> serializedProfiles =
        <String, ByokProviderProfile>{
          for (final MapEntry<ByokProvider, ByokProviderProfile> entry
              in _draftProfiles.entries)
            if (entry.value.hasValues) entry.key.id: entry.value,
          _provider.id: ByokProviderProfile(
            baseUrl: baseUrl.isEmpty && _provider == ByokProvider.gemini
                ? ByokProvider.gemini.defaultBaseUrl
                : baseUrl,
            model: model,
          ),
        };

    widget.controller.saveByokConfig(
      ByokConfig(
        enabled: true,
        provider: _provider,
        baseUrl: baseUrl,
        model: model,
        apiKey: apiKey,
        providerProfiles: Map<String, ByokProviderProfile>.unmodifiable(
          serializedProfiles,
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  void _handleSwitchToLocal() {
    widget.controller.disableByok();
    Navigator.of(context).pop();
  }

  void _handleClearCredentials() {
    widget.controller.clearByokCredentials();
    _draftProfiles.clear();
    _baseUrlController.clear();
    _modelController.clear();
    _apiKeyController.clear();
    setState(() {
      _provider = ByokProvider.openaiCompatible;
      _formResetTick += 1;
      _errorText = null;
      _feedbackText = '已彻底清除本地保存的 API Key 与端点配置，当前已切回本地兜底';
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final XzColors xzColors = context.xzColors;
    final double viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final bool isOpenAi = _provider == ByokProvider.openaiCompatible;

    return Semantics(
      identifier: 'byok-config-sheet',
      container: true,
      explicitChildNodes: true,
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
                      child: Text(
                        'AI 大模型 BYOK 配置',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    Semantics(
                      identifier: 'byok-sheet-close',
                      button: true,
                      label: '关闭配置抽屉',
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Semantics(
                        identifier: 'byok-privacy-notice',
                        container: true,
                        child: Container(
                          padding: const EdgeInsets.all(XzSpacing.sp3),
                          decoration: BoxDecoration(
                            color: xzColors.secondarySoft,
                            borderRadius: BorderRadius.circular(XzRadius.sm),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: xzColors.onSecondarySoft,
                              ),
                              const SizedBox(width: XzSpacing.sp2),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      '启用远端模型后，提问上下文会包含你的身高/体重/目标/伤病限制与器材偏好，以及最近一次训练记录摘要，请按需开启。',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: xzColors.onSecondarySoft,
                                            fontWeight: FontWeight.w600,
                                            height: 19 / 12,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '安全边界：你的 Key 仅保存在本机并直连所选 HTTPS 接口（仅 localhost / 127.0.0.1 允许 http:// 调试），不经第三方中转；Web 端存于当前浏览器本地存储，公用设备请用后及时点击「清除已保存凭证」。',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: xzColors.onSecondarySoft,
                                            height: 18 / 12,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp4),
                      Text(
                        '协议类型',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp2),
                      Row(
                        children: ByokProvider.values.map((
                          ByokProvider provider,
                        ) {
                          final bool selected = _provider == provider;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: provider == ByokProvider.openaiCompatible
                                    ? XzSpacing.sp2
                                    : 0,
                              ),
                              child: Semantics(
                                identifier: 'byok-provider-${provider.id}',
                                button: true,
                                selected: selected,
                                container: true,
                                child: InkWell(
                                  onTap: () => _handleSwitchProvider(provider),
                                  borderRadius: BorderRadius.circular(
                                    XzRadius.md,
                                  ),
                                  child: Container(
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? xzColors.primarySoft
                                          : xzColors.card,
                                      borderRadius: BorderRadius.circular(
                                        XzRadius.md,
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? colors.primary
                                            : colors.outlineVariant,
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    child: Text(
                                      provider.label,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: selected
                                                ? xzColors.onPrimarySoft
                                                : colors.onSurface,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: XzSpacing.sp4),
                      Text(
                        isOpenAi
                            ? '接口地址 Base URL（默认强制 https://）'
                            : 'Gemini 接口地址（可选，留空用官方 https 地址）',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        identifier: 'byok-baseurl-input',
                        container: true,
                        child: TextField(
                          key: ValueKey<String>(
                            'byok-baseurl-${_provider.id}-$_formResetTick',
                          ),
                          controller: _baseUrlController,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            hintText: _provider.defaultBaseUrl,
                          ),
                          onChanged: (_) => setState(() {
                            _errorText = null;
                            _feedbackText = null;
                          }),
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp3),
                      Text(
                        '模型名称',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        identifier: 'byok-model-input',
                        container: true,
                        child: TextField(
                          key: ValueKey<String>(
                            'byok-model-${_provider.id}-$_formResetTick',
                          ),
                          controller: _modelController,
                          decoration: InputDecoration(
                            hintText: _provider.modelHint,
                          ),
                          onChanged: (_) => setState(() {
                            _errorText = null;
                            _feedbackText = null;
                          }),
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp3),
                      Text(
                        'API Key',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        identifier: 'byok-apikey-input',
                        container: true,
                        child: TextField(
                          key: ValueKey<String>('byok-apikey-$_formResetTick'),
                          controller: _apiKeyController,
                          obscureText: _obscureKey,
                          decoration: InputDecoration(
                            hintText: '输入你的个人 API Key',
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscureKey = !_obscureKey),
                              icon: Icon(
                                _obscureKey
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                            ),
                          ),
                          onChanged: (_) => setState(() {
                            _errorText = null;
                            _feedbackText = null;
                          }),
                        ),
                      ),
                      const SizedBox(height: XzSpacing.sp3),
                      Semantics(
                        identifier: 'byok-status-text',
                        container: true,
                        child: Text(
                          widget.controller.byokConfig.isReadyForRemote
                              ? '当前模式：${widget.controller.byokConfig.modeBadgeLabel}（网络异常时仍会自动切回本地引擎）'
                              : '当前模式：本地兜底（离线可用，零外部请求）',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      if (_feedbackText != null) ...<Widget>[
                        const SizedBox(height: XzSpacing.sp2),
                        Semantics(
                          identifier: 'byok-feedback-text',
                          container: true,
                          child: Text(
                            _feedbackText!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (_errorText != null) ...<Widget>[
                        const SizedBox(height: XzSpacing.sp2),
                        Semantics(
                          identifier: 'byok-error-text',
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
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(
                  XzSpacing.sp5,
                  XzSpacing.sp3,
                  XzSpacing.sp5,
                  XzSpacing.sp4,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: colors.outlineVariant)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Semantics(
                            identifier: 'byok-disable-button',
                            button: true,
                            container: true,
                            child: FilledButton.tonal(
                              onPressed: _handleSwitchToLocal,
                              style: FilledButton.styleFrom(
                                backgroundColor: colors.surfaceContainerHigh,
                                foregroundColor: colors.onSurface,
                              ),
                              child: const Text('切回本地兜底'),
                            ),
                          ),
                        ),
                        const SizedBox(width: XzSpacing.sp3),
                        Expanded(
                          child: Semantics(
                            identifier: 'byok-save-button',
                            button: true,
                            container: true,
                            child: FilledButton(
                              onPressed: _handleSave,
                              child: const Text('保存并启用'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: XzSpacing.sp2),
                    Semantics(
                      identifier: 'byok-clear-credentials-button',
                      button: true,
                      container: true,
                      child: TextButton.icon(
                        onPressed: _handleClearCredentials,
                        style: TextButton.styleFrom(
                          foregroundColor: colors.error,
                          minimumSize: const Size(double.infinity, 40),
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('清除已保存凭证'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
