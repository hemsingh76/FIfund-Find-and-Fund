import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class AuthService {

  final FirebaseAuth _auth = FirebaseAuth.instance;
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;   //gets current user

  Future<String?> register(String email, String password, {String? name}) async{
    try{
      final cred= await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);

      // Save user's name in Firebase profile
      if (name != null && name.trim().isNotEmpty) {
        await cred.user?.updateDisplayName(name.trim());
      }

      // Create the public profile document (contact details stay hidden
      // until the user chooses to show them).
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .set({
          'displayName': name?.trim() ?? '',
          'showEmail': false,
          'showPhone': false,
          'verificationStatus': 'none',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // the account itself was created, so don't fail registration
      }


      return null;
    }


    on FirebaseAuthException catch(e){
      return _message(e.code);
    }

  }

  Future<String?> login(String email, String password) async{
    try{
      await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      return null;
    }
    on FirebaseAuthException catch(e){
      return _message(e.code);
    }

  }

  Future<void> logout() => _auth.signOut();

  /// Is the signed-in user an admin? An admin has a document users/{uid}
  /// with the field isAdmin = true (set by hand in the Firebase Console).
  Future<bool> isAdmin() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    return snap.data()?['isAdmin'] == true;
  }

  /// Live version of isAdmin(), used to show or hide the Admin button.
  Stream<bool> isAdminStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(false);
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) => snap.data()?['isAdmin'] == true);
  }

  Future<String?> updateName(String name) async {
    try {
      await _auth.currentUser?.updateDisplayName(name.trim());
      await _auth.currentUser?.reload();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    }
  }

  String _message(String code){
    switch(code){
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return 'Something went wrong ($code).';
    }
  }



}
