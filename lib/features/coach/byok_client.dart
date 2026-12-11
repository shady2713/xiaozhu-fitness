import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../shared/models/fitness_models.dart';
import 'coach_knowledge_and_guardrail.dart';
import 'coach_plan_engine.dart';

enum ByokProvider {
  openaiCompatible(
    id: 'openai',
    label: 'OpenAI 兼容',
    defaultBaseUrl: 'https://api.openai.com/v1',
    defaultModel: 'gpt-4o-mini',
    modelHint: '例如 gpt-4o-mini / deepseek-chat',
  ),
  gemini(
    id: 'gemini',
    label: 'Gemini 原生',
    defaultBaseUrl: 'https://generativelanguage.googleapis.com/v1beta',
    defaultModel: 'gemini-2.5-flash',
    modelHint: '例如 gemini-2.5-flash',
  );

  const ByokProvider({
    required this.id,
    required this.label,
    required this.defaultBaseUrl,
    required this.defaultModel,
    required this.modelHint,
  });

  final String id;
  final String label;
  final String defaultBaseUrl;
  final String defaultModel;
  final String modelHint;

  static ByokProvider fromId(String? id) {
    return ByokProvider.values.firstWhere(
      (ByokProvider item) => item.id == id,
      orElse: () => ByokProvider.openaiCompatible,
    );
  }
}

@immutable
class ByokProviderProfile {
  const ByokProviderProfile({required this.baseUrl, required this.model});

  final String baseUrl;
  final String model;

  bool get hasValues => baseUrl.trim().isNotEmpty || model.trim().isNotEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'baseUrl': baseUrl,
    'model': model,
  };

  factory ByokProviderProfile.fromJson(Map<String, dynamic> json) {
    return ByokProviderProfile(
      baseUrl: json['baseUrl'] is String ? json['baseUrl'] as String : '',
      model: json['model'] is String ? json['model'] as String : '',
    );
  }
}

@immutable
class ByokConfig {
  const ByokConfig({
    required this.enabled,
    required this.provider,
    required this.baseUrl,
    required this.model,
    required this.apiKey,
    this.providerProfiles = const <String, ByokProviderProfile>{},
  });

  const ByokConfig.localFallback()
    : enabled = false,
      provider = ByokProvider.openaiCompatible,
      baseUrl = '',
      model = '',
      apiKey = '',
      providerProfiles = const <String, ByokProviderProfile>{};

  final bool enabled;
  final ByokProvider provider;
  final String baseUrl;
  final String model;
  final String apiKey;
  final Map<String, ByokProviderProfile> providerProfiles;

  static bool isAllowedEndpointUri(Uri? uri) {
    if (uri == null || uri.host.isEmpty) {
      return false;
    }
    final String scheme = uri.scheme.toLowerCase();
    if (scheme == 'https') {
      return true;
    }
    if (scheme == 'http') {
      final String host = uri.host.toLowerCase();
      return host == 'localhost' || host == '127.0.0.1' || host == '::1';
    }
    return false;
  }

  static String? validateBaseUrl(
    String rawBaseUrl, {
    required ByokProvider provider,
  }) {
    final String trimmed = rawBaseUrl.trim();
    if (trimmed.isEmpty) {
      if (provider == ByokProvider.gemini) {
        return null;
      }
      return '请填写合法的 Base URL（须使用 https://，本地调试仅允许 localhost / 127.0.0.1 使用 http://）';
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) {
      return '接口地址格式无效，请填写完整域名（例如 ${provider.defaultBaseUrl}）';
    }
    final String scheme = uri.scheme.toLowerCase();
    if (scheme == 'http' && !isAllowedEndpointUri(uri)) {
      return '安全限制：非本机地址禁止使用明文 http://，请改用 https://（仅 localhost / 127.0.0.1 允许 http:// 调试）';
    }
    if (scheme != 'https' && scheme != 'http') {
      return '接口地址须使用 https://（仅 localhost / 127.0.0.1 允许 http:// 调试）';
    }
    return null;
  }

  String get effectiveBaseUrl {
    final String trimmed = baseUrl.trim();
    if (trimmed.isEmpty && provider == ByokProvider.gemini) {
      return ByokProvider.gemini.defaultBaseUrl;
    }
    return trimmed;
  }

  bool get isReadyForRemote =>
      enabled &&
      apiKey.trim().isNotEmpty &&
      model.trim().isNotEmpty &&
      validateBaseUrl(baseUrl, provider: provider) == null;

  String get modeBadgeLabel =>
      isReadyForRemote ? 'BYOK · ${provider.label}' : '本地兜底';

  ByokProviderProfile? savedProfileFor(ByokProvider target) {
    final ByokProviderProfile? stored = providerProfiles[target.id];
    if (stored != null && stored.hasValues) {
      return stored;
    }
    if (target == provider &&
        (baseUrl.trim().isNotEmpty || model.trim().isNotEmpty)) {
      return ByokProviderProfile(baseUrl: baseUrl.trim(), model: model.trim());
    }
    return null;
  }

  ByokProviderProfile resolvedProfileFor(ByokProvider target) {
    final ByokProviderProfile? stored = savedProfileFor(target);
    return ByokProviderProfile(
      baseUrl: stored != null && stored.baseUrl.trim().isNotEmpty
          ? stored.baseUrl.trim()
          : target.defaultBaseUrl,
      model: stored != null && stored.model.trim().isNotEmpty
          ? stored.model.trim()
          : target.defaultModel,
    );
  }

  ByokConfig switchProvider(ByokProvider nextProvider) {
    if (nextProvider == provider) {
      return this;
    }
    final Map<String, ByokProviderProfile> updatedProfiles =
        Map<String, ByokProviderProfile>.from(providerProfiles);
    if (baseUrl.trim().isNotEmpty || model.trim().isNotEmpty) {
      updatedProfiles[provider.id] = ByokProviderProfile(
        baseUrl: baseUrl.trim(),
        model: model.trim(),
      );
    }
    final ByokProviderProfile nextProfile = resolvedProfileFor(nextProvider);
    return copyWith(
      provider: nextProvider,
      baseUrl: nextProfile.baseUrl,
      model: nextProfile.model,
      providerProfiles: Map<String, ByokProviderProfile>.unmodifiable(
        updatedProfiles,
      ),
    );
  }

  ByokConfig copyWith({
    bool? enabled,
    ByokProvider? provider,
    String? baseUrl,
    String? model,
    String? apiKey,
    Map<String, ByokProviderProfile>? providerProfiles,
  }) {
    return ByokConfig(
      enabled: enabled ?? this.enabled,
      provider: provider ?? this.provider,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      apiKey: apiKey ?? this.apiKey,
      providerProfiles: providerProfiles ?? this.providerProfiles,
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, ByokProviderProfile> mergedProfiles =
        Map<String, ByokProviderProfile>.from(providerProfiles);
    if (baseUrl.trim().isNotEmpty || model.trim().isNotEmpty) {
      mergedProfiles[provider.id] = ByokProviderProfile(
        baseUrl: baseUrl.trim(),
        model: model.trim(),
      );
    }
    return <String, dynamic>{
      'enabled': enabled,
      'provider': provider.id,
      'baseUrl': baseUrl,
      'model': model,
      'apiKey': apiKey,
      'providerProfiles': mergedProfiles.map(
        (String key, ByokProviderProfile value) =>
            MapEntry<String, dynamic>(key, value.toJson()),
      ),
    };
  }

  factory ByokConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ByokConfig.localFallback();
    }
    final Map<String, ByokProviderProfile> parsedProfiles =
        <String, ByokProviderProfile>{};
    final Object? rawProfiles = json['providerProfiles'];
    if (rawProfiles is Map<String, dynamic>) {
      rawProfiles.forEach((String key, dynamic value) {
        if (value is Map<String, dynamic>) {
          final ByokProviderProfile profile = ByokProviderProfile.fromJson(
            value,
          );
          if (profile.hasValues) {
            parsedProfiles[key] = profile;
          }
        }
      });
    }
    final ByokProvider provider = ByokProvider.fromId(
      json['provider']?.toString(),
    );
    final String baseUrl = json['baseUrl'] is String
        ? json['baseUrl'] as String
        : '';
    final String model = json['model'] is String ? json['model'] as String : '';
    if (!parsedProfiles.containsKey(provider.id) &&
        (baseUrl.trim().isNotEmpty || model.trim().isNotEmpty)) {
      parsedProfiles[provider.id] = ByokProviderProfile(
        baseUrl: baseUrl.trim(),
        model: model.trim(),
      );
    }
    return ByokConfig(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : false,
      provider: provider,
      baseUrl: baseUrl,
      model: model,
      apiKey: json['apiKey'] is String ? json['apiKey'] as String : '',
      providerProfiles: Map<String, ByokProviderProfile>.unmodifiable(
        parsedProfiles,
      ),
    );
  }
}

@immutable
class ByokReplyOutcome {
  const ByokReplyOutcome({
    required this.paragraphs,
    required this.sourceLabel,
    this.draft,
  });

  final List<String> paragraphs;
  final String sourceLabel;
  final PlanDraft? draft;
}

class ByokLlmClient {
  ByokLlmClient({
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _httpClient = httpClient,
       _ownsClient = httpClient == null;

  http.Client? _httpClient;
  final bool _ownsClient;
  final Duration timeout;

  http.Client get _client => _httpClient ??= http.Client();

  void close() {
    if (_ownsClient) {
      _httpClient?.close();
      _httpClient = null;
    }
  }

  Future<ByokReplyOutcome?> ask({
    required ByokConfig config,
    required String query,
    required UserProfile profile,
    required List<KnowledgeRetrievalHit> ragHits,
    required bool isPlanRequest,
    required Set<int> completedDays,
    String? recentFeeling,
    String? exerciseContextNote,
    String? latestWorkoutSummary,
  }) async {
    if (!config.isReadyForRemote) {
      return null;
    }

    final String systemPrompt = CoachGuardrail.buildSystemPrompt(
      profile: profile,
      ragHits: ragHits,
      requirePlanJson: isPlanRequest,
      allowedExerciseSpecs: isPlanRequest
          ? CoachPlanEngine.buildWhitelistSpecs(profile)
          : const <String>[],
      recentFeeling: recentFeeling,
      latestWorkoutSummary: latestWorkoutSummary,
    );

    final List<String> userPromptParts = <String>[];
    if (exerciseContextNote != null && exerciseContextNote.isNotEmpty) {
      userPromptParts.add('【当前关注的动作】$exerciseContextNote');
    }
    if (latestWorkoutSummary != null &&
        latestWorkoutSummary.trim().isNotEmpty &&
        CoachGuardrail.isWorkoutReviewQuery(query)) {
      userPromptParts.add('【待复盘的最近一次训练】${latestWorkoutSummary.trim()}');
    }
    final String userPrompt = userPromptParts.isEmpty
        ? query
        : '${userPromptParts.join('\n')}\n用户提问：$query';

    try {
      final String? rawText = config.provider == ByokProvider.gemini
          ? await _callGemini(
              config: config,
              systemPrompt: systemPrompt,
              userPrompt: userPrompt,
            )
          : await _callOpenAiCompatible(
              config: config,
              systemPrompt: systemPrompt,
              userPrompt: userPrompt,
            );

      if (rawText == null || rawText.trim().isEmpty) {
        return null;
      }

      final String sourceSuffix = ragHits.isNotEmpty
          ? ' + 本地知识库 ${ragHits.first.entry.id}'
          : '';
      final String sourceLabel =
          'BYOK · ${config.provider.label}（${config.model.trim()}）$sourceSuffix';

      if (isPlanRequest) {
        final Map<String, dynamic>? decoded = _extractJsonObject(rawText);
        if (decoded == null) {
          return null;
        }
        final ValidatedDraftResult validated =
            CoachPlanEngine.validateAndSanitizeRemoteDraft(
              payload: decoded,
              profile: profile,
              completedDays: completedDays,
              request: query,
              recentFeeling: recentFeeling,
              remoteSourceLabel: sourceLabel,
            );
        if (validated.usedLocalFallback) {
          return null;
        }
        final String replyLine =
            decoded['reply'] is String &&
                (decoded['reply'] as String).trim().isNotEmpty
            ? (decoded['reply'] as String).trim()
            : '已按你的档案与护关节限制排好本周草案，可先微调再确认应用。';
        return ByokReplyOutcome(
          paragraphs: <String>[
            replyLine,
            if (validated.draft.sanitizedNote != null)
              validated.draft.sanitizedNote!,
          ],
          sourceLabel: sourceLabel,
          draft: validated.draft,
        );
      }

      final List<String> lines = rawText
          .trim()
          .split(RegExp(r'\n+'))
          .map((String s) => s.trim())
          .where((String s) => s.isNotEmpty)
          .toList(growable: false);
      if (lines.isEmpty) {
        return null;
      }
      return ByokReplyOutcome(paragraphs: lines, sourceLabel: sourceLabel);
    } on Object {
      // Seamless fail-safe fallback to deterministic local RAG/plan engine.
      return null;
    }
  }

  Future<String?> _callOpenAiCompatible({
    required ByokConfig config,
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final Uri? endpoint = _resolveOpenAiEndpoint(config.baseUrl);
    if (endpoint == null) {
      return null;
    }

    final http.Response response = await _client
        .post(
          endpoint,
          headers: <String, String>{
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${config.apiKey.trim()}',
          },
          body: jsonEncode(<String, dynamic>{
            'model': config.model.trim(),
            'temperature': 0.4,
            'messages': <Map<String, String>>[
              <String, String>{'role': 'system', 'content': systemPrompt},
              <String, String>{'role': 'user', 'content': userPrompt},
            ],
          }),
        )
        .timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    final Object? choices = decoded['choices'];
    if (choices is! List<dynamic> || choices.isEmpty) {
      return null;
    }
    final Object? first = choices.first;
    if (first is! Map<String, dynamic>) {
      return null;
    }
    final Object? message = first['message'];
    if (message is Map<String, dynamic> && message['content'] is String) {
      return message['content'] as String;
    }
    return null;
  }

  Future<String?> _callGemini({
    required ByokConfig config,
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final String base = config.baseUrl.trim().isEmpty
        ? ByokProvider.gemini.defaultBaseUrl
        : config.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final String model = Uri.encodeComponent(config.model.trim());
    final Uri? endpoint = Uri.tryParse('$base/models/$model:generateContent');
    if (!ByokConfig.isAllowedEndpointUri(endpoint)) {
      return null;
    }

    final http.Response response = await _client
        .post(
          endpoint!,
          headers: <String, String>{
            'Content-Type': 'application/json',
            'x-goog-api-key': config.apiKey.trim(),
          },
          body: jsonEncode(<String, dynamic>{
            'system_instruction': <String, dynamic>{
              'parts': <Map<String, String>>[
                <String, String>{'text': systemPrompt},
              ],
            },
            'contents': <Map<String, dynamic>>[
              <String, dynamic>{
                'role': 'user',
                'parts': <Map<String, String>>[
                  <String, String>{'text': userPrompt},
                ],
              },
            ],
          }),
        )
        .timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final Object? decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    final Object? candidates = decoded['candidates'];
    if (candidates is! List<dynamic> || candidates.isEmpty) {
      return null;
    }
    final Object? first = candidates.first;
    if (first is! Map<String, dynamic>) {
      return null;
    }
    final Object? content = first['content'];
    if (content is! Map<String, dynamic>) {
      return null;
    }
    final Object? parts = content['parts'];
    if (parts is! List<dynamic> || parts.isEmpty) {
      return null;
    }
    final StringBuffer buffer = StringBuffer();
    for (final Object? part in parts) {
      if (part is Map<String, dynamic> && part['text'] is String) {
        if (buffer.isNotEmpty) {
          buffer.writeln();
        }
        buffer.write(part['text'] as String);
      }
    }
    return buffer.isEmpty ? null : buffer.toString();
  }

  static Uri? _resolveOpenAiEndpoint(String rawBaseUrl) {
    final String trimmed = rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) {
      return null;
    }
    final String url = trimmed.endsWith('/chat/completions')
        ? trimmed
        : '$trimmed/chat/completions';
    final Uri? uri = Uri.tryParse(url);
    if (!ByokConfig.isAllowedEndpointUri(uri)) {
      return null;
    }
    return uri;
  }

  static Map<String, dynamic>? _extractJsonObject(String rawText) {
    final String stripped = rawText
        .trim()
        .replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\s*```$', multiLine: true), '')
        .trim();
    final int start = stripped.indexOf('{');
    final int end = stripped.lastIndexOf('}');
    if (start < 0 || end <= start) {
      return null;
    }
    try {
      final Object? parsed = jsonDecode(stripped.substring(start, end + 1));
      if (parsed is Map<String, dynamic>) {
        return parsed;
      }
      return null;
    } on FormatException {
      return null;
    }
  }
}
