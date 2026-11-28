
// HERITAGEBOT - TEST CASE 079 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Admin User Management
// Unit: Search Users
// Description: Search existing account.
// Expected: Show matching account.
//
// TEST TYPE: Flutter widget test.
// Uses the real AdminUsersScreen.
// Firebase is mocked using in-memory Firestore.
//
// FIX:
// Opens the user-management screen directly
// to avoid the unrelated Hero navigation exception.
//
// This tests real search functionality,
// but does not test navigation from Admin Settings.
//
// NO CHANGES TO PRODUCTION CODE.

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_flow.dart';

const SeedUser kTarget = SeedUser(
  uid: 'case079-c1',
  fullName: 'Mila Bautista',
  email: 'mila.bautista@heritagebot.test',
  role: UserRoles.communityContributor,
);

const List<SeedUser> kUsers = [
  SeedUser(
    uid: 'case079-t1',
    fullName: 'Lito Abad',
    email: 'lito.abad@heritagebot.test',
    role: UserRoles.tourist,
  ),
  SeedUser(
    uid: 'case079-t2',
    fullName: 'Olivia Dela Cruz',
    email: 'olivia.delacruz@heritagebot.test',
    role: UserRoles.tourist,
  ),
  kTarget,
  SeedUser(
    uid: 'case079-c2',
    fullName: 'Ramon Garcia',
    email: 'ramon.garcia@heritagebot.test',
    role: UserRoles.communityContributor,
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

    for (final user in kUsers) {
      seedUser(backend, user);
    }
  });

  testWidgets(
    'CASE-079 - Search existing account',
    (WidgetTester tester) async {
      // STEP 1: Configure phone screen.
      usePhoneSurface(tester);

      // STEP 2: Authenticate the administrator.
      await openAdminShell(tester);

      // STEP 3: Open real AdminUsersScreen directly.
      //
      // This bypasses the Hero transition that
      // caused the original test to fail.
      //
      // The screen still loads real account
      // data from the mocked Firestore backend.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminUsersScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 4: Verify management screen exists.
      expect(
        find.byType(app.AdminUsersScreen),
        findsOneWidget,
        reason:
            'The real AdminUsersScreen must '
            'be displayed.',
      );

      // STEP 5: Read all existing accounts.
      final before = await listedUsers(tester);

      // STEP 6: Confirm the test records loaded.
      final stored = storedUsers(backend);

      expect(
        stored.length,
        equals(kUsers.length + 1),
        reason:
            'Four fixture accounts plus the '
            'administrator must exist.',
      );

      expect(
        before.length,
        equals(stored.length),
        reason:
            'All accounts must be visible '
            'before searching.',
      );

      // STEP 7: Search the target account email.
      await searchUsers(
        tester,
        kTarget.email,
      );

      await tester.pump();

      // STEP 8: Read actual search results.
      final results = await listedUsers(tester);

      final noResults = infoCardsTitled(
        tester,
        'No Users Found',
      );

      // STEP 9: Verify target exists in Firestore.
      final targetStored = stored.values.any(
        (doc) =>
            doc['email'] == kTarget.email &&
            doc['fullName'] == kTarget.fullName &&
            doc['role'] == kTarget.role,
      );

      // STEP 10: Record actual observations.
      final observed = <String, Object?>{
        'searchMatched':
            targetStored &&
            results.isNotEmpty &&
            noResults.isEmpty,

        'correctUserReturned':
            before.length == kUsers.length + 1 &&
            results.length == 1 &&
            results.single.email == kTarget.email &&
            results.single.name == kTarget.fullName &&
            results.single.roleLabel ==
                UserRoles.label(kTarget.role),
      };

      printOnFailure(
        'CASE-079 observed: $observed\n'
        'stored=$stored\n'
        'before=$before\n'
        'results=$results\n'
        'noResultsCard=${noResults.length}',
      );

      // STEP 11: Original expected results.
      expect(
        observed['searchMatched'],
        equals(true),
        reason:
            'CASE-079: searching an existing '
            'account must return a match.',
      );

      expect(
        observed['correctUserReturned'],
        equals(true),
        reason:
            'CASE-079: only the matching '
            'account should be returned.',
      );

      // STEP 12: Clean up.
      await unmountApp(tester);
    },
  );
}
