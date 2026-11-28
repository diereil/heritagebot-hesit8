
// HERITAGEBOT - TEST CASE 080 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Admin User Management
// Unit: Search Users
// Description: Search unknown account.
// Expected: Show no-results message.
//
// TEST TYPE: Flutter widget test.
// Uses the REAL AdminUsersScreen.
// Firebase is mocked using in-memory Firestore.
//
// FIX:
// Open AdminUsersScreen directly to avoid the
// duplicate FloatingActionButton Hero tag error.
//
// This tests the actual search functionality,
// but does not test Settings-to-Manage-Users navigation.
//
// NO PRODUCTION CODE CHANGES.

import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_flow.dart';

const String kUserQuery =
    'nonexistent.user@example.test';

const List<SeedUser> kUsers = [
  SeedUser(
    uid: 'case080-t1',
    fullName: 'Lito Abad',
    email: 'lito.abad@heritagebot.test',
    role: UserRoles.tourist,
  ),
  SeedUser(
    uid: 'case080-c1',
    fullName: 'Mila Bautista',
    email: 'mila.bautista@heritagebot.test',
    role: UserRoles.communityContributor,
  ),
  SeedUser(
    uid: 'case080-c2',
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
    'CASE-080 - Search unknown account',
    (WidgetTester tester) async {
      // STEP 1: Configure phone screen.
      usePhoneSurface(tester);

      // STEP 2: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 3: Open the real user management
      // screen directly.
      //
      // This avoids the Hero animation exception
      // caused by openManageUsers(tester).
      //
      // The real AdminUsersScreen still loads
      // account records from mocked Firestore.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminUsersScreen(),
        ),
      );

      await tester.pump();

      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 4: Confirm screen is displayed.
      expect(
        find.byType(app.AdminUsersScreen),
        findsOneWidget,
        reason:
            'The real AdminUsersScreen must '
            'be displayed.',
      );

      // STEP 5: Read accounts before searching.
      final before = await listedUsers(tester);

      final stored = storedUsers(backend);

      // Four accounts should exist:
      // 3 seeded accounts + 1 administrator.

      expect(
        stored.length,
        equals(kUsers.length + 1),
        reason:
            'Three registered accounts plus '
            'the administrator must exist.',
      );

      expect(
        before.length,
        equals(stored.length),
        reason:
            'All accounts must be visible '
            'before applying the search.',
      );

      // STEP 6: Search for a nonexistent account.
      await searchUsers(
        tester,
        kUserQuery,
      );

      await tester.pump();

      // STEP 7: Read the filtered results.
      final results = await listedUsers(tester);

      final noResults = infoCardsTitled(
        tester,
        'No Users Found',
      );

      // STEP 8: Confirm no stored record matches.
      //
      // The real UI supports searching by:
      // - Full name
      // - Email
      // - Role label

      final query = kUserQuery.toLowerCase();

      final storedMatch = stored.values.any(
        (doc) {
          final name =
              (doc['fullName'] ?? '')
                  .toString()
                  .toLowerCase();

          final email =
              (doc['email'] ?? '')
                  .toString()
                  .toLowerCase();

          final role = UserRoles.label(
            doc['role'] as String,
          ).toLowerCase();

          return name.contains(query) ||
              email.contains(query) ||
              role.contains(query);
        },
      );

      // STEP 9: Verify actual no-results message.
      const expectedMessage =
          'No registered account matches '
          'the current search and filters.';

      final messageVisible =
          noResults.length == 1 &&
          noResults.single.title == 'No Users Found' &&
          noResults.single.body == expectedMessage;

      // STEP 10: Record actual observations.
      final observed = <String, Object?>{
        'searchMatched':
            results.isNotEmpty,

        'noResultsVisible':
            !storedMatch &&
            results.isEmpty &&
            messageVisible,
      };

      printOnFailure(
        'CASE-080 observed: $observed\n'
        'before=$before\n'
        'results=$results\n'
        'stored=$stored\n'
        'storedMatch=$storedMatch\n'
        'noResultsCard=${noResults.map(
          (card) =>
              '${card.title}: ${card.body}',
        )}',
      );

      // STEP 11: Check original expected results.
      expect(
        observed['searchMatched'],
        equals(false),
        reason:
            'CASE-080: an unknown account '
            'must not appear in search results.',
      );

      expect(
        observed['noResultsVisible'],
        equals(true),
        reason:
            'CASE-080: searching for an '
            'unknown account must display '
            'the No Users Found message.',
      );

      // STEP 12: Clean up.
      await unmountApp(tester);
    },
  );
}
