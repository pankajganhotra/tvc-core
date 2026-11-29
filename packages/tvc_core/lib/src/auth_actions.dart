import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class AuthActions {
  Future<void> signOut();

  /// Deletes the Auth user, signing in again with Google first if Firebase asks for a recent login.
  Future<void> deleteUser();
}

class FirebaseAuthActions implements AuthActions {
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
      await user.reauthenticateWithProvider(GoogleAuthProvider());
      await user.delete();
    }
  }
}

/// Override in tests with a fake [AuthActions].
final authActionsProvider = Provider<AuthActions>((_) => FirebaseAuthActions());
