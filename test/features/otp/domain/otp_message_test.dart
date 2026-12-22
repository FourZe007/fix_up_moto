import 'package:flutter_test/flutter_test.dart';

import 'package:fix_up_moto/features/otp/domain/entities/otp_purpose.dart';
import 'package:fix_up_moto/features/otp/domain/otp_message.dart';
import 'package:fix_up_moto/features/otp/domain/otp_policy.dart';

void main() {
  const code = '482915';

  group('the registration email', () {
    // The exact wording the user supplied for the email.
    test('has the agreed subject', () {
      expect(
        OtpMessage.emailSubject(OtpPurpose.register),
        '[My FixUp Call] Kode Verifikasi Registrasi Akun',
      );
    });

    test('has the agreed body: a heading line, then the code', () {
      expect(
        OtpMessage.emailBody(OtpPurpose.register, code),
        '<p>OTP PENDAFTARAN APPLIKASI MY FIXUP CALL</p>482915',
      );
    });
  });

  group('the other purposes', () {
    test('each have their own email subject, in the same shape', () {
      expect(
        OtpMessage.emailSubject(OtpPurpose.changePassword),
        '[My FixUp Call] Kode Verifikasi Ganti Password',
      );
      expect(
        OtpMessage.emailSubject(OtpPurpose.editProfile),
        '[My FixUp Call] Kode Verifikasi Ubah Profil',
      );
      expect(
        OtpMessage.emailSubject(OtpPurpose.resetPassword),
        '[My FixUp Call] Kode Verifikasi Reset Password',
      );
    });

    test('each have their own email heading, in the same shape', () {
      expect(
        OtpMessage.emailBody(OtpPurpose.changePassword, code),
        '<p>OTP GANTI PASSWORD APPLIKASI MY FIXUP CALL</p>482915',
      );
      expect(
        OtpMessage.emailBody(OtpPurpose.editProfile, code),
        '<p>OTP UBAH PROFIL APPLIKASI MY FIXUP CALL</p>482915',
      );
      expect(
        OtpMessage.emailBody(OtpPurpose.resetPassword, code),
        '<p>OTP RESET PASSWORD APPLIKASI MY FIXUP CALL</p>482915',
      );
    });

    test('the WhatsApp text for a forgotten password says it is for a reset, '
        'not a change', () {
      final text = OtpMessage.whatsApp(OtpPurpose.resetPassword, code);

      expect(text, contains('reset password'));
      expect(text, contains(code));
    });
  });

  group('the WhatsApp message', () {
    test('names what the code is for, gives it, says how long it lasts and '
        'asks not to share it', () {
      final text = OtpMessage.whatsApp(OtpPurpose.register, code);

      expect(text, contains('[My FixUp Call]'));
      expect(text, contains('pendaftaran akun'));
      expect(text, contains(code));
      expect(text, contains('Berlaku 5 menit'));
      expect(text, contains('Jangan bagikan kode ini kepada siapa pun'));
    });

    test('quotes the lifetime from the policy, so the two cannot disagree', () {
      expect(OtpPolicy.lifetimeSeconds, 300);
      expect(
        OtpMessage.whatsApp(OtpPurpose.register, code),
        contains('Berlaku ${OtpPolicy.lifetimeSeconds ~/ 60} menit'),
      );
    });

    test('says something different for each purpose', () {
      final texts = {
        for (final purpose in OtpPurpose.values)
          OtpMessage.whatsApp(purpose, code),
      };

      expect(texts, hasLength(OtpPurpose.values.length));
    });
  });

  test('every message carries the code exactly once', () {
    for (final purpose in OtpPurpose.values) {
      for (final text in [
        OtpMessage.whatsApp(purpose, code),
        OtpMessage.emailBody(purpose, code),
      ]) {
        expect(code.allMatches(text), hasLength(1), reason: text);
      }
      // The subject is public in an inbox list: never the code.
      expect(OtpMessage.emailSubject(purpose), isNot(contains(code)));
    }
  });
}
