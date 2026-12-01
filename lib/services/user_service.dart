import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_service.dart';

/// Everything about a user's profile and creator verification.
///
/// users/{uid}                      -> PUBLIC profile (anyone can read it)
///     displayName, bio, location, website, photoUrl
///     email, phone                 -> only filled in when the user chose to
///                                     show them to backers, otherwise ''
///     showEmail, showPhone
///     verificationStatus           -> 'none' | 'pending' | 'verified' | 'rejected'
///     verificationNote, verificationMessage, verificationImageUrl
///     isAdmin                      -> set by hand in the Firebase Console
/// users/{uid}/private/contact      -> the user's real email and phone, so they
///                                     can edit them even when hidden
class UserService {
  final _users = FirebaseFirestore.instance.collection('users');

  // ---------------- reading ----------------

  Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream(String uid) {
    return _users.doc(uid).snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getProfile(String uid) {
    return _users.doc(uid).get();
  }

  /// The owner's own email and phone (kept apart from the public profile).
  Future<Map<String, dynamic>> getPrivateContact(String uid) async {
    final snap = await _users.doc(uid).collection('private').doc('contact').get();
    return snap.data() ?? {};
  }

  // ---------------- saving the profile ----------------

  /// Returns null on success, or an error message.
  /// Only profile fields are written here. Verification fields and isAdmin are
  /// never touched, because the write uses merge.
  Future<String?> saveProfile({
    required String name,
    required String bio,
    required String phone,
    required String contactEmail,
    required String location,
    required String website,
    required bool showEmail,
    required bool showPhone,
    String? photoUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You must be logged in.';

    try {
      await user.updateDisplayName(name);

      final ref = _users.doc(user.uid);
      final batch = FirebaseFirestore.instance.batch();

      final publicData = <String, dynamic>{
        'displayName': name,
        'bio': bio,
        'location': location,
        'website': website,
        // the public copy only holds contact details the user agreed to share
        'email': showEmail ? contactEmail : '',
        'phone': showPhone ? phone : '',
        'showEmail': showEmail,
        'showPhone': showPhone,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (photoUrl != null) publicData['photoUrl'] = photoUrl;

      batch.set(ref, publicData, SetOptions(merge: true));
      batch.set(
        ref.collection('private').doc('contact'),
        {'email': contactEmail, 'phone': phone},
        SetOptions(merge: true),
      );

      await batch.commit();
      await user.reload();
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not save profile (${e.code}).';
    }
  }

  // ---------------- verification (creator side) ----------------

  /// A creator asks to be verified. An admin reviews the request.
  Future<String?> requestVerification({
    required String message,
    String? imageUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You must be logged in.';
    if ((user.displayName ?? '').trim().isEmpty) {
      return 'Add your name to your profile first.';
    }

    try {
      final ref = _users.doc(user.uid);
      final snap = await ref.get();
      final status = snap.data()?['verificationStatus'];

      if (status == 'verified') return 'You are already verified.';
      if (status == 'pending') return 'Your request is already under review.';

      await ref.set({
        'verificationStatus': 'pending',
        'verificationMessage': message,
        'verificationImageUrl': imageUrl,
        'verificationNote': '',
        'verificationRequestedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not send request (${e.code}).';
    }
  }

  // ---------------- verification (admin side) ----------------

  Stream<QuerySnapshot<Map<String, dynamic>>> pendingVerificationsStream() {
    return _users.where('verificationStatus', isEqualTo: 'pending').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> verifiedCreatorsStream() {
    return _users.where('verificationStatus', isEqualTo: 'verified').snapshots();
  }

  /// Admins only. status: 'verified', 'rejected' or 'none' (revoke).
  Future<String?> setVerification({
    required String uid,
    required String status,
    String note = '',
  }) async {
    if (!await AuthService().isAdmin()) {
      return 'Only admins can change verification.';
    }

    try {
      final data = <String, dynamic>{
        'verificationStatus': status,
        'verificationNote': note,
        'verificationReviewedAt': FieldValue.serverTimestamp(),
        'verificationReviewedBy': FirebaseAuth.instance.currentUser?.uid,
      };
      await _users.doc(uid).set(data, SetOptions(merge: true));
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not update verification (${e.code}).';
    }
  }
}
