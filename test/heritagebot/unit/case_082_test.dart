
// HERITAGEBOT - TEST CASE 082 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Admin User Management
// Unit: View Account Status
// Description: Inspect selected account.
// Expected: Show accurate account status.
//
// TEST TYPE: Flutter widget test.
// Firebase is mocked using in-memory Firestore.
//
// REAL CODE UNDER TEST:
// AdminUsersScreen -> account card ->
// AdminUserDetailScreen -> Account Status.
//
// FIX:
// Open the REAL AdminUsersScreen directly to avoid
// duplicate FloatingActionButton Hero tag errors.
//
// Still verifies:
// 1. Suspended tourist status.
// 2. Active contributor status.
// 3. Correct action button for each account.
// 4. Status matches the Firestore record.
//
// Does not test Settings -> Manage Users navigation.
// NO PRODUCTION CODE CHANGES.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_flow.dart';

const SeedUser kSuspended = SeedUser(
  uid: 'case082-t1',
  fullName: 'Olivia Dela Cruz',
  email: 'olivia.delacruz@heritagebot.test',
  role: UserRoles.tourist,
  accountStatus: 'suspended',
);

const SeedUser kActive = SeedUser(
  uid: 'case082-c1',
  fullName: 'Mila Bautista',
  email: 'mila.bautista@heritagebot.test',
  role: UserRoles.communityContributor,
);

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedUser(backend, kSuspended);
    seedUser(backend, kActive);
  });

  testWidgets(
    'CASE-082 - Inspect selected account',
    (WidgetTester tester) async {
      // STEP 1: Configure phone screen.
      usePhoneSurface(tester);

      // STEP 2: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 3: Open real AdminUsersScreen directly.
      //
      // Avoids the Hero exception caused by
      // openManageUsers(tester).
      //
      // This is still the real production screen
      // reading from the mocked Firestore backend.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminUsersScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 4: Verify the user-management screen.
      expect(
        find.byType(app.AdminUsersScreen),
        findsOneWidget,
        reason:
            'The real AdminUsersScreen must '
            'be displayed.',
      );

      // STEP 5: Read all listed accounts.
      final listedUsersList = await listedUsers(tester);

      final listed = {
        for (final user in listedUsersList)
          user.email: user,
      };

      // STEP 6: Read the in-memory Firestore records.
      final stored = storedUsers(backend);

      expect(
        stored.length,
        equals(3),
        reason:
            'The database must contain '
            'two test accounts and one administrator.',
      );

      // STEP 7: Verify both test accounts appear.
      expect(
        listed.containsKey(kSuspended.email),
        isTrue,
        reason:
            'The suspended tourist must appear '
            'in the account list.',
      );

      expect(
        listed.containsKey(kActive.email),
        isTrue,
        reason:
            'The active contributor must appear '
            'in the account list.',
      );

      // STEP 8: Inspect each account through
      // the real account-card navigation.

      final inspected =
          <String, Map<String, Object?>>{};

      for (final user in [kSuspended, kActive]) {
        // Open the actual account card.
        await openUserCard(
          tester,
          user.email,
        );

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        // Confirm real detail screen opened.
        expect(
          find.byType(app.AdminUserDetailScreen),
          findsOneWidget,
          reason:
              'Tapping ${user.email} must '
              'open the real user details screen.',
        );

        // Read the actual displayed status and buttons.
        final rows = userDetailRows(tester);
        final buttons = userDetailButtons(tester);

        inspected[user.email] = {
          'rows': Map<String, String>.of(rows),
          'buttons': List<String>.of(buttons),
        };

        // Return to the real user-management list.
        await backFromUserDetail(tester);

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        // Confirm we returned to the account list.
        expect(
          find.byType(app.AdminUsersScreen),
          findsOneWidget,
          reason:
              'The user list must remain available '
              'after inspecting an account.',
        );
      }

      // STEP 9: Compare each displayed status
      // against the corresponding Firestore record.

      bool statusMatches(
        SeedUser user,
        String expectedAction,
      ) {
        final doc = stored[
          'users/${user.uid}'
        ];

        if (doc == null) {
          return false;
        }

        final expectedStatus =
            (doc['accountStatus'] as String)
                .toUpperCase();

        final inspection = inspected[user.email];

        if (inspection == null) {
          return false;
        }

        final rows =
            inspection['rows'] as Map<String, String>;

        final buttons =
            inspection['buttons'] as List<String>;

        final statusInDetails =
            rows['Account Status'];

        final statusInList =
            listed[user.email]?.statusLabel;

        return statusInDetails == expectedStatus &&
            statusInList == expectedStatus &&
            buttons.contains(expectedAction);
      }

      // STEP 10: Verify both account states.
      final suspendedCorrect = statusMatches(
        kSuspended,
        'Reactivate Account',
      );

      final activeCorrect = statusMatches(
        kActive,
        'Suspend Account',
      );

      // STEP 11: Check both detail screens
      // displayed their Account Status fields.
      final allStatusFieldsVisible =
          inspected.length == 2 &&
          inspected.values.every((inspection) {
            final rows = inspection['rows']
                as Map<String, String>;

            return rows.containsKey(
              'Account Status',
            );
          });

      // STEP 12: Record real observations.
      final observed = <String, Object?>{
        'accountStatusVisible':
            allStatusFieldsVisible,

        'accountStatusAccurate':
            suspendedCorrect &&
            activeCorrect,
      };

      printOnFailure(
        'CASE-082 observed: $observed\n'
        'listed=$listed\n'
        'inspected=$inspected\n'
        'suspendedCorrect=$suspendedCorrect\n'
        'activeCorrect=$activeCorrect\n'
        'stored=$stored',
      );

      // STEP 13: Original expected assertions.
      expect(
        observed['accountStatusVisible'],
        equals(true),
        reason:
            'CASE-082: Account Status must be '
            'visible for both selected accounts.',
      );

      expect(
        observed['accountStatusAccurate'],
        equals(true),
        reason:
            'CASE-082: suspended and active '
            'statuses must match their stored '
            'Firestore records and actions.',
      );

      // STEP 14: Clean up.
      await unmountApp(tester);
    },
  );
}
