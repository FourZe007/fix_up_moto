/// File paths for all static assets bundled with the app.
///
/// Using constants here means the IDE catches missing asset references at
/// compile time and avoids magic strings scattered across widget files.
/// All paths must match entries under `flutter: assets:` in pubspec.yaml.
class AssetConstants {
  AssetConstants._(); // static-only class — never instantiated

  // ── Images ────────────────────────────────────────────────────────────────

  /// The My FixUp Call logo: a 1082x1082 opaque PNG (a white headset with a
  /// handset in it, and the wordmark "My Fixup Call" in white and yellow, on one
  /// flat red, #F50302 — no transparency). The artwork spans x 69..1013 and
  /// y 249..835, so there is a lot of plain red above and below it.
  ///
  /// The one logo of the app: the launcher icons are made from this same file
  /// (see `flutter_launcher_icons` in pubspec.yaml), the welcome and login
  /// screens draw it as a rounded tile (`AuthLogo`), and the member QR card
  /// shows it. Because it carries its own red square it cannot sit straight on
  /// the page the way a transparent logo could; clip it to a shape instead.
  ///
  /// Large for what it is used for, so display it with `cacheWidth` set to the
  /// size it is drawn at, or it is decoded at full size (~4.7 MB).
  static const String logo = 'assets/images/my_fixup_call_logo.png';

  /// Placeholder image displayed while a network image is loading.
  static const String imagePlaceholder = 'assets/images/placeholder.png';

  /// Full-screen illustration for the empty-state widget (no bookings yet).
  static const String emptyBookings = 'assets/images/empty_bookings.png';

  /// Full-screen illustration for the empty-state widget (no services found).
  static const String emptyServices = 'assets/images/empty_services.png';

  /// Fima, the virtual assistant: a 360x360 transparent PNG of a smiling woman
  /// in a headset and glasses, at her laptop. Shown in the chat by
  /// `FimaAvatar`.
  ///
  /// Framed wide (her desk and laptop are in the picture), so the face is only
  /// about a quarter of its width: `FimaAvatar` zooms in on her head and
  /// shoulders rather than showing the whole square. It is drawn small, so set
  /// `cacheWidth` to the size it is drawn at.
  static const String fimaAvatar = 'assets/images/fima_avatar.png';

  // ── Icons ─────────────────────────────────────────────────────────────────
  // Custom SVG/PNG icons — use these when Material Icons don't fit the design.

  /// Wrench icon used on the Services tab.
  static const String iconWrench = 'assets/icons/wrench.png';

  /// Motorcycle silhouette icon used on profile cards.
  static const String iconMotorcycle = 'assets/icons/motorcycle.png';

  /// Calendar icon used on the Bookings tab.
  static const String iconCalendar = 'assets/icons/calendar.png';

  // ── Animations ────────────────────────────────────────────────────────────
  // Lottie JSON animation files. Play with lottie package:
  //   Lottie.asset(AssetConstants.loadingAnimation)

  /// Spinning loader shown during async operations.
  static const String loadingAnimation = 'assets/animations/loading.json';

  /// Success checkmark animation shown after a booking is confirmed.
  static const String successAnimation = 'assets/animations/success.json';

  /// Error animation shown when an API call fails.
  static const String errorAnimation = 'assets/animations/error.json';

  // ── Fonts ─────────────────────────────────────────────────────────────────
  // Font family name — used in TextStyle(fontFamily: AssetConstants.fontPoppins)

  /// Primary typeface — referenced in [AppTextStyles] and [AppTheme].
  static const String fontPoppins = 'Poppins';
}
