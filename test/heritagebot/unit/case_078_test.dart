
// HERITAGEBOT - TEST CASE 078 (REVISED)
// Proponent: James Stephen O. Ramos
// Module: Admin User Management
// Unit: Manage Users
// Description: Display registered accounts in user management.
// Expected: Display all registered accounts correctly.
//
// TEST TYPE: Flutter widget test.
// Uses the REAL AdminUsersScreen.
// Firebase is mocked using in-memory Firestore.
//
// FIX:
// Open AdminUsersScreen directly to avoid the Hero
// navigation exception from the Admin Settings route.
//
// NOTE:
// This verifies the screen and account list,
// not navigation from Settings -> Manage Users.
//
// NO CHANGES TO lib/main.dart OR PRODUCTION CODE.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';

import '../support/admin_flow.dart';

const List<SeedUser> kUsers = [
  SeedUser(
    uid: 'case078-t1',
    fullName: 'Lito Abad',
    email: 'lito.abad@heritagebot.test',
    role: UserRoles.tourist,
  ),
  SeedUser(
    uid: 'case078-t2',
    fullName: 'Olivia Dela Cruz',
    email: 'olivia.delacruz@heritagebot.test',
    role: UserRoles.tourist,
    accountStatus: 'suspended',
  ),
  SeedUser(
    uid: 'case078-c1',
    fullName: 'Mila Bautista',
    email: 'mila.bautista@heritagebot.test',
    role: UserRoles.communityContributor,
  ),
  SeedUser(
    uid: 'case078-c2',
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
    'CASE-078 - Display registered user accounts',
    (WidgetTester tester) async {
      // STEP 1: Configure phone display.
      usePhoneSurface(tester);

      // STEP 2: Authenticate administrator.
      await openAdminShell(tester);

      // STEP 3: Open the real AdminUsersScreen directly.
      //
      // This avoids the Hero animation exception
      // raised when navigating through Settings.
      //
      // It does NOT fake the actual account list.

      await tester.pumpWidget(
        testAppShell(
          home: app.AdminUsersScreen(),
        ),
      );

      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 500),
      );

      // STEP 4: Verify the real screen exists.
      expect(
        find.byType(app.AdminUsersScreen),
        findsOneWidget,
        reason:
            'The administrator user management '
            'screen must open successfully.',
      );

      // STEP 5: Read actual account cards.
      final listed = await listedUsers(tester);

      final screenTexts = textsUnder(
        tester,
        adminUsersScreen,
      );

      final appBarTexts = textsUnder(
        tester,
        find.descendant(
          of: adminUsersScreen,
          matching: find.byType(AppBar),
        ),
      );

      // STEP 6: Read the actual mocked Firestore records.
      final stored = storedUsers(backend).values.toList();

      final listedByEmail = {
        for (final user in listed)
          user.email: user,
      };

      // STEP 7: Check all account details.
      final everyRecordListedCorrectly =
          stored.every((doc) {
        final card = listedByEmail[doc['email']];

        if (card == null) {
          return false;
        }

        final expectedName =
            doc['fullName']?.toString() ?? '';

        final expectedRole = UserRoles.label(
          doc['role'] as String,
        );

        final expectedStatus =
            (doc['accountStatus'] as String)
                .toUpperCase();

        return card.name == expectedName &&
            card.roleLabel == expectedRole &&
            card.statusLabel == expectedStatus;
      });

      // STEP 8: Observe system results.
      final observed = <String, Object?>{
        'userListVisible':
            stored.length == kUsers.length + 1 &&
            listed.length == stored.length &&
            everyRecordListedCorrectly &&
            screenTexts.contains(
              'Total Users: ${stored.length}',
            ),

        'managementScreenVisible':
            find
                .byType(app.AdminUsersScreen)
                .evaluate()
                .isNotEmpty &&
            appBarTexts.contains('Manage Users') &&
            screenTexts.contains(
              'Admin User Management',
            ) &&
            screenTexts.contains('Search Users'),
      };

      // STEP 9: Print observations for debugging.
      printOnFailure(
        'CASE-078 observed: $observed\n'
        'listed=$listed\n'
        'stored=$stored\n'
        'appBar=$appBarTexts\n'
        'screenTexts=$screenTexts',
      );

      // STEP 10: Verify expected results.
      expect(
        observed['userListVisible'],
        equals(true),
        reason:
            'CASE-078: all registered accounts '
            'must appear with correct names, '
            'roles, and account statuses.',
      );

      expect(
        observed['managementScreenVisible'],
        equals(true),
        reason:
            'CASE-078: the real administrator '
            'user management interface '
            'must be displayed.',
      );

      // STEP 11: Clean up the test.
      await unmountApp(tester);
    },
  );
}
