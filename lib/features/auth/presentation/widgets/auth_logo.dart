import 'package:flutter/material.dart';
import 'package:fix_up_moto/core/constants/asset_constants.dart';

/// The My FixUp Call brand mark, shown on the welcome and login screens.
///
/// [AssetConstants.logo] is an opaque square: the artwork sits on a flat red
/// field with a lot of plain red above and below it. So it is drawn as a
/// rounded red tile, cropped from the square to a window that keeps the same
/// red margin above and below the artwork as it has at the sides. It fades and
/// slides in briefly on first appearance.
///
/// Sized by [width] alone (the crop fixes the height at about two thirds of it)
/// and placed by its parent — put it in a `Center`, or a Column that is not
/// stretching.
class AuthLogo extends StatelessWidget {
  /// How wide the tile is drawn, in logical pixels.
  final double width;

  const AuthLogo({super.key, this.width = 144});

  /// The part of the square that is kept, as a fraction of its height. The
  /// artwork is 587 px tall in a 1082 px square, centred, and 69 px from the
  /// left and right edges: a window 725 px tall (0.67) gives it that same 69 px
  /// above and below. The full width is kept.
  static const double heightFactor = 0.67;

  /// How round the tile's corners are, as a fraction of its width.
  static const double _cornerFactor = 0.09;

  /// The logo's red, which the fallback tile below matches so a missing asset
  /// still leaves a recognisable mark.
  static const Color red = Color(0xFFF50302);

  static const Duration _entrance = Duration(milliseconds: 400);
  static const double _slide = 12;

  @override
  Widget build(BuildContext context) {
    final height = width * heightFactor;

    // Respect the OS "remove animations" setting.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _entrance;

    // Plays once, when the page first shows it. The page rebuilds on every
    // state change, but a TweenAnimationBuilder whose end value is unchanged
    // does not restart.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * _slide),
          child: child,
        ),
      ),
      child: SizedBox(
        key: const Key('auth-logo-box'),
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(width * _cornerFactor),
          // The whole square is drawn, centred, and only its middle window is
          // inside the box. What spills over is plain red and is clipped.
          child: OverflowBox(
            maxWidth: width,
            maxHeight: width,
            child: Image.asset(
              AssetConstants.logo,
              key: const Key('auth-logo-image'),
              width: width,
              height: width,
              // Bicubic rather than the default bilinear: the 1082 px file is
              // scaled down a lot, and this keeps the lettering's edges clean.
              filterQuality: FilterQuality.high,
              // Decode at the size it is drawn at, not the file's 1082 px.
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              semanticLabel: 'My FixUp Call',
              // Same colour and name as the real thing, so a missing asset
              // still leaves a recognisable mark.
              errorBuilder: (_, _, _) => SizedBox(
                width: width,
                height: width,
                child: const ColoredBox(
                  color: red,
                  child: Center(
                    child: Text(
                      'MY FIXUP CALL',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
