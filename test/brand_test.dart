import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hader/core/brand/hader_mark.dart';
import 'package:hader/core/theme/app_colors.dart';
import 'package:hader/core/theme/app_theme.dart';

Future<void> _loadFonts() async {
  for (final (String family, String file) in <(String, String)>[
    ('Inter', 'Inter'),
    ('PlexArabic', 'IBMPlexSansArabic'),
  ]) {
    final FontLoader loader = FontLoader(family);
    for (final int w in <int>[400, 700]) {
      loader.addFont(
        Future<ByteData>.value(
          ByteData.sublistView(
            File('assets/fonts/$file-$w.ttf').readAsBytesSync(),
          ),
        ),
      );
    }
    await loader.load();
  }
}

Widget _app(AppColors c, Widget child, {MediaQueryData? media}) {
  final Widget app = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(c, arabic: false),
    home: Scaffold(body: child),
  );
  return media == null ? app : MediaQuery(data: media, child: app);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('HaderMark paints at 32, 48 and 64', (t) async {
    await t.pumpWidget(
      _app(
        AppColors.light,
        const Row(
          children: <Widget>[
            HaderMark(size: 32),
            HaderMark(size: 48),
            HaderMark(size: 64),
          ],
        ),
      ),
    );
    final Iterable<Size> sizes = t
        .widgetList<HaderMark>(find.byType(HaderMark))
        .map((HaderMark m) => t.getSize(find.byWidget(m)));
    expect(sizes, <Size>[
      const Size.square(32),
      const Size.square(48),
      const Size.square(64),
    ]);
  });

  for (final (String name, AppColors c) in <(String, AppColors)>[
    ('light', AppColors.light),
    ('dark', AppColors.dark),
  ]) {
    testWidgets('brand sizes golden ($name)', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 300));
      await t.pumpWidget(
        _app(
          c,
          RepaintBoundary(
            child: ColoredBox(
              color: c.background,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Row(
                      spacing: 12,
                      children: <Widget>[
                        HaderTile(size: 96),
                        HaderTile(size: 96, white: true),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Navy mark on the page, white mark on a gradient tile.
                    Row(
                      spacing: 12,
                      children: <Widget>[
                        for (final double s in <double>[32, 48, 64])
                          HaderMark(size: s, color: AppColors.heroInk),
                        for (final double s in <double>[32, 48, 64])
                          HaderTile(size: s),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('goldens/brand_$name.png'),
      );
      await t.binding.setSurfaceSize(null);
    });
  }

  testWidgets('HaderSplash calls onDone after its 1500 ms', (t) async {
    int done = 0;
    await t.pumpWidget(
      _app(
        AppColors.light,
        HaderSplash(name: 'Hader', nameAr: 'حاضر', onDone: () => done++),
      ),
    );
    await t.pump(const Duration(milliseconds: 1400));
    expect(done, 0);
    await t.pump(const Duration(milliseconds: 200));
    expect(done, 1);
  });

  testWidgets('HaderSplash with reduced motion: final frame, onDone at once', (
    t,
  ) async {
    int done = 0;
    await t.pumpWidget(
      _app(
        AppColors.light,
        HaderSplash(name: 'Hader', nameAr: 'حاضر', onDone: () => done++),
        media: const MediaQueryData(disableAnimations: true),
      ),
    );
    await t.pump(); // the first frame's post-frame callback has run
    expect(done, 1);
    expect(find.text('حاضر'), findsOneWidget);
    final Opacity name = t.widget<Opacity>(
      find.ancestor(of: find.text('حاضر'), matching: find.byType(Opacity)),
    );
    expect(name.opacity, 1);
  });

  testWidgets('HaderSplash fits 360 dp at 130% text', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    await t.pumpWidget(
      _app(
        AppColors.light,
        HaderSplash(name: 'Hader', nameAr: 'حاضر', onDone: () {}),
        media: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(1.3),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 1600));
    expect(t.takeException(), isNull); // no overflow
    await t.binding.setSurfaceSize(null);
  });
}
