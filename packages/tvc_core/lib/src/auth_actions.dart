import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract class AuthActions {
  /// Native Google sign-in (Credential Manager on Android), then a Firebase credential sign-in.
  /// Returns normally if the user cancels.
  Future<void> signInWithGoogle();

  Future<void> signOut();

  /// Deletes the Auth user, signing in again with Google first if Firebase asks for a recent login.
  Future<void> deleteUser();
}

class FirebaseAuthActions implements AuthActions {
  /// [serverClientId] is the web OAuth client (client_type 3) from google-services.json.
  FirebaseAuthActions({this.serverClientId});

  final String? serverClientId;
  static Future<void>? _init;

  Future<OAuthCredential?> _googleCredential() async {
    await (_init ??= GoogleSignIn.instance.initialize(serverClientId: serverClientId));
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return GoogleAuthProvider.credential(idToken: account.authentication.idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    final cred = await _googleCredential();
    if (cred != null) await FirebaseAuth.instance.signInWithCredential(cred);
  }

  @override
  Future<void> signOut() => FirebaseAuth.instance.signOut();

  @override
  Future<void> deleteUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      final cred = await _googleCredential();
      if (cred == null) return;
      await user.reauthenticateWithCredential(cred);
      await user.delete();
    }
  }
}

/// Override in the app with `FirebaseAuthActions(serverClientId: ...)`, and in tests with a fake [AuthActions].
final authActionsProvider = Provider<AuthActions>((_) => FirebaseAuthActions());
