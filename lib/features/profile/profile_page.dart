import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/shell_controller.dart';
import '../../shared/models/fitness_models.dart';
import '../../shared/widgets/xz_avatar.dart';
import '../../shared/widgets/xz_option_widgets.dart';
import '../plan/plan_manager_page.dart';
import 'byok_sheet.dart';
import 'profile_sheets.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.controller, this.pickImageBytes});

  final ShellController controller;
  final AvatarImageBytesPicker? pickImageBytes;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final UserProfile profile = controller.profile;
    final double bmi = profile.bmi;
    final String heightDisplay =
        profile.heightCm == profile.heightCm.roundToDouble()
        ? profile.heightCm.round().toString()
        : profile.heightCm.toStringAsFixed(1);
    final String avatarTag = profile.avatar.isCustom
        ? '自定义照片'
        : presetAvatarLabel(profile.avatar.presetId);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        XzSpacing.sp5,
        XzSpacing.sp2,
        XzSpacing.sp5,
        120,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: XzSpacing.sp2),
            child: Semantics(
              identifier: 'page-title-profile',
              header: true,
              container: true,
              child: Text('我的', style: theme.textTheme.headlineLarge),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: XzSpacing.sp3),
            child: Column(
              children: <Widget>[
                Semantics(
                  identifier: 'profile-avatar-button',
                  label: '更换头像、昵称和签名，当前头像：$avatarTag',
                  button: true,
                  container: true,
                  child: GestureDetector(
                    onTap: () => showAvatarProfileSheet(
                      context,
                      controller: controller,
                      pickImageBytes: pickImageBytes,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                colors.secondaryContainer,
                                colors.primaryContainer,
                              ],
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.surface,
                            ),
                            child: XzAvatar(avatar: profile.avatar, size: 108),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 4,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.inverseSurface,
                              border: Border.all(
                                color: colors.surface,
                                width: 3,
                              ),
                            ),
                            child: Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                              color: colors.onInverseSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: XzSpacing.sp3),
                Semantics(
                  identifier: 'profile-nickname',
                  container: true,
                  child: Text(
                    profile.nickname,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 2),
                Semantics(
                  identifier: 'profile-signature',
                  container: true,
                  child: Text(
                    profile.signature.isEmpty ? '慢慢来，也很快' : profile.signature,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: XzSpacing.sp2),
          Semantics(
            identifier: 'profile-metrics',
            container: true,
            child: IntrinsicHeight(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _FramelessMetricTile(
                      semanticsId: 'metric-height',
                      value: heightDisplay,
                      label: '身高 cm',
                      onTap: () =>
                          showBodyMetricsSheet(context, controller: controller),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: colors.outlineVariant,
                  ),
                  Expanded(
                    child: _FramelessMetricTile(
                      semanticsId: 'metric-weight',
                      value: profile.weightKg.toStringAsFixed(1),
                      label: '体重 kg',
                      onTap: () =>
                          showBodyMetricsSheet(context, controller: controller),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: colors.outlineVariant,
                  ),
                  Expanded(
                    child: _FramelessMetricTile(
                      semanticsId: 'metric-bmi',
                      value: bmi.toStringAsFixed(1),
                      label: 'BMI · ${profile.bmiLabel}',
                      onTap: () =>
                          showBodyMetricsSheet(context, controller: controller),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const XzSectionHeader(title: '训练档案'),
          XzGroupedCard(
            children: <Widget>[
              _ProfileActionRow(
                semanticsId: 'profile-my-plan-row',
                icon: Icons.calendar_month_rounded,
                title: '我的训练计划',
                value: controller.weeklySchedule.summaryLabel,
                onTap: () => unawaited(
                  openPlanManagerPage(context, controller: controller),
                ),
              ),
              _ProfileActionRow(
                semanticsId: 'profile-row-goal',
                icon: Icons.track_changes_rounded,
                title: '目标与强度',
                value: '${profile.goal.label} · ${profile.intensity.label}',
                onTap: () =>
                    showGoalIntensitySheet(context, controller: controller),
              ),
              _ProfileActionRow(
                semanticsId: 'profile-row-limitations',
                icon: Icons.shield_outlined,
                title: '身体限制与护关节',
                value: profile.limitationSummary,
                onTap: () =>
                    showLimitationsSheet(context, controller: controller),
              ),
              _ProfileActionRow(
                semanticsId: 'profile-row-equipment',
                icon: Icons.fitness_center_rounded,
                title: '我的器材',
                value: profile.equipmentCountLabel,
                onTap: () =>
                    showEquipmentSheet(context, controller: controller),
              ),
              _ProfileActionRow(
                semanticsId: 'profile-row-onboarding',
                icon: Icons.route_rounded,
                title: '重新走 4 步引导',
                onTap: controller.startOnboarding,
              ),
            ],
          ),
          const XzSectionHeader(title: '外观与偏好'),
          XzGroupedCard(
            children: <Widget>[
              _ProfileSwitchRow(
                semanticsId: 'profile-dark-mode-switch',
                statusSemanticsId: 'profile-dark-mode-status',
                icon: Icons.dark_mode_outlined,
                title: '深色外观模式',
                subtitle: controller.isDarkMode ? '当前：深色暖可可' : '当前：浅色晨光白',
                value: controller.isDarkMode,
                onChanged: controller.toggleDarkMode,
              ),
              _ProfileSwitchRow(
                semanticsId: 'profile-rest-sound-switch',
                icon: Icons.notifications_active_outlined,
                title: '组间休息提示音',
                subtitle: controller.restSoundEnabled ? '休息结束轻提示' : '已静音',
                value: controller.restSoundEnabled,
                onChanged: controller.toggleRestSound,
              ),
            ],
          ),
          const XzSectionHeader(title: 'AI 私教服务'),
          XzGroupedCard(
            children: <Widget>[
              _ProfileActionRow(
                semanticsId: 'profile-row-byok',
                icon: Icons.vpn_key_outlined,
                title: 'AI 大模型 BYOK 配置',
                value: controller.byokConfig.modeBadgeLabel,
                onTap: () =>
                    showByokConfigSheet(context, controller: controller),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FramelessMetricTile extends StatelessWidget {
  const _FramelessMetricTile({
    required this.semanticsId,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final String semanticsId;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      identifier: semanticsId,
      button: true,
      container: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(XzRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                value,
                style: xzTabular(theme.textTheme.headlineLarge).copyWith(
                  fontSize: 28,
                  height: 34 / 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: theme.textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileActionRow extends StatelessWidget {
  const _ProfileActionRow({
    required this.semanticsId,
    required this.icon,
    required this.title,
    this.value,
    required this.onTap,
  });

  final String semanticsId;
  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Semantics(
      identifier: semanticsId,
      button: true,
      container: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: XzSpacing.sp4,
              vertical: 10,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(XzRadius.sm),
                  ),
                  child: Icon(icon, size: 20, color: colors.tertiary),
                ),
                const SizedBox(width: XzSpacing.sp3),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (value != null && value!.isNotEmpty) ...<Widget>[
                  const SizedBox(width: XzSpacing.sp2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 156),
                    child: Text(
                      value!,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileSwitchRow extends StatelessWidget {
  const _ProfileSwitchRow({
    required this.semanticsId,
    this.statusSemanticsId,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String semanticsId;
  final String? statusSemanticsId;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final Widget subtitleWidget = Text(
      subtitle,
      style: theme.textTheme.bodySmall,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: XzSpacing.sp4,
          vertical: 10,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(XzRadius.sm),
              ),
              child: Icon(icon, size: 20, color: colors.tertiary),
            ),
            const SizedBox(width: XzSpacing.sp3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: theme.textTheme.titleSmall),
                  if (statusSemanticsId != null)
                    Semantics(
                      identifier: statusSemanticsId,
                      container: true,
                      child: subtitleWidget,
                    )
                  else
                    subtitleWidget,
                ],
              ),
            ),
            Semantics(
              identifier: semanticsId,
              toggled: value,
              container: true,
              child: Switch(value: value, onChanged: onChanged),
            ),
          ],
        ),
      ),
    );
  }
}
