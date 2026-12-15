// Renders the PNG app icons from the Hader brand painter (same numbers as
// assets/logo/hader-tile-gradient.svg; rsvg-convert is not installed here).
// Run: flutter test tool/render_icon_test.dart
// then: dart run flutter_launcher_icons   (legacy Android mipmaps + iOS)
// The Android 8+ adaptive icon is the pack's vector XML, not these PNGs.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hader/core/brand/hader_mark.dart';
import 'package:hader/core/theme/app_colors.dart';

/// Full-bleed square (launchers and stores round the corners themselves).
Future<void> _icon(String path, int px) async {
  final double s = px.toDouble();
  final Rect box = Rect.fromLTWH(0, 0, s, s);
  final ui.PictureRecorder rec = ui.PictureRecorder();
  final Canvas c = Canvas(rec)
    ..drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.light.logoA, AppColors.light.logoB],
        ).createShader(box),
    );
  HaderMarkPainter(color: AppColors.onGrad).paint(c, Size.square(s));
  final ui.Image img = await rec.endRecording().toImage(px, px);
  final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  test('render app icons', () async {
    await _icon('assets/icon/icon.png', 1024);
    await _icon('assets/icon/play-store-512.png', 512);
  });
}
