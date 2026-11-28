
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/services/user_service.dart';

import '../support/heritagebot_test_harness.dart';

// HERITAGEBOT - TEST CASE 011
// Module: Authenticate User
// Unit: Choose User Role
// Description: Empty role submitted to profile service.
// Expected: Reject empty role and do not save it.
//
// TEST TYPE: Flutter test using mocked Firebase.
// No physical Android device required.
// No production code modifications.

const FakeAuthAccount kNewUser = FakeAuthAccount(
  uid: 'case011-new-user-uid',
  email: 'case011.newuser@heritagebot.test',
  password: 'Case011Pass!',
  displayName: 'Case 011 New User',
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kNewUser],
    );
  });

  setUp(() => backend.reset());

  testWidgets(
    'CASE-011 - Empty user role must be rejected',
    (WidgetTester tester) async {
      // STEP 1: Authenticate using the mocked account.
      await signInBeforeLaunch(kNewUser);

      final firebaseUser =
          FirebaseAuth.instance.currentUser;

      expect(
        firebaseUser,
        isNotNull,
        reason: 'Mock user must be authenticated.',
      );

      // STEP 2: Attempt to save an empty role.
      Object? serviceError;

      try {
        await UserService().savePublicProfile(
          firebaseUser: firebaseUser!,
          fullName: kNewUser.displayName!,
          role: '',
          preferredLanguage: 'en',
        );
      } catch (error) {
        serviceError = error;
      }

      // STEP 3: Verify empty role is rejected.
      expect(
        serviceError,
        isA<ArgumentError>(),
        reason: 'An empty role must be rejected.',
      );

      // STEP 4: Verify nothing was saved.
      final savedProfile =
          backend.firestore.documents[
            'users/${kNewUser.uid}'
          ];

      expect(
        savedProfile,
        isNull,
        reason:
            'An invalid role must not be saved '
            'to Firestore.',
      );
    },
  );
}
