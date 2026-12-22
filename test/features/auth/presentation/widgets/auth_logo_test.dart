import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fix_up_moto/core/constants/asset_constants.dart';
import 'package:fix_up_moto/features/auth/presentation/widgets/auth_logo.dart';

/// An asset bundle where only the logo fails to load (the rest, such as the
/// asset manifest Flutter needs to resolve images, comes from the real one), to
/// test the fallback.
class _BrokenBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    if (key == AssetConstants.logo) {
      return Future<ByteData>.error(FlutterError('Unable to load asset: $key'));
    }
    return rootBundle.load(key);
  }
}

/// [AuthLogo] in a page with 24 px of padding, at the start edge unless
/// [center] is set. [width] is left out to use the logo's own default.
Future<void> pumpLogo(
  WidgetTester tester, {
  double? width,
  bool center = false,
  AssetBundle? bundle,
  bool disableAnimations = false,
}) {
  final logo = width == null ? const AuthLogo() : AuthLogo(width: width);

  return tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          devicePixelRatio: 3,
          disableAnimations: disableAnimations,
        ),
        child: DefaultAssetBundle(
          bundle: bundle ?? rootBundle,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              // Full width, so the Column has room to place the logo in it.
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: center
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [logo],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The real PNG's pixel size, the rectangle its artwork (the white and yellow
/// pixels, as opposed to the flat red field) spans, and whether its top-left
/// corner is the opaque brand red — all read from the bundled file itself.
Future<({Size size, Rect ink, bool cornerIsOpaqueRed})> measureLogo(
  WidgetTester tester,
) async {
  final data = await rootBundle.load(AssetConstants.logo);
  return (await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;
    final bytes = (await image.toByteData())!;

    int channel(int x, int y, int c) =>
        bytes.getUint8((y * image.width + x) * 4 + c);

    var left = image.width, top = image.height, right = 0, bottom = 0;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        // Red is (245, 3, 2): white and yellow both have a high green.
        if (channel(x, y, 1) > 80) {
          if (x < left) left = x;
          if (x >= right) right = x + 1;
          if (y < top) top = y;
          if (y >= bottom) bottom = y + 1;
        }
      }
    }
    return (
      size: Size(image.width.toDouble(), image.height.toDouble()),
      ink: Rect.fromLTRB(
        left.toDouble(),
        top.toDouble(),
        right.toDouble(),
        bottom.toDouble(),
      ),
      cornerIsOpaqueRed:
          channel(0, 0, 3) == 255 &&
          (channel(0, 0, 0) - 245).abs() < 6 &&
          channel(0, 0, 1) < 12 &&
          channel(0, 0, 2) < 12,
    );
  }))!;
}

void main() {
  final image = find.byKey(const Key('auth-logo-image'));
  final box = find.byKey(const Key('auth-logo-box'));

  testWidgets('shows the My FixUp Call logo from AssetConstants', (
    tester,
  ) async {
    await pumpLogo(tester);
    await tester.pumpAndSettle();

    // Unwrap the ResizeImage that cacheWidth adds.
    var provider = tester.widget<Image>(image).image;
    if (provider is ResizeImage) provider = provider.imageProvider;

    expect((provider as AssetImage).assetName, AssetConstants.logo);
    expect(AssetConstants.logo, endsWith('my_fixup_call_logo.png'));
  });

  testWidgets('is labelled for screen readers', (tester) async {
    await pumpLogo(tester);
    await tester.pumpAndSettle();

    expect(tester.widget<Image>(image).semanticLabel, 'My FixUp Call');
  });

  testWidgets('decodes at the size it is drawn, not whatever the file is', (
    tester,
  ) async {
    await pumpLogo(tester);
    await tester.pumpAndSettle();

    final provider = tester.widget<Image>(image).image as ResizeImage;
    // The square is drawn 144 logical px wide: 144 * 3 (pixel ratio).
    expect(provider.width, 432);
  });

  group('the file itself', () {
    testWidgets('is an opaque 1082x1082 red square, as the crop assumes', (
      tester,
    ) async {
      final logo = await measureLogo(tester);

      expect(logo.size, const Size(1082, 1082));
      expect(logo.cornerIsOpaqueRed, isTrue);
    });

    testWidgets('has its artwork centred, with the same margin at the sides '
        'as the crop leaves above and below', (tester) async {
      final logo = await measureLogo(tester);

      // Centred both ways, give or take a few pixels.
      expect(logo.ink.center.dx, closeTo(logo.size.width / 2, 4));
      expect(logo.ink.center.dy, closeTo(logo.size.height / 2, 4));

      // The crop keeps the full width and heightFactor of the height.
      final windowHeight = logo.size.height * AuthLogo.heightFactor;
      final sideMargin = logo.ink.left;
      final verticalMargin = (windowHeight - logo.ink.height) / 2;
      expect(verticalMargin, closeTo(sideMargin, 4));
    });
  });

  // The default is the size it was first used at; the others include sizes the
  // welcome and login screens draw it at.
  for (final width in [144.0, 200.0, 260.0]) {
    group('drawn $width px wide', () {
      testWidgets('is a window onto the square, not the whole of it', (
        tester,
      ) async {
        await pumpLogo(tester, width: width);
        await tester.pumpAndSettle();

        expect(
          tester.getSize(box),
          Size(width, width * AuthLogo.heightFactor),
        );
      });

      testWidgets('contains all of the artwork, without cutting it off', (
        tester,
      ) async {
        final logo = await measureLogo(tester);
        await pumpLogo(tester, width: width);
        await tester.pumpAndSettle();

        // Where the artwork lands on screen: the square's rect, scaled.
        final canvas = tester.getRect(image);
        final scale = canvas.width / logo.size.width;
        final artwork = Rect.fromLTRB(
          canvas.left + logo.ink.left * scale,
          canvas.top + logo.ink.top * scale,
          canvas.left + logo.ink.right * scale,
          canvas.top + logo.ink.bottom * scale,
        );
        final window = tester.getRect(box);

        expect(
          window.contains(artwork.topLeft) &&
              window.contains(artwork.bottomRight),
          isTrue,
          reason: 'artwork $artwork must fit in the window $window',
        );
      });

      testWidgets('leaves an even red margin round the artwork', (
        tester,
      ) async {
        final logo = await measureLogo(tester);
        await pumpLogo(tester, width: width);
        await tester.pumpAndSettle();

        final canvas = tester.getRect(image);
        final scale = canvas.width / logo.size.width;
        final window = tester.getRect(box);
        final margins = [
          canvas.left + logo.ink.left * scale - window.left,
          window.right - (canvas.left + logo.ink.right * scale),
          canvas.top + logo.ink.top * scale - window.top,
          window.bottom - (canvas.top + logo.ink.bottom * scale),
        ];

        // About 6.4% of the width on every side: enough that the rounded
        // corners do not touch the lettering, not so much it looks lost.
        for (final margin in margins) {
          expect(margin, greaterThan(width * 0.05));
          expect(margin, lessThan(width * 0.08));
        }
      });

      testWidgets('is decoded no larger than it is drawn', (tester) async {
        await pumpLogo(tester, width: width);
        await tester.pumpAndSettle();

        final provider = tester.widget<Image>(image).image as ResizeImage;
        // The square is drawn as wide as the tile, at a pixel ratio of 3.
        expect(provider.width, (width * 3).round());
      });

      testWidgets('has rounded corners', (tester) async {
        await pumpLogo(tester, width: width);
        await tester.pumpAndSettle();

        final clip = tester.widget<ClipRRect>(
          find.descendant(
            of: find.byType(AuthLogo),
            matching: find.byType(ClipRRect),
          ),
        );
        expect(clip.borderRadius, BorderRadius.circular(width * 0.09));
      });
    });
  }

  group('placement', () {
    testWidgets('takes the width it is given and sits where its parent puts '
        'it: at the start edge', (tester) async {
      await pumpLogo(tester, width: 200);
      await tester.pumpAndSettle();

      // 24 px of page padding, then the logo itself.
      expect(tester.getTopLeft(box).dx, 24);
      expect(tester.getSize(box).width, 200);
    });

    testWidgets('or in the middle', (tester) async {
      await pumpLogo(tester, width: 200, center: true);
      await tester.pumpAndSettle();

      expect(
        tester.getCenter(box).dx,
        tester.getSize(find.byType(Scaffold)).width / 2,
      );
    });
  });

  testWidgets('fades in once on first show', (tester) async {
    await pumpLogo(tester);

    double opacity() => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byType(AuthLogo),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;

    expect(opacity(), 0);

    await tester.pump(const Duration(milliseconds: 200));
    expect(opacity(), allOf(greaterThan(0), lessThan(1)));

    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });

  testWidgets('does not animate when the OS asks for no animations', (
    tester,
  ) async {
    await pumpLogo(tester, disableAnimations: true);
    await tester.pump();

    final opacity = tester
        .widget<Opacity>(
          find.descendant(
            of: find.byType(AuthLogo),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;
    expect(opacity, 1);
  });

  testWidgets('falls back to a red tile with white MY FIXUP CALL text if the '
      'asset cannot load', (tester) async {
    await pumpLogo(tester, bundle: _BrokenBundle());
    // Let the failed load report back (it runs in real time, outside the
    // test's fake clock), then rebuild with the error.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    final text = tester.widget<Text>(find.text('MY FIXUP CALL'));
    expect(text.style?.color, Colors.white);
    // The tile behind the text is the logo's red (other ColoredBoxes in the
    // page, such as the Scaffold's, are not the one under the logo).
    expect(
      find.descendant(
        of: find.byType(AuthLogo),
        matching: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == AuthLogo.red,
        ),
      ),
      findsOneWidget,
    );
    // The logo keeps its size, so the page layout does not jump.
    expect(tester.getSize(box), Size(144, 144 * AuthLogo.heightFactor));
  });
}
