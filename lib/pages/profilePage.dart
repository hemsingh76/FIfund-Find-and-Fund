import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../custom_widgets/creator_widgets.dart';
import '../services/auth_service.dart';
import '../services/project_service.dart';
import '../services/user_service.dart';
import 'dashboard.dart' show ProjectCard;

class profilePage extends StatefulWidget {
  const profilePage({super.key});

  @override
  State<profilePage> createState() => _profilePageState();
}

class _profilePageState extends State<profilePage> {
  String selectedOptionProfile = "MyCampaign";
  final AuthService _authService = AuthService();
  final ProjectService _projectService = ProjectService();
  final UserService _userService = UserService();
  late final Stream<bool> _adminStream = _authService.isAdminStream();

  /// The small verification line in the header, tap to open the verify page.
  Widget _verificationLine(String status) {
    String text;
    Color color = Colors.white70;
    switch (status) {
      case 'verified':
        text = 'Verified creator';
        color = Colors.lightBlueAccent;
        break;
      case 'pending':
        text = 'Verification pending';
        color = Colors.orangeAccent;
        break;
      case 'rejected':
        text = 'Verification declined. Tap to try again';
        color = Colors.redAccent.shade100;
        break;
      default:
        text = 'Get verified';
    }

    return InkWell(
      onTap: () => context.push('/verification'),
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            decoration: status == 'none' ? TextDecoration.underline : null,
            decorationColor: color,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: Text('Not logged in.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Column(
        children: [
          // ---------- header (live: photo, name, tick, status) ----------
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _userService.profileStream(user.uid),
            builder: (context, snapshot) {
              final data = snapshot.data?.data() ?? {};
              final liveName = (data['displayName'] ?? '').toString();
              final name = liveName.isNotEmpty
                  ? liveName
                  : ((user.displayName ?? '').isNotEmpty
                      ? user.displayName!
                      : 'No name');
              final status = (data['verificationStatus'] ?? 'none').toString();

              return Container(
                width: double.infinity,
                color: Colors.deepPurpleAccent,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    UserAvatar(url: data['photoUrl'], name: name, radius: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 24,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (status == 'verified') ...[
                                const SizedBox(width: 6),
                                const VerifiedBadge(size: 22),
                              ],
                            ],
                          ),
                          Text(
                            user.email ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          _verificationLine(status),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // ---------- chips ----------
          Wrap(
            spacing: 20,
            children: [
              ChoiceChip(
                label: const Text("My campaigns"),
                selected: selectedOptionProfile == "MyCampaign",
                onSelected: (_) =>
                    setState(() => selectedOptionProfile = "MyCampaign"),
                selectedColor: Colors.green,
              ),
              ChoiceChip(
                label: const Text("Backed campaigns"),
                selected: selectedOptionProfile == "BackedCampaign",
                onSelected: (_) =>
                    setState(() => selectedOptionProfile = "BackedCampaign"),
                selectedColor: Colors.green,
              ),
            ],
          ),

          const SizedBox(height: 10),

          // ---------- list ----------
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: selectedOptionProfile == "MyCampaign"
                  ? _projectService.myProjectsStream(user.uid)
                  : _projectService.backedProjectsStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.toList();

                // newest first (sorted here to avoid needing an index)
                docs.sort((a, b) {
                  final ta = a.data()['createdAt'];
                  final tb = b.data()['createdAt'];
                  if (ta is! Timestamp || tb is! Timestamp) return 0;
                  return tb.compareTo(ta);
                });

                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      selectedOptionProfile == "MyCampaign"
                          ? "You haven't created any campaigns yet."
                          : "You haven't backed any campaigns yet.",
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => ProjectCard(
                    id: docs[i].id,
                    data: docs[i].data(),
                  ),
                );
              },
            ),
          ),

          // ---------- admin entry (only visible to admins) ----------
          StreamBuilder<bool>(
            stream: _adminStream,
            builder: (context, snapshot) {
              if (snapshot.data != true) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/admin'),
                    icon: const Icon(Icons.admin_panel_settings),
                    label: const Text('Admin panel'),
                  ),
                ),
              );
            },
          ),

          // ---------- actions ----------
          Container(
            width: double.infinity,
            color: Colors.deepPurpleAccent,
            padding: const EdgeInsets.symmetric(vertical: 4),
            margin: const EdgeInsets.all(20),
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () => context.push('/edit-profile'),
                  child: const Text(
                    'Edit profile',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/creator/${user.uid}'),
                  child: const Text(
                    'Public profile',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () => _authService.logout(),
                  child: const Text(
                    'Logout',
                    style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
