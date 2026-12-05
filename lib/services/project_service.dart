import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class ProjectService {
  final _projects = FirebaseFirestore.instance.collection('projects');

  static const _cloudName = 'qrzicw7s';        // from the Cloudinary dashboard
  static const _uploadPreset = 'Fifund';  // unsigned preset name

  /// Live list of all projects, newest first.
  Stream<QuerySnapshot<Map<String, dynamic>>> projectsStream() {
    return _projects.orderBy('createdAt', descending: true).snapshots();
  }

  /// Live data of one project.
  Stream<DocumentSnapshot<Map<String, dynamic>>> projectStream(String id) {
    return _projects.doc(id).snapshots();
  }

  /// Projects created by this user.
  Stream<QuerySnapshot<Map<String, dynamic>>> myProjectsStream(String uid) {
    return _projects.where('ownerId', isEqualTo: uid).snapshots();
  }

  /// Projects this user has pledged to.
  Stream<QuerySnapshot<Map<String, dynamic>>> backedProjectsStream(String uid) {
    return _projects.where('backerIds', arrayContains: uid).snapshots();
  }

  /// Uploads the image to Cloudinary and returns its URL, or null on failure.
  Future<String?> uploadImage(Uint8List bytes) async {
    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: 'project.jpg'),
        );

      final response =
      await request.send().timeout(const Duration(seconds: 30));
      final body = await response.stream.bytesToString();

      if (response.statusCode != 200) return null;
      return (jsonDecode(body) as Map<String, dynamic>)['secure_url'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Returns null on success, or an error message.
  Future<String?> createProject({
    required String title,
    required String category,
    required double goal,
    required int durationDays,
    required String description,
    String? imageUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You must be logged in.';

    try {
      await _projects.add({
        'title': title,
        'category': category,
        'goal': goal,
        'raised': 0,
        'durationDays': durationDays,
        'description': description,
        'imageUrl': imageUrl,
        'fundingStatus': 'active',     // admin can change this
        'hasPendingReview': false,     // true while a milestone awaits review
        'ownerId': user.uid,
        'ownerName': user.displayName ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'endsAt': Timestamp.fromDate(
          DateTime.now().add(Duration(days: durationDays)),
        ),
      });
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not save project (${e.code}).';
    }
  }

  /// Reads one project once (used to fill the edit form).
  Future<DocumentSnapshot<Map<String, dynamic>>> getProject(String id) {
    return _projects.doc(id).get();
  }

  /// Updates the editable fields. Returns null on success, or an error message.
  /// If imageUrl is null, the existing image is kept.
  Future<String?> updateProject({
    required String id,
    required String title,
    required String category,
    required String description,
    String? imageUrl,
  }) async {
    try {
      final fields = <String, dynamic>{
        'title': title,
        'category': category,
        'description': description,
      };
      if (imageUrl != null) fields['imageUrl'] = imageUrl;

      await _projects.doc(id).update(fields);
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not update project (${e.code}).';
    }
  }

  /// Saves a pledge AFTER the money was paid through eSewa and verified.
  /// The pledge document id is the payment's unique id, so the same payment
  /// can never be counted twice (calling this again is safe).
  /// Returns null on success, or an error message.
  Future<String?> recordPledge({
    required String projectId,
    required double amount,
    required String transactionUuid,
    required String transactionCode,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You must be logged in.';

    final ref = _projects.doc(projectId);
    final pledgeRef = ref.collection('pledges').doc(transactionUuid);
    String? problem;

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) {
          problem = 'This project no longer exists.';
          return;
        }
        final data = snap.data()!;

        if (data['ownerId'] == user.uid) {
          problem = 'You cannot back your own project.';
          return;
        }
        if (data['fundingStatus'] == 'paused') {
          problem = 'Funding is paused for this campaign.';
          return;
        }
        final ends = data['endsAt'];
        if (ends is Timestamp && ends.toDate().isBefore(DateTime.now())) {
          problem = 'This campaign has ended.';
          return;
        }

        // already saved earlier (for example a retry)? then there is nothing to do
        final existing = await tx.get(pledgeRef);
        if (existing.exists) return;

        tx.set(pledgeRef, {
          'userId': user.uid,
          'userName': user.displayName ?? '',
          'amount': amount,
          'method': 'esewa',
          'transactionUuid': transactionUuid,
          'transactionCode': transactionCode,
          'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(ref, {
          'raised': FieldValue.increment(amount),
          'backerIds': FieldValue.arrayUnion([user.uid]),
          'lastPledgeId': transactionUuid,
        });
      });
      return problem;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not save pledge (${e.code}).';
    }
  }

  // ---------------- update log ----------------

  Stream<QuerySnapshot<Map<String, dynamic>>> updatesStream(String projectId) {
    return _projects
        .doc(projectId)
        .collection('updates')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<String?> postUpdate({
    required String projectId,
    required String text,
    String? imageUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You must be logged in.';

    try {
      await _projects.doc(projectId).collection('updates').add({
        'text': text,
        'imageUrl': imageUrl,
        'authorId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not post update (${e.code}).';
    }
  }

  // ---------------- milestones ----------------

  Stream<QuerySnapshot<Map<String, dynamic>>> milestonesStream(String projectId) {
    return _projects
        .doc(projectId)
        .collection('milestones')
        .orderBy('dueDate')
        .snapshots();
  }

  Future<String?> addMilestone({
    required String projectId,
    required String title,
    required String description,
    required double amount,
    required DateTime dueDate,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You must be logged in.';

    try {
      final projectRef = _projects.doc(projectId);
      final project = await projectRef.get();
      final data = project.data();
      if (data == null) return 'This campaign no longer exists.';
      if (data['ownerId'] != user.uid) {
        return 'Only the owner can add milestones.';
      }

      // the milestones together must not ask for more than the funding goal
      final goal = (data['goal'] ?? 0).toDouble();
      final existing = await projectRef.collection('milestones').get();
      final used = existing.docs.fold<double>(
        0,
        (sum, d) => sum + (d.data()['amount'] ?? 0).toDouble(),
      );
      if (used + amount > goal) {
        return 'Milestones would total Rs ${(used + amount).toStringAsFixed(0)}, '
            'more than the goal of Rs ${goal.toStringAsFixed(0)}.';
      }

      await projectRef.collection('milestones').add({
        'title': title,
        'description': description,
        'amount': amount,
        'dueDate': Timestamp.fromDate(dueDate),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not add milestone (${e.code}).';
    }
  }

  /// The creator sends proof that a milestone is done. An admin reviews it.
  Future<String?> submitMilestoneProof({
    required String projectId,
    required String milestoneId,
    required String proofText,
    String? proofImageUrl,
  }) async {
    try {
      final projectRef = _projects.doc(projectId);
      final batch = FirebaseFirestore.instance.batch();

      batch.update(projectRef.collection('milestones').doc(milestoneId), {
        'status': 'submitted',
        'proofText': proofText,
        'proofImageUrl': proofImageUrl,
        'submittedAt': FieldValue.serverTimestamp(),
      });
      // flag on the project so the admin can find it quickly
      batch.update(projectRef, {'hasPendingReview': true});

      await batch.commit();
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not submit proof (${e.code}).';
    }
  }

  // ---------------- admin ----------------

  /// Projects that have at least one milestone waiting for review.
  Stream<QuerySnapshot<Map<String, dynamic>>> reviewProjectsStream() {
    return _projects.where('hasPendingReview', isEqualTo: true).snapshots();
  }

  /// The milestones of one project that are waiting for review.
  Stream<QuerySnapshot<Map<String, dynamic>>> submittedMilestonesStream(
      String projectId) {
    return _projects
        .doc(projectId)
        .collection('milestones')
        .where('status', isEqualTo: 'submitted')
        .snapshots();
  }

  /// Approve or reject a submitted milestone (admins only).
  /// When rejecting, pauseFunding can stop further funding at the same time.
  Future<String?> reviewMilestone({
    required String projectId,
    required String milestoneId,
    required bool approve,
    String note = '',
    bool pauseFunding = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'You must be logged in.';
    if (!await AuthService().isAdmin()) {
      return 'Only admins can review milestones.';
    }

    try {
      final projectRef = _projects.doc(projectId);

      await projectRef.collection('milestones').doc(milestoneId).update({
        'status': approve ? 'approved' : 'rejected',
        'adminNote': note,
        'reviewedBy': user.uid,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

      // does this project still have anything waiting for review?
      final remaining = await projectRef
          .collection('milestones')
          .where('status', isEqualTo: 'submitted')
          .limit(1)
          .get();

      final changes = <String, dynamic>{
        'hasPendingReview': remaining.docs.isNotEmpty,
      };
      if (!approve && pauseFunding) changes['fundingStatus'] = 'paused';

      await projectRef.update(changes);
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not save the review (${e.code}).';
    }
  }

  /// Pause or resume funding for a campaign (admins only).
  Future<String?> setFundingPaused({
    required String projectId,
    required bool paused,
  }) async {
    if (!await AuthService().isAdmin()) {
      return 'Only admins can change funding status.';
    }
    try {
      await _projects.doc(projectId).update({
        'fundingStatus': paused ? 'paused' : 'active',
      });
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not change funding status (${e.code}).';
    }
  }
}
