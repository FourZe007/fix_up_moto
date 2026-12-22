import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fix_up_moto/core/router/route_names.dart';
import 'package:fix_up_moto/core/theme/app_colors.dart';
import 'package:fix_up_moto/core/theme/app_theme.dart';
import 'package:fix_up_moto/core/widgets/warm_wash.dart';
import 'package:fix_up_moto/features/auth/domain/entities/google_account_identity.dart';
import 'package:fix_up_moto/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:fix_up_moto/features/auth/presentation/bloc/auth_event.dart';
import 'package:fix_up_moto/features/auth/presentation/bloc/auth_state.dart';
import 'package:fix_up_moto/features/auth/presentation/pages/complete_google_profile_page.dart';
import 'package:fix_up_moto/features/auth/presentation/pages/login_page.dart';
import 'package:fix_up_moto/features/auth/presentation/pages/register_page.dart';
import 'package:fix_up_moto/features/auth/presentation/widgets/auth_logo.dart';
import 'package:fix_up_moto/features/otp/domain/entities/otp_purpose.dart';
import 'package:fix_up_moto/features/otp/domain/entities/otp_request.dart';

import '../../../../support/otp_stand_in.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

MockAuthBloc unauthenticatedBloc([
  AuthState state = const AuthUnauthenticated(),
]) {
  final authBloc = MockAuthBloc();
  whenListen(authBloc, const Stream<AuthState>.empty(), initialState: state);
  return authBloc;
}

Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  AuthState state = const AuthUnauthenticated(),
  ThemeData? theme,

  /// False for a state that shows the sign-in spinner, which animates forever
  /// and would keep pumpAndSettle from ever returning.
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: BlocProvider<AuthBloc>.value(
        value: unauthenticatedBloc(state),
        child: page,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Login and Register under a real router, to test where their links go,
/// opened at [at] with each of [then] pushed on top. `welcome-page` stands in
/// for the welcome screen.
Future<GoRouter> pumpRouter(
  WidgetTester tester, {
  required String at,
  List<String> then = const [],
}) async {
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: RouteNames.welcome,
        builder: (_, _) => const Scaffold(body: Text('welcome-page')),
      ),
      GoRoute(path: RouteNames.login, builder: (_, _) => const LoginPage()),
      GoRoute(
        path: RouteNames.register,
        builder: (_, _) => const RegisterPage(),
      ),
      // A stand-in for the first screen of the forgotten-password reset.
      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (_, _) => const Scaffold(body: Text('forgot-password-page')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    BlocProvider<AuthBloc>.value(
      value: unauthenticatedBloc(),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  for (final location in then) {
    unawaited(router.push(location));
    await tester.pumpAndSettle();
  }
  return router;
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// How visible a hint is. Flutter keeps a hint in the tree while hiding it (an
/// opacity of 0), so finding its text does not say whether it can be seen.
double hintOpacity(WidgetTester tester, String hint) => tester
    .widget<AnimatedOpacity>(
      find
          .ancestor(of: find.text(hint), matching: find.byType(AnimatedOpacity))
          .first,
    )
    .opacity;

void main() {
  /// The logo lives on the welcome screen and on Login; Register has none yet.
  final logo = find.byType(AuthLogo);

  /// The page is the app's normal light grey, not a colour of its own: the
  /// Scaffold sets none, so it takes the theme's.
  void expectThemeBackground(WidgetTester tester) {
    final scaffold = find.byType(Scaffold);

    expect(tester.widget<Scaffold>(scaffold).backgroundColor, isNull);
    expect(
      Theme.of(tester.element(scaffold)).scaffoldBackgroundColor,
      AppColors.backgroundLight,
    );
  }

  group('page background', () {
    testWidgets('LoginPage sits on the warm wash, over the app light grey', (
      tester,
    ) async {
      await pumpPage(tester, const LoginPage(), theme: AppTheme.light);

      final wash = find.byType(WarmWash);
      expect(wash, findsOneWidget);
      // From the very top edge, so it shows behind the transparent bar.
      expect(tester.getTopLeft(wash).dy, 0);
      // The wash is the backdrop, so the Scaffold itself paints nothing...
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.transparent,
      );
      // ...and underneath the wash is still the app's light grey.
      expect(
        tester
            .widget<ColoredBox>(
              find
                  .descendant(of: wash, matching: find.byType(ColoredBox))
                  .first,
            )
            .color,
        AppColors.backgroundLight,
      );
    });

    testWidgets('RegisterPage is the app light grey', (tester) async {
      await pumpPage(tester, const RegisterPage(), theme: AppTheme.light);

      expectThemeBackground(tester);
    });
  });

  group('LoginPage', () {
    testWidgets('shows the logo, centred, above the headline', (tester) async {
      await pumpPage(tester, const LoginPage());

      expect(logo, findsOneWidget);
      expect(find.byKey(const Key('auth-logo-image')), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);

      // 176 px wide: smaller than Welcome's 220, but still the main mark.
      expect(tester.getSize(find.byKey(const Key('auth-logo-box'))).width, 176);
      // Centred on the screen...
      expect(
        tester.getCenter(logo).dx,
        closeTo(
          tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
          0.5,
        ),
      );
      // ...and above the headline.
      expect(
        tester.getBottomLeft(logo).dy,
        lessThan(tester.getTopLeft(find.text('Welcome back')).dy),
      );
    });

    testWidgets('keeps the form on screen', (tester) async {
      await pumpPage(tester, const LoginPage());

      expect(find.text('Phone number'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows +62 and an example number before the phone field is '
        'tapped, in place of the phone icon', (tester) async {
      await pumpPage(tester, const LoginPage());

      expect(find.text('+62'), findsOneWidget);
      expect(find.text('81234567889'), findsOneWidget);
      expect(find.byIcon(Icons.phone_outlined), findsNothing);
      // The label stays, so the field keeps its name once something is typed.
      expect(find.text('Phone number'), findsOneWidget);
    });

    testWidgets('drops a typed leading 0 and signs in with the bare number', (
      tester,
    ) async {
      final bloc = unauthenticatedBloc();
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AuthBloc>.value(
            value: bloc,
            child: const LoginPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, '0812-3456-7890');
      await tester.enterText(fields.last, 'Password1');
      // What the field holds is what will be sent, with the +62 in front of it.
      expect(find.text('81234567890'), findsOneWidget);

      await tapText(tester, 'Sign In');

      verify(
        () => bloc.add(
          const AuthLoginRequested(phone: '81234567890', password: 'Password1'),
        ),
      ).called(1);
    });

    testWidgets('keeps the logo while a login is in flight', (tester) async {
      await pumpPage(
        tester,
        const LoginPage(),
        state: const AuthLoading(),
        settle: false,
      );

      expect(logo, findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    group('the Google button', () {
      final google = find.byKey(const Key('login-google-button'));

      testWidgets('is a labelled button under an "atau" divider', (
        tester,
      ) async {
        await pumpPage(tester, const LoginPage());

        expect(find.text('Masuk dengan Google'), findsOneWidget);
        expect(find.text('atau'), findsOneWidget);
        expect(find.text('atau masuk dengan'), findsNothing);
        // Under Sign In, so Sign In stays the first and loudest button.
        expect(
          tester.getTopLeft(google).dy,
          greaterThan(tester.getBottomLeft(find.text('Sign In')).dy),
        );
      });

      testWidgets('asks for the Google identity once when tapped', (
        tester,
      ) async {
        final bloc = unauthenticatedBloc();
        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AuthBloc>.value(
              value: bloc,
              child: const LoginPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tapText(tester, 'Masuk dengan Google');

        verify(() => bloc.add(const AuthGoogleIdentityRequested())).called(1);
      });

      testWidgets('is switched off while a login is in flight', (tester) async {
        await pumpPage(
          tester,
          const LoginPage(),
          state: const AuthLoading(),
          settle: false,
        );

        expect(tester.widget<OutlinedButton>(google).onPressed, isNull);
      });
    });

    testWidgets('puts the Daftar disini link last, below the Google button', (
      tester,
    ) async {
      await pumpPage(tester, const LoginPage());

      expect(
        tester.getTopLeft(find.text('Daftar disini')).dy,
        greaterThan(
          tester.getBottomLeft(find.byKey(const Key('login-google-button'))).dy,
        ),
      );
    });

    // Two tests, not one test with two pumps: swapping the app's light theme
    // for its dark one mid-test makes Flutter animate between the two, which
    // throws (their text styles do not interpolate).
    Color? subtitleColor(WidgetTester tester) => tester
        .widget<Text>(find.text('Sign in to manage your bookings'))
        .style
        ?.color;

    testWidgets('has the subtitle in the darker grey in light mode', (
      tester,
    ) async {
      await pumpPage(tester, const LoginPage(), theme: AppTheme.light);

      expect(subtitleColor(tester), AppColors.grey700);
    });

    testWidgets('keeps the subtitle in the theme\'s own colour in dark mode, '
        'where grey700 would vanish on black', (tester) async {
      await pumpPage(tester, const LoginPage(), theme: AppTheme.dark);

      expect(subtitleColor(tester), isNot(AppColors.grey700));
    });

    testWidgets('fits a small phone with the keyboard up, with Sign In within '
        'reach', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      addTearDown(tester.view.reset);
      addTearDown(tester.view.resetViewInsets);

      await pumpPage(tester, const LoginPage(), theme: AppTheme.light);
      expect(tester.takeException(), isNull);

      final signIn = find.text('Sign In');
      await tester.ensureVisible(signIn);
      await tester.pumpAndSettle();

      // Above the keyboard: the logo in the page costs height, but the form
      // scrolls instead of being cut off.
      expect(tester.getBottomLeft(signIn).dy, lessThanOrEqualTo(640 - 250));
    });

    testWidgets('does not overflow in dark mode on a short screen', (
      tester,
    ) async {
      // Short, not narrow: the test font is wide enough that the existing
      // "Tidak punya akun?" row overflows at phone width. What this checks is
      // the vertical fit.
      tester.view.physicalSize = const Size(700, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpPage(tester, const LoginPage(), theme: ThemeData.dark());

      expect(tester.takeException(), isNull);
    });
  });

  group('RegisterPage', () {
    testWidgets('has no logo, so the headline leads', (tester) async {
      await pumpPage(tester, const RegisterPage());

      expect(logo, findsNothing);
      expect(find.byKey(const Key('auth-logo-image')), findsNothing);
      expect(find.text('Join My FixUp Call'), findsOneWidget);
    });

    testWidgets('keeps the form on screen', (tester) async {
      await pumpPage(tester, const RegisterPage());

      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Phone number'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows +62 and an example number in place of the phone icon, '
        'like Login', (tester) async {
      await pumpPage(tester, const RegisterPage());

      expect(find.text('+62'), findsOneWidget);
      expect(hintOpacity(tester, '81234567889'), 1);
      expect(find.byIcon(Icons.phone_outlined), findsNothing);
      expect(find.text('Phone number'), findsOneWidget);
    });

    testWidgets('gives every field a hint, visible before it is tapped', (
      tester,
    ) async {
      await pumpPage(tester, const RegisterPage());

      for (final hint in [
        'Budi Santoso',
        '81234567889',
        'you@example.com',
        'Min. 8 karakter',
        'Ulangi password',
      ]) {
        expect(hintOpacity(tester, hint), 1, reason: hint);
      }
    });

    testWidgets('drops a typed leading 0 in the phone field, as Login does', (
      tester,
    ) async {
      await pumpPage(tester, const RegisterPage());

      await tester.enterText(
        find.byType(TextFormField).at(1),
        '0812-3456-7890',
      );

      expect(find.text('81234567890'), findsOneWidget);
    });

    group('the error snackbar', () {
      /// The page, then an [AuthError] arriving from the bloc.
      Future<void> pumpWithError(WidgetTester tester, String message) async {
        final bloc = MockAuthBloc();
        whenListen(
          bloc,
          Stream<AuthState>.fromIterable([AuthError(message)]),
          initialState: const AuthUnauthenticated(),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AuthBloc>.value(
              value: bloc,
              child: const RegisterPage(),
            ),
          ),
        );
        await tester.pump(); // the error arrives
        await tester.pump(const Duration(milliseconds: 300)); // snackbar in
      }

      testWidgets('tidies a reason the backend shouted in capitals', (
        tester,
      ) async {
        await pumpWithError(tester, 'NO HP SUDAH TERDAFTAR');

        expect(find.text('No Hp Sudah Terdaftar'), findsOneWidget);
        expect(find.text('NO HP SUDAH TERDAFTAR'), findsNothing);
      });

      testWidgets('leaves wording that is not shouted exactly as it is', (
        tester,
      ) async {
        await pumpWithError(tester, 'No internet connection');

        expect(find.text('No internet connection'), findsOneWidget);
      });

      testWidgets('has a close button at the centre right', (tester) async {
        await pumpWithError(tester, 'NO HP SUDAH TERDAFTAR');

        final snackBar = find.byType(SnackBar);
        final close = find.descendant(
          of: snackBar,
          matching: find.byIcon(Icons.close),
        );

        expect(close, findsOneWidget);
        // At the right end...
        expect(
          tester.getCenter(close).dx,
          greaterThan(tester.getCenter(snackBar).dx),
        );
        expect(
          tester.getTopRight(snackBar).dx - tester.getCenter(close).dx,
          lessThan(48),
        );
        // ...and halfway down.
        expect(
          (tester.getCenter(close).dy - tester.getCenter(snackBar).dy).abs(),
          lessThan(2),
        );
      });

      testWidgets('the close button dismisses it at once', (tester) async {
        await pumpWithError(tester, 'NO HP SUDAH TERDAFTAR');

        await tester.tap(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.byIcon(Icons.close),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsNothing);
      });

      testWidgets('goes by itself after ten seconds, untouched', (
        tester,
      ) async {
        await pumpWithError(tester, 'NO HP SUDAH TERDAFTAR');

        // Set to time out after ten seconds, and not to stay put.
        final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snackBar.duration, const Duration(seconds: 10));
        expect(snackBar.persist, isFalse);

        // Still there well into its time...
        await tester.pump(const Duration(seconds: 5));
        expect(find.byType(SnackBar), findsOneWidget);

        // ...and gone once it is up, with nobody having tapped anything.
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
      });
    });

    group('the confirm password check', () {
      /// The page with its bloc, the keyboard already up (so nothing rebuilds
      /// the page between typing the password and tapping the button), and the
      /// form filled in with [confirmation] as the second password.
      Future<({MockAuthBloc bloc, OtpStandIn otp})> fillWithKeyboardUp(
        WidgetTester tester, {
        required String confirmation,
      }) async {
        final bloc = unauthenticatedBloc();
        final otp = OtpStandIn();
        // A router, because signing up now goes through the code page.
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const RegisterPage()),
            otp.route,
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          BlocProvider<AuthBloc>.value(
            value: bloc,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 250);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Budi Santoso');
        await tester.enterText(fields.at(1), '0812-3456-7890');
        await tester.enterText(fields.at(3), 'Password1');
        await tester.enterText(fields.at(4), confirmation);
        await tapText(tester, 'Buat Akun');
        return (bloc: bloc, otp: otp);
      }

      const signUp = AuthRegisterRequested(
        name: 'Budi Santoso',
        phone: '81234567890',
        email: '',
        password: 'Password1',
      );

      testWidgets('accepts an identical confirmation even while the keyboard '
          'stays up, and asks for a code on the bare number before signing '
          'up', (tester) async {
        final (:bloc, :otp) = await fillWithKeyboardUp(
          tester,
          confirmation: 'Password1',
        );

        expect(find.text('Passwords do not match'), findsNothing);
        // The code page is open, for a WhatsApp code to the bare number...
        expect(otp.opened, [
          OtpRequest.toPhone(
            purpose: OtpPurpose.register,
            phone: '81234567890',
          ),
        ]);
        // ...and nothing is signed up until it has been typed.
        verifyNever(() => bloc.add(signUp));
      });

      testWidgets('signs up with the bare number once the code is right', (
        tester,
      ) async {
        final (:bloc, :otp) = await fillWithKeyboardUp(
          tester,
          confirmation: 'Password1',
        );

        await tester.tap(OtpStandIn.correct);
        await tester.pumpAndSettle();

        verify(() => bloc.add(signUp)).called(1);
        expect(find.byType(RegisterPage), findsOneWidget);
      });

      testWidgets('does not sign up when the code page is backed out of, and '
          'keeps what was typed', (tester) async {
        final (:bloc, :otp) = await fillWithKeyboardUp(
          tester,
          confirmation: 'Password1',
        );

        await tester.tap(OtpStandIn.cancel);
        await tester.pumpAndSettle();

        verifyNever(() => bloc.add(signUp));
        expect(find.byType(RegisterPage), findsOneWidget);
        // The typed name, read from the field itself: "Budi Santoso" is also
        // the field's hint, so finding the text would match both.
        final name = tester.widget<TextField>(
          find
              .descendant(
                of: find.byType(TextFormField).at(0),
                matching: find.byType(TextField),
              )
              .first,
        );
        expect(name.controller!.text, 'Budi Santoso');
      });

      testWidgets('still rejects a confirmation that differs, and neither '
          'asks for a code nor signs up', (tester) async {
        final (:bloc, :otp) = await fillWithKeyboardUp(
          tester,
          confirmation: 'Password2',
        );

        expect(find.text('Passwords do not match'), findsOneWidget);
        expect(otp.opened, isEmpty);
        // Same event the passing test expects, so this cannot pass by the
        // event merely differing in some detail.
        verifyNever(() => bloc.add(signUp));
      });
    });

    testWidgets('does not overflow in dark mode on a short screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(700, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpPage(tester, const RegisterPage(), theme: ThemeData.dark());

      expect(tester.takeException(), isNull);
    });
  });

  group('one failure, one snackbar', () {
    /// Opens [pages] in order, each pushed over the last (the way the app
    /// stacks them), makes the bloc emit a single [AuthError], and returns the
    /// text of every snackbar that comes up. Each is dismissed in turn so that
    /// whatever is queued behind it slides in and is counted too.
    Future<List<String>> snackBarsAfterError(
      WidgetTester tester,
      List<String> pages,
    ) async {
      final controller = StreamController<AuthState>.broadcast();
      addTearDown(controller.close);
      final bloc = MockAuthBloc();
      whenListen(
        bloc,
        controller.stream,
        initialState: const AuthUnauthenticated(),
      );

      final router = GoRouter(
        initialLocation: pages.first,
        routes: [
          GoRoute(path: RouteNames.login, builder: (_, _) => const LoginPage()),
          GoRoute(
            path: RouteNames.register,
            builder: (_, _) => const RegisterPage(),
          ),
          GoRoute(
            path: RouteNames.completeGoogleProfile,
            builder: (_, state) => CompleteGoogleProfilePage(
              identity: state.extra as GoogleAccountIdentity,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: bloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      for (final page in pages.skip(1)) {
        unawaited(
          router.push(
            page,
            extra: GoogleAccountIdentity(
              displayName: 'Budi',
              email: 'budi@example.com',
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      controller.add(const AuthError('NO HP SUDAH TERDAFTAR'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final messenger = ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      );
      final seen = <String>[];
      while (find.byType(SnackBar).evaluate().isNotEmpty && seen.length < 6) {
        seen.add(
          tester
              .widget<Text>(
                find
                    .descendant(
                      of: find.byType(SnackBar),
                      matching: find.byType(Text),
                    )
                    .first,
              )
              .data!,
        );
        messenger.hideCurrentSnackBar();
        await tester.pumpAndSettle();
      }
      return seen;
    }

    testWidgets('Login on its own reports an error once', (tester) async {
      final seen = await snackBarsAfterError(tester, [RouteNames.login]);

      expect(seen, ['NO HP SUDAH TERDAFTAR']);
    });

    testWidgets('Register opened from Login reports it once, not once more '
        'from the Login underneath', (tester) async {
      final seen = await snackBarsAfterError(tester, [
        RouteNames.login,
        RouteNames.register,
      ]);

      // Register's own, tidied — not Login's raw one as well.
      expect(seen, ['No Hp Sudah Terdaftar']);
    });

    testWidgets('the Google profile page opened from Login reports it once '
        'too', (tester) async {
      final seen = await snackBarsAfterError(tester, [
        RouteNames.login,
        RouteNames.completeGoogleProfile,
      ]);

      expect(seen, ['NO HP SUDAH TERDAFTAR']);
    });
  });

  group("Register's 'Masuk disini' link", () {
    testWidgets('goes back to the Login underneath when it was opened from '
        'Login', (tester) async {
      await pumpRouter(tester, at: RouteNames.login);
      await tapText(tester, 'Daftar disini');
      expect(find.byType(RegisterPage), findsOneWidget);

      await tapText(tester, 'Masuk disini');

      expect(find.byType(RegisterPage), findsNothing);
      // The Login that was already there, not a second one on top of it.
      expect(find.byType(LoginPage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('swaps Register for Login when it was opened from the welcome '
        'screen, which stays underneath', (tester) async {
      final router = await pumpRouter(
        tester,
        at: RouteNames.welcome,
        then: [RouteNames.register],
      );

      await tapText(tester, 'Masuk disini');

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(RegisterPage, skipOffstage: false), findsNothing);

      // Back from that Login is the welcome screen, with no Register left
      // behind on the stack to come back to.
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('welcome-page'), findsOneWidget);
      expect(router.canPop(), isFalse);
    });

    testWidgets('goes to Login when Register was opened with nothing under '
        'it', (tester) async {
      await pumpRouter(tester, at: RouteNames.register);
      expect(find.byType(LoginPage), findsNothing);

      await tapText(tester, 'Masuk disini');

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(RegisterPage), findsNothing);
    });
  });

  group('CompleteGoogleProfilePage', () {
    const identity = GoogleAccountIdentity(
      displayName: 'Budi',
      email: 'budi@gmail.com',
    );
    const submitted = AuthGoogleAccountSubmitted(
      name: 'Budi',
      phone: '081234567890',
      email: 'budi@gmail.com',
    );

    /// The page on its own, with a stand-in for the code page. Nothing typed.
    Future<({MockAuthBloc bloc, OtpStandIn otp})> pumpProfile(
      WidgetTester tester,
    ) async {
      final bloc = unauthenticatedBloc();
      final otp = OtpStandIn();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const CompleteGoogleProfilePage(identity: identity),
          ),
          otp.route,
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: bloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return (bloc: bloc, otp: otp);
    }

    Future<({MockAuthBloc bloc, OtpStandIn otp})> fillAndSubmit(
      WidgetTester tester,
    ) async {
      final page = await pumpProfile(tester);
      await tester.enterText(find.byType(TextFormField).at(1), '081234567890');
      await tapText(tester, 'Finish setting up');
      return page;
    }

    testWidgets('asks for a code by email, at the Google address, before '
        'finishing', (tester) async {
      final (:bloc, :otp) = await fillAndSubmit(tester);

      expect(otp.opened, [
        OtpRequest.toEmail(
          purpose: OtpPurpose.register,
          email: 'budi@gmail.com',
        ),
      ]);
      verifyNever(() => bloc.add(submitted));
    });

    testWidgets('finishes setting up once the code is right', (tester) async {
      final (:bloc, :otp) = await fillAndSubmit(tester);

      await tester.tap(OtpStandIn.correct);
      await tester.pumpAndSettle();

      verify(() => bloc.add(submitted)).called(1);
    });

    testWidgets('does nothing when the code page is backed out of', (
      tester,
    ) async {
      final (:bloc, :otp) = await fillAndSubmit(tester);

      await tester.tap(OtpStandIn.cancel);
      await tester.pumpAndSettle();

      verifyNever(() => bloc.add(submitted));
      expect(find.byType(CompleteGoogleProfilePage), findsOneWidget);
    });

    testWidgets('labels the phone number as optional and does not say it is '
        'needed', (tester) async {
      await pumpProfile(tester);

      expect(find.text('Phone number (optional)'), findsOneWidget);
      expect(find.textContaining('We need your phone number'), findsNothing);
      expect(
        find.textContaining('Your phone number is optional'),
        findsOneWidget,
      );
    });

    testWidgets('finishes without a phone number', (tester) async {
      final (:bloc, :otp) = await pumpProfile(tester);

      await tapText(tester, 'Finish setting up');

      expect(find.text('Phone number is required'), findsNothing);
      expect(otp.opened, hasLength(1));

      await tester.tap(OtpStandIn.correct);
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          const AuthGoogleAccountSubmitted(
            name: 'Budi',
            phone: '',
            email: 'budi@gmail.com',
          ),
        ),
      ).called(1);
    });

    testWidgets('treats a phone number of only spaces as left empty', (
      tester,
    ) async {
      final (bloc: _, :otp) = await pumpProfile(tester);

      await tester.enterText(find.byType(TextFormField).at(1), '   ');
      await tapText(tester, 'Finish setting up');

      expect(otp.opened, hasLength(1));
    });

    testWidgets('still rejects a phone number that is typed wrongly', (
      tester,
    ) async {
      final (bloc: _, :otp) = await pumpProfile(tester);

      await tester.enterText(find.byType(TextFormField).at(1), '123');
      await tapText(tester, 'Finish setting up');

      expect(find.text('Enter a valid phone number'), findsOneWidget);
      expect(otp.opened, isEmpty);
    });

    testWidgets('does not ask for a code while the form is not valid', (
      tester,
    ) async {
      final (bloc: _, :otp) = await pumpProfile(tester);

      // The name is still required.
      await tester.enterText(find.byType(TextFormField).at(0), '');
      await tapText(tester, 'Finish setting up');

      expect(find.text('Name is required'), findsOneWidget);
      expect(otp.opened, isEmpty);
    });
  });

  group("Login's 'Lupa password?' link", () {
    final link = find.byKey(const Key('login-forgot-password'));

    testWidgets('sits right under the password field and above Sign In', (
      tester,
    ) async {
      await pumpPage(tester, const LoginPage());

      final passwordBottom = tester
          .getBottomLeft(find.widgetWithText(TextFormField, 'Password'))
          .dy;
      final signInTop = tester
          .getTopLeft(find.widgetWithText(ElevatedButton, 'Sign In'))
          .dy;

      expect(link, findsOneWidget);
      expect(find.text('Lupa password?'), findsOneWidget);
      expect(tester.getTopLeft(link).dy, greaterThanOrEqualTo(passwordBottom));
      expect(tester.getBottomLeft(link).dy, lessThanOrEqualTo(signInTop));
    });

    testWidgets('is right-aligned, under the end of the password field', (
      tester,
    ) async {
      await pumpPage(tester, const LoginPage());

      final field = find.widgetWithText(TextFormField, 'Password');
      expect(
        tester.getTopRight(link).dx,
        lessThanOrEqualTo(tester.getTopRight(field).dx),
      );
      // Nearer the field's right edge than its left.
      expect(
        tester.getTopRight(field).dx - tester.getTopRight(link).dx,
        lessThan(tester.getTopLeft(link).dx - tester.getTopLeft(field).dx),
      );
    });

    testWidgets('is at least 44 high, so it is easy to tap', (tester) async {
      await pumpPage(tester, const LoginPage());

      expect(tester.getSize(link).height, greaterThanOrEqualTo(44));
    });

    testWidgets('is the darker brand orange in light mode, which passes the '
        'contrast small text needs', (tester) async {
      await pumpPage(tester, const LoginPage(), theme: AppTheme.light);

      final color = tester
          .widget<TextButton>(link)
          .style
          ?.foregroundColor
          ?.resolve({});

      expect(color, AppColors.primaryDark);
    });

    testWidgets('keeps the theme colour in dark mode, where the darker orange '
        'would vanish on black', (tester) async {
      await pumpPage(tester, const LoginPage(), theme: AppTheme.dark);

      expect(tester.widget<TextButton>(link).style?.foregroundColor, isNull);
    });

    testWidgets('opens the reset page on top of Login, so back returns to '
        'Login', (tester) async {
      final router = await pumpRouter(
        tester,
        at: RouteNames.welcome,
        then: [RouteNames.login],
      );

      await tapText(tester, 'Lupa password?');
      expect(find.text('forgot-password-page'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('is disabled while a sign-in is running, like the Register '
        'link', (tester) async {
      await pumpPage(
        tester,
        const LoginPage(),
        state: const AuthLoading(),
        settle: false,
      );

      expect(tester.widget<TextButton>(link).onPressed, isNull);
    });
  });

  group("Login's 'Daftar disini' link", () {
    testWidgets('opens Register on top of Login, so back returns to Login', (
      tester,
    ) async {
      final router = await pumpRouter(
        tester,
        at: RouteNames.welcome,
        then: [RouteNames.login],
      );

      await tapText(tester, 'Daftar disini');
      expect(find.byType(RegisterPage), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
