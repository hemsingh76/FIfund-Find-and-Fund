import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../custom_widgets/creator_widgets.dart';
import '../custom_widgets/project_extras.dart';
import '../custom_widgets/project_images.dart';
import '../services/auth_service.dart';
import '../services/project_service.dart';
import '../services/user_service.dart';

/// Admin area: review milestone proofs and pause / resume funding.
class adminPage extends StatelessWidget {
  const adminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: AuthService().isAdminStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Admin')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        // keep non-admins out
        if (snapshot.data != true) {
          return Scaffold(
            appBar: AppBar(title: const Text('Admin')),
            body: const Center(child: Text('You do not have admin access.')),
          );
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Admin'),
              bottom: const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Milestone reviews'),
                  Tab(text: 'Verification'),
                  Tab(text: 'Funding control'),
                ],
              ),
            ),
            body: const TabBarView(
              children: [
                _ReviewsTab(),
                _VerificationTab(),
                _FundingTab(),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------
// Tab 1: milestones waiting for review
// ------------------------------------------------------------------

class _ReviewsTab extends StatelessWidget {
  const _ReviewsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ProjectService().reviewProjectsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final projects = snapshot.data!.docs;
        if (projects.isEmpty) {
          return const Center(child: Text('Nothing waiting for review.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: projects.length,
          itemBuilder: (context, i) => _ProjectReviews(
            projectId: projects[i].id,
            project: projects[i].data(),
          ),
        );
      },
    );
  }
}

class _ProjectReviews extends StatelessWidget {
  final String projectId;
  final Map<String, dynamic> project;
  const _ProjectReviews({required this.projectId, required this.project});

  Future<void> _approve(BuildContext context, String milestoneId) async {
    final error = await ProjectService().reviewMilestone(
      projectId: projectId,
      milestoneId: milestoneId,
      approve: true,
    );
    if (!context.mounted) return;
    _toast(context, error ?? 'Milestone approved.');
  }

  Future<void> _reject(BuildContext context, String milestoneId) async {
    final noteController = TextEditingController();
    bool pause = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Reject milestone'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: noteController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Reason for the creator',
                  border: OutlineInputBorder(),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: pause,
                onChanged: (v) => setLocal(() => pause = v ?? true),
                title: const Text('Also pause funding'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reject'),
            ),
          ],
        ),
      ),
    );

    final note = noteController.text.trim();
    noteController.dispose();
    if (confirmed != true) return;

    final error = await ProjectService().reviewMilestone(
      projectId: projectId,
      milestoneId: milestoneId,
      approve: false,
      note: note,
      pauseFunding: pause,
    );
    if (!context.mounted) return;
    _toast(context, error ?? 'Milestone rejected.');
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final owner = (project['ownerName'] ?? '').toString();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(project['title'] ?? '',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (owner.isNotEmpty)
              Text('by $owner', style: TextStyle(color: Colors.grey.shade700)),
            const Divider(),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ProjectService().submittedMilestonesStream(projectId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) return const Text('No submitted milestones.');

                return Column(
                  children: docs.map((d) {
                    final m = d.data();
                    final amount = (m['amount'] ?? 0).toDouble();
                    final hasProofImage =
                        (m['proofImageUrl'] ?? '').toString().isNotEmpty;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m['title'] ?? '',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          Text(
                            'Rs ${amount.toStringAsFixed(0)} • due ${formatDate(m['dueDate'])}',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 6),
                          Text('Promised: ${m['description'] ?? ''}'),
                          const SizedBox(height: 6),
                          Text('Proof: ${m['proofText'] ?? ''}'),
                          if (hasProofImage) ...[
                            const SizedBox(height: 8),
                            ProjectImage(url: m['proofImageUrl'], height: 150),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _approve(context, d.id),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Approve'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _reject(context, d.id),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                  ),
                                  child: const Text('Reject'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// Tab 2: pause / resume funding for any campaign
// ------------------------------------------------------------------

class _FundingTab extends StatelessWidget {
  const _FundingTab();

  Future<void> _toggle(
    BuildContext context,
    String projectId,
    String title,
    bool pause,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(pause ? 'Pause funding?' : 'Resume funding?'),
        content: Text(pause
            ? 'Backers will not be able to pledge to "$title" until you resume it.'
            : 'Backers will be able to pledge to "$title" again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(pause ? 'Pause' : 'Resume'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final error = await ProjectService()
        .setFundingPaused(projectId: projectId, paused: pause);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(error ?? (pause ? 'Funding paused.' : 'Funding resumed.'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ProjectService().projectsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No campaigns yet.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final data = docs[i].data();
            final paused = data['fundingStatus'] == 'paused';
            final title = (data['title'] ?? '').toString();

            return Card(
              child: SwitchListTile(
                title: Text(title),
                subtitle: Text(
                  paused ? 'Funding paused' : 'Funding active',
                  style: TextStyle(color: paused ? Colors.red : Colors.green),
                ),
                // switch ON = funding active
                value: !paused,
                onChanged: (active) =>
                    _toggle(context, docs[i].id, title, !active),
              ),
            );
          },
        );
      },
    );
  }
}

// ------------------------------------------------------------------
// Tab: verify creators
// ------------------------------------------------------------------

class _VerificationTab extends StatelessWidget {
  const _VerificationTab();

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _verify(BuildContext context, String uid) async {
    final error = await UserService().setVerification(
      uid: uid,
      status: 'verified',
    );
    if (!context.mounted) return;
    _toast(context, error ?? 'Creator verified.');
  }

  Future<void> _reject(BuildContext context, String uid) async {
    final noteController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline request'),
        content: TextField(
          controller: noteController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Reason for the creator',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Decline'),
          ),
        ],
      ),
    );

    final note = noteController.text.trim();
    noteController.dispose();
    if (confirmed != true) return;

    final error = await UserService().setVerification(
      uid: uid,
      status: 'rejected',
      note: note,
    );
    if (!context.mounted) return;
    _toast(context, error ?? 'Request declined.');
  }

  Future<void> _revoke(BuildContext context, String uid, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove verification?'),
        content: Text('$name will lose the verified tick.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final error = await UserService().setVerification(
      uid: uid,
      status: 'none',
      note: 'Verification was removed by an admin.',
    );
    if (!context.mounted) return;
    _toast(context, error ?? 'Verification removed.');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Pending requests',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: UserService().pendingVerificationsStream(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('Error: ${snapshot.error}');
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Text('No pending requests.');

            return Column(
              children: docs.map((d) {
                final u = d.data();
                final name = (u['displayName'] ?? '').toString();
                final bio = (u['bio'] ?? '').toString();
                final location = (u['location'] ?? '').toString();
                final website = (u['website'] ?? '').toString();
                final hasImage =
                    (u['verificationImageUrl'] ?? '').toString().isNotEmpty;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            UserAvatar(url: u['photoUrl'], name: name),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                name.isEmpty ? 'No name' : name,
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        if (bio.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('Bio: $bio'),
                        ],
                        if (location.isNotEmpty) Text('Location: $location'),
                        if (website.isNotEmpty) Text('Website: $website'),
                        const SizedBox(height: 8),
                        Text('Their message: ${u['verificationMessage'] ?? ''}'),
                        if (hasImage) ...[
                          const SizedBox(height: 8),
                          ProjectImage(
                              url: u['verificationImageUrl'], height: 160),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _verify(context, d.id),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Verify'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _reject(context, d.id),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                child: const Text('Decline'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),

        const SizedBox(height: 24),
        const Text('Verified creators',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: UserService().verifiedCreatorsStream(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('Error: ${snapshot.error}');
            if (!snapshot.hasData) return const SizedBox.shrink();
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Text('No verified creators yet.');

            return Column(
              children: docs.map((d) {
                final u = d.data();
                final name = (u['displayName'] ?? '').toString();
                return Card(
                  child: ListTile(
                    leading: UserAvatar(url: u['photoUrl'], name: name),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(name.isEmpty ? 'No name' : name,
                              overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 6),
                        const VerifiedBadge(),
                      ],
                    ),
                    trailing: TextButton(
                      onPressed: () => _revoke(context, d.id, name),
                      child: const Text('Remove',
                          style: TextStyle(color: Colors.red)),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
