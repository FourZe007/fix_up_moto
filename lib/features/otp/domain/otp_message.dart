import 'package:fix_up_moto/features/otp/domain/entities/otp_purpose.dart';
import 'package:fix_up_moto/features/otp/domain/otp_policy.dart';

/// The words of a verification message: what the member reads on WhatsApp or
/// in their mailbox. Kept in one place so the wording can change without
/// touching how it is sent.
abstract final class OtpMessage {
  /// The WhatsApp text: what the code is for, the code, how long it lasts, and
  /// not to share it.
  static String whatsApp(OtpPurpose purpose, String code) =>
      '[My FixUp Call] Kode verifikasi untuk ${_whatFor(purpose)}: $code\n'
      'Berlaku ${OtpPolicy.lifetimeSeconds ~/ 60} menit. '
      'Jangan bagikan kode ini kepada siapa pun.';

  /// The email subject, e.g. `[My FixUp Call] Kode Verifikasi Registrasi Akun`.
  static String emailSubject(OtpPurpose purpose) =>
      '[My FixUp Call] Kode Verifikasi ${_subjectFor(purpose)}';

  /// The email body, in HTML: a heading line naming what the code is for, then
  /// the code, e.g. `<p>OTP PENDAFTARAN APPLIKASI MY FIXUP CALL</p>123456`.
  static String emailBody(OtpPurpose purpose, String code) =>
      '<p>OTP ${_headingFor(purpose)} APPLIKASI MY FIXUP CALL</p>$code';

  static String _whatFor(OtpPurpose purpose) => switch (purpose) {
    OtpPurpose.register => 'pendaftaran akun',
    OtpPurpose.changePassword => 'ganti password',
    OtpPurpose.editProfile => 'ubah profil',
    OtpPurpose.resetPassword => 'reset password',
  };

  static String _subjectFor(OtpPurpose purpose) => switch (purpose) {
    OtpPurpose.register => 'Registrasi Akun',
    OtpPurpose.changePassword => 'Ganti Password',
    OtpPurpose.editProfile => 'Ubah Profil',
    OtpPurpose.resetPassword => 'Reset Password',
  };

  static String _headingFor(OtpPurpose purpose) => switch (purpose) {
    OtpPurpose.register => 'PENDAFTARAN',
    OtpPurpose.changePassword => 'GANTI PASSWORD',
    OtpPurpose.editProfile => 'UBAH PROFIL',
    OtpPurpose.resetPassword => 'RESET PASSWORD',
  };
}
