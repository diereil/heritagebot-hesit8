
// HERITAGEBOT - TEST CASE 067 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: User Profile Management
// Unit: Manage Profile
// Description: Submit invalid password-change details.
// Expected: Show field validation error.
//
// REVISED SCOPE:
// Tests the existing ChangePasswordScreen instead
// of an unavailable full-name editing form.
//
// Firebase is mocked. No actual password is changed.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;

import '../support/contributor_flow.dart';
import '../support/heritagebot_fixtures.dart';

const FakeAuthAccount kTourist = FakeAuthAccount(
  uid: 'case067-tourist-uid',
  email: 'case067.tourist@heritagebot.test',
  password: 'Case067Pass!',
  displayName: 'Andrea Villanueva',
);

const String kProfilePath = 'users/case067-tourist-uid';

const String kExpectedError =
    'Please complete all password fields.';

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kTourist],
    );
  });

  setUp(() async {
    await backend.reset();
    backend.seedTourist(kTourist);
  });

  testWidgets(
    'CASE-067 - Submit invalid password details',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      final before = Map<String, dynamic>.of(
        backend.firestore.documents[kProfilePath]!,
      );

      // STEP 1: Sign in using mocked Firebase.
      await signInBeforeLaunch(kTourist);

      // STEP 2: Open the real Change Password screen.
      // This directly tests the existing screen
      // without relying on account-provider settings.
      await tester.pumpWidget(
        testAppShell(
          home: app.ChangePasswordScreen(),
        ),
      );

      await tester.pump();

      expect(
        find.byType(app.ChangePasswordScreen),
        findsOneWidget,
      );

      // STEP 3: Leave all password fields empty.
      final fields = find.byType(TextField);

      expect(
        fields,
        findsNWidgets(3),
        reason:
            'The change-password form should '
            'contain three password fields.',
      );

      // STEP 4: Attempt to save the empty form.
      final saveButton = find.text(
        'Save New Password',
      );

      expect(saveButton, findsOneWidget);

      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pump();

      // STEP 5: Check the actual validation message.
      final messages = shownSnackBarTexts(tester);

      final after =
          backend.firestore.documents[kProfilePath];

      final authName =
          FirebaseAuth.instance.currentUser?.displayName;

      final observed = <String, Object?>{
        'invalidDetailsRejected':
            after?['fullName'] == before['fullName'] &&
            after?['email'] == before['email'] &&
            after?['role'] == before['role'] &&
            authName == kTourist.displayName,

        'validationErrorVisible':
            messages.contains(kExpectedError),
      };

      printOnFailure(
        'CASE-067 observed: $observed\n'
        'messages=$messages\n'
        'before=$before\n'
        'after=$after\n'
        'authDisplayName=$authName',
      );

      expect(
        observed['invalidDetailsRejected'],
        equals(true),
        reason:
            'CASE-067: invalid submission '
            'must not change account details.',
      );

      expect(
        observed['validationErrorVisible'],
        equals(true),
        reason:
            'CASE-067: empty password fields '
            'must display a validation message.',
      );

      await unmountApp(tester);
    },
  );
}
