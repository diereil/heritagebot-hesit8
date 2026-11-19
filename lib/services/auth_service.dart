import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FacebookLinkRequiredException implements Exception {
  final String email;

  const FacebookLinkRequiredException(this.email);

  @override
  String toString() {
    final safeEmail = email.trim();
    final accountText = safeEmail.isEmpty ? 'this email address' : safeEmail;

    return 'A HeritageBot account already exists for $accountText using another sign-in method. '
        'Sign in with Continue with Gmail or your email/password using the same email. '
        'HeritageBot will link Facebook to that existing account automatically.';
  }
}

class FacebookLinkEmailMismatchException implements Exception {
  final String expectedEmail;
  final String signedInEmail;

  const FacebookLinkEmailMismatchException({
    required this.expectedEmail,
    required this.signedInEmail,
  });

  @override
  String toString() {
    return 'Facebook is waiting to be linked to $expectedEmail, but you signed in as '
        '$signedInEmail. Please use the same email address for both accounts.';
  }
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Keep the pending Facebook credential shared across AuthService instances.
  // AuthGate can rebuild the login screen as Firebase auth state changes, so an
  // instance-only field can lose the pending link before it is completed.
  static OAuthCredential? _pendingFacebookCredential;
  static String? _pendingFacebookEmail;

  void _clearPendingFacebookLink() {
    _pendingFacebookCredential = null;
    _pendingFacebookEmail = null;
  }

  Future<void> _linkPendingFacebookCredentialIfPossible() async {
    final pendingCredential = _pendingFacebookCredential;

    if (pendingCredential == null) {
      return;
    }

    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Facebook linking could not continue because the existing HeritageBot account is not signed in.',
      );
    }

    final expectedEmail = (_pendingFacebookEmail ?? '').trim().toLowerCase();
    final signedInEmail = (user.email ?? '').trim().toLowerCase();

    if (expectedEmail.isNotEmpty &&
        signedInEmail.isNotEmpty &&
        expectedEmail != signedInEmail) {
      await _auth.signOut();

      throw FacebookLinkEmailMismatchException(
        expectedEmail: expectedEmail,
        signedInEmail: signedInEmail,
      );
    }

    try {
      await user.linkWithCredential(pendingCredential);
      await user.reload();

      final refreshedUser = _auth.currentUser;
      final facebookIsLinked =
          refreshedUser?.providerData.any(
            (provider) => provider.providerId == 'facebook.com',
          ) ??
          false;

      if (!facebookIsLinked) {
        await _auth.signOut();
        throw Exception(
          'Facebook sign-in succeeded, but Firebase did not attach Facebook to the existing HeritageBot account. Please try the linking process again.',
        );
      }

      _clearPendingFacebookLink();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'provider-already-linked') {
        _clearPendingFacebookLink();
        return;
      }

      // Keep the app on the login screen when linking fails instead of allowing
      // AuthGate to continue with a partially completed sign-in.
      await _auth.signOut();

      if (e.code == 'credential-already-in-use') {
        _clearPendingFacebookLink();
        throw Exception(
          'This Facebook account is already linked to a different HeritageBot account.',
        );
      }

      throw FirebaseAuthException(
        code: e.code,
        message:
            e.message ??
            'Facebook could not be linked to this HeritageBot account.',
        credential: e.credential,
        email: e.email,
      );
    } catch (e) {
      if (_auth.currentUser != null) {
        await _auth.signOut();
      }
      rethrow;
    }
  }

  Stream<User?> authChanges() => _auth.authStateChanges();

  bool isPasswordUser(User user) {
    return user.providerData.any((info) => info.providerId == 'password');
  }

  bool needsEmailVerification(User user) {
    return isPasswordUser(user) && !user.emailVerified;
  }

  Future<void> loginWithEmail(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await _linkPendingFacebookCredentialIfPossible();
  }

  Future<UserCredential> signupWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      final safeName = displayName?.trim() ?? '';
      if (safeName.isNotEmpty) {
        await user.updateDisplayName(safeName);
      }
      await user.sendEmailVerification();
    }

    return credential;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final trimmedEmail = email.trim();

    if (trimmedEmail.isEmpty) {
      throw FirebaseAuthException(
        code: 'empty-email',
        message: 'Please enter your email address first.',
      );
    }

    await _auth.sendPasswordResetEmail(email: trimmedEmail);
  }

  Future<void> changeCurrentUserPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No user is currently signed in.',
      );
    }

    if (!isPasswordUser(user)) {
      throw FirebaseAuthException(
        code: 'not-password-user',
        message:
            'Password change is only available for email/password accounts. Google and Facebook accounts must change their password from their provider.',
      );
    }

    final email = user.email;

    if (email == null || email.trim().isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-email',
        message: 'This account has no email address.',
      );
    }

    if (currentPassword.trim().isEmpty) {
      throw FirebaseAuthException(
        code: 'empty-current-password',
        message: 'Please enter your current password.',
      );
    }

    if (newPassword.trim().length < 6) {
      throw FirebaseAuthException(
        code: 'weak-password',
        message: 'New password must be at least 6 characters.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email.trim(),
      password: currentPassword,
    );

    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword.trim());
  }

  Future<void> resendEmailVerification() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('No user is currently signed in.');
    }

    await user.sendEmailVerification();
  }

  Future<bool> reloadAndCheckVerified() async {
    final user = _auth.currentUser;

    if (user == null) {
      return false;
    }

    await user.reload();

    final refreshedUser = _auth.currentUser;
    return refreshedUser?.emailVerified ?? false;
  }

  Future<void> signInWithGoogle() async {
    try {
      await GoogleSignIn.instance.signOut();

      final GoogleSignInAccount googleUser = await GoogleSignIn.instance
          .authenticate();

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      if (googleAuth.idToken == null) {
        throw Exception(
          'Google login failed because no ID token was returned. Please check SHA-1/SHA-256 and google-services.json.',
        );
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
      await _linkPendingFacebookCredentialIfPossible();
    } on FacebookLinkEmailMismatchException {
      rethrow;
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      throw Exception('Google login error: $e');
    }
  }

  Future<void> signInWithFacebook() async {
    final LoginResult result = await FacebookAuth.instance.login(
      permissions: ['email', 'public_profile'],
    );

    if (result.status != LoginStatus.success || result.accessToken == null) {
      throw Exception('Facebook login was cancelled or failed.');
    }

    final String token = result.accessToken!.tokenString;
    final OAuthCredential credential = FacebookAuthProvider.credential(token);

    try {
      await _auth.signInWithCredential(credential);
      _clearPendingFacebookLink();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'account-exists-with-different-credential') {
        // Keep the fresh credential created from the Facebook access token.
        // This is more reliable than depending on e.credential from the error.
        _pendingFacebookCredential = credential;
        _pendingFacebookEmail = e.email?.trim().toLowerCase();

        throw FacebookLinkRequiredException(e.email ?? '');
      }

      rethrow;
    }
  }

  Future<void> logout() async {
    _clearPendingFacebookLink();
    await GoogleSignIn.instance.signOut();
    await FacebookAuth.instance.logOut();
    await _auth.signOut();
  }
}
