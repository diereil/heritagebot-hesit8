
// HERITAGEBOT - INTEGRATION TEST INT-028
//
// Proponent: Shawn Guillmar C. Morales
// Module: Admin User Management + User Database
// Unit: Inspect Account Details
//
// Expected:
// 1. userDetailsRetrieved = true
// 2. adminAuthorized = true
//
// Real AdminUsersScreen, AdminUserDetailScreen,
// UserService and Firestore.
// No production lib/ changes.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;
import 'package:heritagebot/models/user_profile.dart';
import 'package:heritagebot/services/user_service.dart';

import '../support/admin_operations_flow.dart';

const String kUserId = 'int028-tourist';
const String kUserName = 'INT028 Tourist Account';
const String kUserEmail = 'int028.tourist@heritagebot.test';

late HeritageBotTestBackend backend;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kAdminAccount],
    );
  });

  setUp(() async {
    await backend.reset();

    final created = DateTime.now().millisecondsSinceEpoch;

    // STEP 1: Seed real administrator profile.
    final admin = UserProfile(
      uid: kAdminAccount.uid,
      fullName: kAdminAccount.displayName ??
          'HeritageBot Administrator',
      email: kAdminAccount.email,
      role: UserRoles.admin,
      preferredLanguage: 'en',
      accountStatus: 'active',
      photoUrl: '',
      createdAtMillis: created,
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(admin.uid)
        .set(admin.toMap());

    // STEP 2: Seed tourist account details.
    final tourist = UserProfile(
      uid: kUserId,
      fullName: kUserName,
      email: kUserEmail,
      role: UserRoles.tourist,
      preferredLanguage: 'en',
      accountStatus: 'active',
      photoUrl: '',
      createdAtMillis: created,
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(kUserId)
        .set(tourist.toMap());
  });

  testWidgets(
    'INT-028 - Inspect account details',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // STEP 3: Authenticate administrator.
      await signInBeforeLaunch(kAdminAccount);

      final authUser = FirebaseAuth.instance.currentUser;

      final adminDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(kAdminAccount.uid)
              .get();

      final adminAuthorized =
          authUser?.uid == kAdminAccount.uid &&
          adminDocument.exists &&
          adminDocument.data()?['role'] == UserRoles.admin;

      expect(
        adminAuthorized,
        isTrue,
        reason: 'INT-028: Administrator must be authenticated.',
      );

      // STEP 4: Retrieve actual user account.
      final retrievedUsers = await UserService().getAllUsers();

      final matchingUsers = retrievedUsers
          .where((user) => user.uid == kUserId)
          .toList();

      expect(matchingUsers, hasLength(1));

      final selectedUser = matchingUsers.single;

      // STEP 5: Open real AdminUsersScreen.
      await tester.pumpWidget(
        testAppShell(
          home: app.AdminUsersScreen(),
        ),
      );

      await tester.pump();

      for (var i = 0; i < 5; i++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      expect(
        find.byType(app.AdminUsersScreen),
        findsOneWidget,
      );

      // STEP 6: Select the tourist account.
      final userNameFinder = find.text(
        kUserName,
        skipOffstage: false,
      );

      expect(
        userNameFinder,
        findsWidgets,
        reason: 'INT-028: Account must appear in the list.',
      );

      await tester.ensureVisible(userNameFinder.first);
      await tester.tap(userNameFinder.first);
      await tester.pump();

      for (var i = 0; i < 5; i++) {
        await tester.pump(
          const Duration(milliseconds: 200),
        );
      }

      // STEP 7: Inspect displayed account details.
      final detailVisible = find
          .byType(app.AdminUserDetailScreen)
          .evaluate()
          .isNotEmpty;

      final nameVisible = find
          .text(kUserName)
          .evaluate()
          .isNotEmpty;

      final emailVisible = find
          .text(kUserEmail)
          .evaluate()
          .isNotEmpty;

      final roleVisible = find
          .text(UserRoles.label(UserRoles.tourist))
          .evaluate()
          .isNotEmpty;

      final statusVisible = find
          .text('ACTIVE')
          .evaluate()
          .isNotEmpty;

      final userDetailsRetrieved =
          detailVisible &&
          nameVisible &&
          emailVisible &&
          roleVisible &&
          statusVisible &&
          selectedUser.uid == kUserId &&
          selectedUser.email == kUserEmail &&
          selectedUser.role == UserRoles.tourist &&
          selectedUser.accountStatus == 'active';

      final observed = <String, bool>{
        'userDetailsRetrieved': userDetailsRetrieved,
        'adminAuthorized': adminAuthorized,
      };

      print('INT-028 observed=$observed');

      expect(
        observed['userDetailsRetrieved'],
        isTrue,
        reason:
            'INT-028: Displayed account details '
            'must match Firestore data.',
      );

      expect(
        observed['adminAuthorized'],
        isTrue,
        reason:
            'INT-028: Administrator must be authorized.',
      );

      await unmountApp(tester);
    },
  );
}
