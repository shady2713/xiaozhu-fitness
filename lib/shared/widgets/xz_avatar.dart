import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:path_drawing/path_drawing.dart';

import '../models/fitness_models.dart';

@immutable
class PresetAvatarMeta {
  const PresetAvatarMeta({required this.id, required this.label});

  final String id;
  final String label;
}

const List<PresetAvatarMeta> kPresetAvatars = <PresetAvatarMeta>[
  PresetAvatarMeta(id: 'dawn', label: '晨光'),
  PresetAvatarMeta(id: 'peach', label: '蜜桃'),
  PresetAvatarMeta(id: 'cocoa', label: '可可'),
  PresetAvatarMeta(id: 'kitty', label: '奶油猫'),
  PresetAvatarMeta(id: 'night', label: '晚安'),
  PresetAvatarMeta(id: 'ripple', label: '涟漪'),
];

String presetAvatarLabel(String id) {
  for (final PresetAvatarMeta meta in kPresetAvatars) {
    if (meta.id == id) {
      return meta.label;
    }
  }
  return kPresetAvatars.first.label;
}

class XzAvatar extends StatelessWidget {
  const XzAvatar({super.key, required this.avatar, this.size = 64});

  final AvatarConfig avatar;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Uint8List? customBytes = _tryDecodeCustomBytes(avatar);

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: customBytes != null
            ? Image.memory(
                customBytes,
                fit: BoxFit.cover,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return CustomPaint(
                        painter: _PresetAvatarPainter(
                          presetId: avatar.presetId,
                        ),
                      );
                    },
              )
            : CustomPaint(
                painter: _PresetAvatarPainter(presetId: avatar.presetId),
              ),
      ),
    );
  }

  Uint8List? _tryDecodeCustomBytes(AvatarConfig config) {
    if (!config.isCustom || config.customBase64 == null) {
      return null;
    }
    try {
      return base64Decode(config.customBase64!);
    } on FormatException {
      return null;
    }
  }
}

class _PresetAvatarPainter extends CustomPainter {
  _PresetAvatarPainter({required this.presetId});

  final String presetId;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64.0, size.height / 64.0);

    switch (presetId) {
      case 'peach':
        _paintPeach(canvas);
      case 'cocoa':
        _paintCocoa(canvas);
      case 'kitty':
        _paintKitty(canvas);
      case 'night':
        _paintNight(canvas);
      case 'ripple':
        _paintRipple(canvas);
      case 'dawn':
      default:
        _paintDawn(canvas);
    }

    canvas.restore();
  }

  void _paintDawn(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 64, 64),
      Paint()..color = const Color(0xFFFBE3C8),
    );
    canvas.drawCircle(
      const Offset(32, 34),
      14,
      Paint()..color = const Color(0xFFF08A63),
    );
    canvas.drawPath(
      parseSvgPathData('M0 44c12-9 24-8 34-1s20 6 30-1v22H0z'),
      Paint()..color = const Color(0xFFC46A45),
    );
    canvas.drawPath(
      parseSvgPathData('M0 54c14-7 28-3 40 1s18 1 24-2v11H0z'),
      Paint()..color = const Color(0xFF7C4630),
    );
  }

  void _paintPeach(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 64, 64),
      Paint()..color = const Color(0xFFFFD9CB),
    );
    canvas.drawPath(
      parseSvgPathData(
        'M32 20c14-7 24 6 19 19-4 11-13 15-19 17-6-2-15-6-19-17-5-13 5-26 19-19z',
      ),
      Paint()..color = const Color(0xFFF08A63),
    );
    canvas.drawPath(
      parseSvgPathData('M32 21c-2 11-1 21 0 34'),
      Paint()
        ..color = const Color(0xFFC85F3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      parseSvgPathData('M33 19c1-9 9-12 16-10-2 8-8 12-16 10z'),
      Paint()..color = const Color(0xFF855710),
    );
  }

  void _paintCocoa(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 64, 64),
      Paint()..color = const Color(0xFF6E4C3C),
    );
    canvas.drawPath(
      parseSvgPathData('M16 30h28v13a12 12 0 0 1-12 12h-4a12 12 0 0 1-12-12z'),
      Paint()..color = const Color(0xFFFBEBD0),
    );
    canvas.drawPath(
      parseSvgPathData('M44 33h3a7 7 0 0 1 0 14h-4'),
      Paint()
        ..color = const Color(0xFFFBEBD0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawPath(
      parseSvgPathData('M24 22c-4-5 4-7 0-12M36 22c-4-5 4-7 0-12'),
      Paint()
        ..color = const Color(0xFFF2BE72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintKitty(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 64, 64),
      Paint()..color = const Color(0xFFF2BE72),
    );
    canvas.drawPath(
      parseSvgPathData(
        'M13 36V14l11 9h16l11-9v22c0 11-8 19-19 19s-19-8-19-19z',
      ),
      Paint()..color = const Color(0xFFFFF3E4),
    );
    final Paint eyePaint = Paint()..color = const Color(0xFF2B231E);
    canvas.drawCircle(const Offset(25, 36), 2.6, eyePaint);
    canvas.drawCircle(const Offset(39, 36), 2.6, eyePaint);
    canvas.drawPath(
      parseSvgPathData('M29 43l3 3 3-3z'),
      Paint()..color = const Color(0xFFE8764C),
    );
  }

  void _paintNight(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 64, 64),
      Paint()..color = const Color(0xFF33261F),
    );
    canvas.drawPath(
      parseSvgPathData('M40 14a20 20 0 1 0 12 30A17 17 0 0 1 40 14z'),
      Paint()..color = const Color(0xFFF2BE72),
    );
    final Paint starPaint = Paint()..color = const Color(0xFFFFF3EA);
    canvas.drawCircle(const Offset(49, 18), 2.5, starPaint);
    canvas.drawCircle(const Offset(55, 30), 1.6, starPaint);
    canvas.drawCircle(const Offset(15, 13), 1.8, starPaint);
  }

  void _paintRipple(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 64, 64),
      Paint()..color = const Color(0xFFFCE6DC),
    );
    canvas.drawCircle(
      const Offset(32, 64),
      44,
      Paint()..color = const Color(0xFFF6C9AE),
    );
    canvas.drawCircle(
      const Offset(32, 64),
      31,
      Paint()..color = const Color(0xFFEE9D76),
    );
    canvas.drawCircle(
      const Offset(32, 64),
      18,
      Paint()..color = const Color(0xFFA8462A),
    );
    canvas.drawCircle(
      const Offset(46, 14),
      7,
      Paint()..color = const Color(0xFFF2BE72),
    );
  }

  @override
  bool shouldRepaint(covariant _PresetAvatarPainter oldDelegate) {
    return oldDelegate.presetId != presetId;
  }
}
