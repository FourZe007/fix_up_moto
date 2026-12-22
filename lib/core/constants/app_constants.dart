/// Application-level constants that are not tied to any specific feature.
///
/// All members are static — this class is never instantiated.
/// Import this wherever you need app-wide config values.
class AppConstants {
  AppConstants._(); // private constructor prevents instantiation

  /// Display name shown in the app bar and OS task switcher. The phone's home
  /// screen label is set natively (Android `android:label`, iOS
  /// `CFBundleDisplayName`) and must be changed alongside this.
  ///
  /// This is the name of the *app*. FixUp Moto stays the name of the workshops
  /// and the company behind them: branch names come from the server as
  /// "FIXUP MOTO - KUTISARI" and the like, and the social pages and the feed are
  /// FixUp Moto's.
  static const String appName = 'My FixUp Call';

  /// Maximum number of items returned per paginated API list request.
  /// Used by datasources when building query parameters.
  static const int pageSize = 20;

  /// Number of seconds before an API request is considered timed out.
  /// Referenced by [DioClient] base options.
  static const int requestTimeoutSeconds = 30;

  /// Minimum password length enforced on the registration form.
  static const int minPasswordLength = 8;

  /// Maximum characters allowed in a booking notes field.
  static const int maxBookingNotesLength = 500;

  /// The WhatsApp chat of the customer service line. A `wa.me` link opens the
  /// WhatsApp app when it is installed and the same chat in the browser when
  /// it is not.
  static const String whatsappServiceUrl = 'https://wa.me/6285179798961';

  /// The members' guide book: a PDF on Google Drive that anyone with the link
  /// can view. To change the guide without releasing the app, upload the new
  /// PDF as a new version of the same Drive file (Manage versions), which keeps
  /// this address. A different file would need a new app release.
  static const String guideBookUrl =
      'https://drive.google.com/file/d/1SgGff0VENyUvfDvnx9-pvE3A_Tgro-dS/view?usp=sharing';

  /// FixUp Moto's public pages, shown as the Welcome screen's "Ikuti kami"
  /// icons. Empty until the real links are set (full https:// addresses): an
  /// empty one is hidden in a release build, and shown as a placeholder in
  /// debug and profile builds so the design can be judged — see
  /// WelcomeSocialLinks.
  static const String instagramUrl =
      'https://www.instagram.com/fixupmotoidn_official/';
  static const String tiktokUrl = 'https://www.tiktok.com/@fixupmotoidn';

  /// Whether members can choose light/dark mode.
  ///
  /// Off for now, so the app always uses the light theme even when the phone
  /// is set to dark, and the Settings button is hidden from Profile. The
  /// dark theme, ThemeCubit and Settings page are all still in the code —
  /// turn this on to bring the feature back.
  static const bool themeSwitchEnabled = false;

  /// Which platform's look to preview, from `--dart-define=PREVIEW_PLATFORM=…`:
  /// `ios` (or `android`) makes the platform-aware widgets (spinners, dialogs,
  /// refresh, checkboxes) show that platform's version on any device, so the iOS
  /// look can be checked on the Android emulator or on Windows. Empty (the
  /// default) means the real platform. A debug/profile aid only: a release
  /// build ignores it — see applyPreviewPlatform.
  static const String previewPlatform = String.fromEnvironment(
    'PREVIEW_PLATFORM',
  );

  /// From `--dart-define=SIMULATE_NEW_MEMBER=true`: makes an account that
  /// already has bikes look like a new member, and forgets the first-run
  /// guidance's memory at each launch, so the app tour and the add-bike and
  /// booking prompts can be seen without a second account. A debug/profile aid
  /// only: a release build ignores it — see SimulatedNewMember.
  static const bool simulateNewMember = bool.fromEnvironment(
    'SIMULATE_NEW_MEMBER',
  );

  /// From `--dart-define=SIMULATE_FIRST_BOOKING=true`: makes an account that
  /// already has its bikes look like a member who has not booked yet, so Home's
  /// "Buat booking pertama Anda" card and the guided booking that follows it
  /// can be seen at every launch without a second account. The bikes stay real.
  /// A debug/profile aid only: a release build ignores it — see
  /// SimulatedFirstBooking.
  static const bool simulateFirstBooking = bool.fromEnvironment(
    'SIMULATE_FIRST_BOOKING',
  );
}
