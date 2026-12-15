import 'dart:io';

import 'package:hader/core/theme/app_colors.dart';
import 'package:hader/core/theme/app_theme.dart';
import 'package:hader/core/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Real fonts so goldens look like the app (tests use a box font otherwise).
Future<void> _loadFonts() async {
  for (final (String family, String file) in <(String, String)>[
    ('Inter', 'Inter'),
    ('PlexArabic', 'IBMPlexSansArabic'),
  ]) {
    final FontLoader loader = FontLoader(family);
    for (final int w in <int>[400, 500, 600, 700]) {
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
  final FontLoader icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Widget _app(AppColors c, Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildAppTheme(c, arabic: false),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

BoxDecoration _decorationOf(WidgetTester t, String label) {
  final Container box = t.widget<Container>(
    find.ancestor(of: find.text(label), matching: find.byType(Container)).last,
  );
  return box.decoration! as BoxDecoration;
}

void main() {
  setUpAll(_loadFonts);

  for (final (String name, AppColors c) in <(String, AppColors)>[
    ('light', AppColors.light),
    ('dark', AppColors.dark),
  ]) {
    group(name, () {
      testWidgets('button states: glow only when enabled', (t) async {
        await t.binding.setSurfaceSize(const Size(360, 520));
        await t.pumpWidget(
          _app(
            c,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppButton(label: 'Filled', onPressed: () {}),
                const SizedBox(height: 10),
                const AppButton(label: 'Disabled', onPressed: null),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Tonal',
                  kind: ButtonKind.tonal,
                  onPressed: () {},
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Reject',
                  kind: ButtonKind.danger,
                  icon: Icons.close_rounded,
                  onPressed: () {},
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Delete',
                  kind: ButtonKind.dangerSolid,
                  onPressed: () {},
                ),
                const SizedBox(height: 10),
                AppButton(label: 'Saving', loading: true, onPressed: () {}),
              ],
            ),
          ),
        );
        final BoxDecoration filled = _decorationOf(t, 'Filled');
        expect(filled.boxShadow, <BoxShadow>[c.glowShadow]);
        expect(filled.gradient, isNotNull);
        final BoxDecoration disabled = _decorationOf(t, 'Disabled');
        expect(disabled.boxShadow, isNull);
        expect(disabled.color, c.disabledBg);
        final BoxDecoration reject = _decorationOf(t, 'Reject');
        expect(reject.border, Border.all(color: c.danger, width: 1.2));
        expect(_decorationOf(t, 'Delete').color, c.danger);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/buttons_$name.png'),
        );
      });

      testWidgets('error field uses danger border, icon and text', (t) async {
        await t.binding.setSurfaceSize(const Size(360, 160));
        await t.pumpWidget(
          _app(
            c,
            LabeledField(
              label: 'Email',
              controller: TextEditingController(text: 'omar.ali@x.com'),
              icon: Icons.mail_outline_rounded,
              errorText: 'This email is already in use.',
            ),
          ),
        );
        final InputDecoration deco = t
            .widget<TextField>(find.byType(TextField))
            .decoration!;
        expect(deco.errorText, isNotNull);
        final Icon prefix = deco.prefixIcon! as Icon;
        expect(prefix.color, c.danger);
        final Text msg = t.widget<Text>(
          find.text('This email is already in use.'),
        );
        expect(msg.style!.color, c.danger);
        final OutlineInputBorder border =
            Theme.of(
                  t.element(find.byType(TextField)),
                ).inputDecorationTheme.errorBorder!
                as OutlineInputBorder;
        expect(border.borderSide, BorderSide(color: c.danger, width: 1.5));
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/error_field_$name.png'),
        );
      });

      testWidgets('status badges always show icon and word', (t) async {
        await t.binding.setSurfaceSize(const Size(360, 120));
        await t.pumpWidget(
          _app(
            c,
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                StatusBadge(
                  label: 'Pending',
                  icon: Icons.hourglass_empty_rounded,
                ),
                StatusBadge(label: 'Late 7 min', icon: Icons.schedule_rounded),
                StatusBadge(
                  label: 'Rejected',
                  icon: Icons.cancel_outlined,
                  tone: Tone.danger,
                ),
              ],
            ),
          ),
        );
        expect(find.byType(Icon), findsNWidgets(3));
        final Text rejected = t.widget<Text>(find.text('Rejected'));
        expect(rejected.style!.color, c.danger);
        final Text late = t.widget<Text>(find.text('Late 7 min'));
        expect(late.style!.color, c.textPrimary); // Late is neutral, not red.
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/badges_$name.png'),
        );
      });

      testWidgets('hero has two decor circles hidden from a11y', (t) async {
        await t.binding.setSurfaceSize(const Size(360, 220));
        await t.pumpWidget(
          _app(
            c,
            const HeroBox(
              child: SizedBox(
                height: 120,
                child: Text(
                  'Welcome back',
                  style: TextStyle(color: AppColors.onHero, fontSize: 24),
                ),
              ),
            ),
          ),
        );
        final Iterable<Container> circles = t
            .widgetList<Container>(find.byType(Container))
            .where(
              (Container w) =>
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).shape == BoxShape.circle,
            );
        expect(
          circles.map((Container w) => (w.decoration! as BoxDecoration).color),
          <Color>[AppColors.heroDecor1, AppColors.heroDecor2],
        );
        expect(
          find.descendant(
            of: find.byType(HeroBox),
            matching: find.byType(ExcludeSemantics),
          ),
          findsNWidgets(2),
        );
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/hero_$name.png'),
        );
      });
    });
  }
}
