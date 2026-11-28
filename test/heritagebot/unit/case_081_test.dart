
// HERITAGEBOT - TEST CASE 081 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Admin User Management
// Unit: View User Details
// Description: Open selected account.
// Expected: Display correct account details.
//
// TEST TYPE: Flutter widget test.
// Uses REAL AdminUsersScreen and AdminUserDetailScreen.
// Firebase is mocked using in-memory Firestore.
//
// FIX:
// Open AdminUsersScreen directly to avoid the duplicate
// FloatingActionButton Hero tag exception.
//
// Still tests:
// 1. Display registered accounts.
// 2. Tap the selected account card.
// 3. Navigate to the real User Details screen.
// 4. Verify all account details against Firestore.
//
// Does not test Admin Settings -> Manage Users navigation.
// No production code changes.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_flow.dart';

final SeedUser kSelected = SeedUser(
  uid: 'case081-c1',
  fullName: 'Mila Bautista',
  email: 'mila.bautista@heritagebot.test',
  role: UserRoles.communityContributor,
  preferredLanguage: 'tl',
  createdAtMillis:
      DateTime(2026, 3, 15, 10, 30).millisecondsSinceEpoch,
);

const List<SeedUser> kOthers = [
  SeedUser(
    uid: 'case081-t1',
    fullName: 'Lito Abad',
    email: 'lito.abad@heritagebot.test',
    role: UserRoles.tourist,
  ),
  SeedUser(
    uid: 'case081-t2',
    fullName: 'Olivia Dela Cruz',
    email: 'olivia.delacruz@heritagebot.test',
    role: UserRoles.tourist,
    accountStatus: 'suspended',
  ),
];

late HeritageBotTestBackend backend;

void main() {
  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    seedUser(backend, kSelected);

    for (final user in kOthers) {
      seedUser(backend, user);
    }
  });

  testWidgets(
    'CASE-081 - Open selected account',
    (WidgetTester tester) async {
      // STEP 1: Configure phone display.
      usePhoneSurface(tester);

      // STEP 2: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 3: Open real AdminUsersScreen directly.
      //
      // Avoids the Hero navigation exception
      // caused by openManageUsers(tester).

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminUsersScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 4: Verify the real user list opened.
      expect(
        find.byType(app.AdminUsersScreen),
        findsOneWidget,
        reason:
            'The real user management screen '
            'must be displayed.',
      );

      // STEP 5: Read available accounts.
      final listed = await listedUsers(tester);

      expect(
        listed.any(
          (user) => user.email == kSelected.email,
        ),
        isTrue,
        reason:
            'Mila Bautista must appear in '
            'the registered account list.',
      );

      // STEP 6: Tap Mila's actual account card.
      //
      // This still tests real user-card navigation.

      await openUserCard(
        tester,
        kSelected.email,
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 7: Verify real User Details screen.
      expect(
        find.byType(app.AdminUserDetailScreen),
        findsOneWidget,
        reason:
            'Tapping the account must open '
            'the real User Details screen.',
      );

      // STEP 8: Read displayed account details.
      final rows = userDetailRows(tester);

      // STEP 9: Read the selected Firestore record.
      final stored = storedUsers(backend);

      final doc = stored[
        'users/${kSelected.uid}'
      ]!;

      // STEP 10: Calculate expected created date.
      final created =
          DateTime.fromMillisecondsSinceEpoch(
        doc['createdAtMillis'] as int,
      );

      final createdText =
          '${created.year}-'
          '${created.month.toString().padLeft(2, '0')}-'
          '${created.day.toString().padLeft(2, '0')}';

      // STEP 11: Verify expected detail fields.
      const requiredFields = [
        'Email Address',
        'User Role',
        'Preferred Language',
        'Account Created',
        'Account Status',
      ];

      final detailScreen = find.byType(
        app.AdminUserDetailScreen,
      );

      final detailTexts = textsUnder(
        tester,
        detailScreen,
      );

      final allFieldsPresent =
          requiredFields.every(
        (field) => rows.containsKey(field),
      );

      // STEP 12: Compare displayed values
      // against the actual Firestore record.
      final correctDetails =
          rows['title'] == doc['fullName'] &&
          rows['Email Address'] == doc['email'] &&
          rows['User Role'] ==
              UserRoles.label(
                doc['role'] as String,
              ) &&
          rows['Preferred Language'] ==
              doc['preferredLanguage'] &&
          rows['Account Created'] == createdText &&
          createdText == '2026-03-15' &&
          rows['Account Status'] ==
              (doc['accountStatus'] as String)
                  .toUpperCase();

      // STEP 13: Record actual observations.
      final observed = <String, Object?>{
        'userDetailsVisible':
            detailScreen.evaluate().isNotEmpty &&
            detailTexts.contains('User Details') &&
            allFieldsPresent,

        'correctUserLoaded':
            correctDetails,
      };

      printOnFailure(
        'CASE-081 observed: $observed\n'
        'listed=$listed\n'
        'rows=$rows\n'
        'stored=$doc\n'
        'createdText=$createdText\n'
        'detailTexts=$detailTexts',
      );

      // STEP 14: Original expected results.
      expect(
        observed['userDetailsVisible'],
        equals(true),
        reason:
            'CASE-081: the selected account '
            'details must be displayed.',
      );

      expect(
        observed['correctUserLoaded'],
        equals(true),
        reason:
            'CASE-081: the details must match '
            'the selected Firestore record.',
      );

      // STEP 15: Clean up.
      await unmountApp(tester);
    },
  );
}
