import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../custom_widgets/creator_widgets.dart';
import '../services/project_service.dart';
import '../services/user_service.dart';
import 'dashboard.dart' show ProjectCard;

/// The public page of a creator: what backers see.
class creatorProfilePage extends StatelessWidget {
  final String uid;
  const creatorProfilePage({super.key, required this.uid});

  void _copy(BuildContext context, String text, String what) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what copied.')));
  }

  Widget _infoRow(BuildContext context, IconData icon, String text,
      {String? copyLabel}) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(text),
      trailing: copyLabel == null ? null : const Icon(Icons.copy, size: 18),
      onTap: copyLabel == null ? null : () => _copy(context, text, copyLabel),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Creator')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: UserService().profileStream(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.data() ?? {};
          final name = (data['displayName'] ?? '').toString();
          final bio = (data['bio'] ?? '').toString();
          final location = (data['location'] ?? '').toString();
          final website = (data['website'] ?? '').toString();
          final email = (data['email'] ?? '').toString(); // empty if hidden
          final phone = (data['phone'] ?? '').toString(); // empty if hidden
          final verified = data['verificationStatus'] == 'verified';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ----- header -----
              Center(
                child: UserAvatar(url: data['photoUrl'], name: name, radius: 50),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      name.isEmpty ? 'Creator' : name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (verified) ...[
                    const SizedBox(width: 6),
                    const VerifiedBadge(size: 24),
                  ],
                ],
              ),
              if (verified)
                const Center(
                  child: Text('Verified creator',
                      style: TextStyle(color: Colors.blue)),
                ),
              const SizedBox(height: 16),

              // ----- about + details -----
              if (bio.isNotEmpty) ...[
                Text(bio, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 12),
              ],
              if (location.isNotEmpty)
                _infoRow(context, Icons.location_on_outlined, location),
              if (website.isNotEmpty)
                _infoRow(context, Icons.link, website, copyLabel: 'Link'),
              if (email.isNotEmpty)
                _infoRow(context, Icons.email_outlined, email,
                    copyLabel: 'Email'),
              if (phone.isNotEmpty)
                _infoRow(context, Icons.phone_outlined, phone,
                    copyLabel: 'Phone number'),

              if (bio.isEmpty &&
                  location.isEmpty &&
                  website.isEmpty &&
                  email.isEmpty &&
                  phone.isEmpty)
                Text('This creator has not added any details yet.',
                    style: TextStyle(color: Colors.grey.shade700)),

              const SizedBox(height: 24),

              // ----- campaigns -----
              const Text('Campaigns',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: ProjectService().myProjectsStream(uid),
                builder: (context, snap) {
                  if (!snap.hasData) return const SizedBox.shrink();
                  final docs = snap.data!.docs.toList();
                  if (docs.isEmpty) {
                    return const Text('No campaigns yet.');
                  }

                  // newest first (sorted here so no Firestore index is needed)
                  docs.sort((a, b) {
                    final ta = a.data()['createdAt'];
                    final tb = b.data()['createdAt'];
                    if (ta is! Timestamp || tb is! Timestamp) return 0;
                    return tb.compareTo(ta);
                  });

                  return Column(
                    children: docs
                        .map((d) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ProjectCard(id: d.id, data: d.data()),
                            ))
                        .toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
