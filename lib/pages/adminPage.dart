import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../custom_widgets/creator_widgets.dart';
import '../custom_widgets/project_extras.dart';
import '../custom_widgets/project_images.dart';
import '../services/auth_service.dart';
import '../services/project_service.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';

/// The separate admin dashboard. Admins land here after login (the router
/// sends them) and have their own navigation, apart from the user app.
class adminPage extends StatefulWidget {
  const adminPage({super.key});

  @override
  State<adminPage> createState() => _adminPageState();
}

class _adminPageState extends State<adminPage> {
  int _index = 0;
  late final Stream<bool> _adminStream = AuthService().isAdminStream();

  static const _titles = [
    'Overview',
    'Milestone reviews',
    'Creator verification',
    'Funding control',
  ];

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _adminStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // keep non-admins out
        if (snapshot.data != true) {
          return Scaffold(
            appBar: AppBar(title: const Text('Admin')),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('You do not have admin access.'),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => AuthService().logout(),
                    child: const Text('Log out'),
                  ),
                ],
              ),
            ),
          );
        }

        final tabs = <Widget>[
          _OverviewTab(onJump: (i) => setState(() => _index = i)),
          const _ReviewsTab(),
          const _VerificationTab(),
          const _FundingTab(),
        ];

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppTheme.card,
            foregroundColor: Colors.white,
            centerTitle: false,
            titleSpacing: 20,
            title: Row(
              children: [
                const Icon(Icons.admin_panel_settings, size: 24),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    _titles[_index],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Log out',
                icon: const Icon(Icons.logout),
                onPressed: () => AuthService().logout(),
              ),
            ],
          ),
          body: IndexedStack(index: _index, children: tabs),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: 'Overview',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.fact_check_outlined),
                      selectedIcon: Icon(Icons.fact_check),
                      label: 'Reviews',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.verified_outlined),
                      selectedIcon: Icon(Icons.verified),
                      label: 'Creators',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.toggle_on_outlined),
                      selectedIcon: Icon(Icons.toggle_on),
                      label: 'Funding',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------
// Overview: numbers at a glance, tap a card to jump to its section
// ------------------------------------------------------------------

class _OverviewTab extends StatelessWidget {
  final void Function(int) onJump;
  const _OverviewTab({required this.onJump});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Needs your attention',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _LiveCount(
                stream: ProjectService().reviewProjectsStream(),
                builder: (n) => _StatCard(
                  icon: Icons.fact_check,
                  value: '$n',
                  label: 'Milestones to review',
                  highlight: n > 0,
                  onTap: () => onJump(1),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _LiveCount(
                stream: UserService().pendingVerificationsStream(),
                builder: (n) => _StatCard(
                  icon: Icons.verified,
                  value: '$n',
                  label: 'Verification requests',
                  highlight: n > 0,
                  onTap: () => onJump(2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          'Platform',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ProjectService().projectsStream(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('Error: ${snapshot.error}');
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data!.docs;
            var paused = 0;
            double raised = 0;
            for (final d in docs) {
              final m = d.data();
              if (m['fundingStatus'] == 'paused') paused++;
              raised += (m['raised'] ?? 0).toDouble();
            }

            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.campaign,
                        value: '${docs.length}',
                        label: 'Campaigns',
                        onTap: () => onJump(3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.pause_circle,
                        value: '$paused',
                        label: 'Funding paused',
                        onTap: () => onJump(3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _StatCard(
                  icon: Icons.payments,
                  value: 'Rs ${raised.toStringAsFixed(0)}',
                  label: 'Raised across all campaigns',
                  wide: true,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Shows the number of documents in a stream.
class _LiveCount extends StatelessWidget {
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final Widget Function(int count) builder;
  const _LiveCount({required this.stream, required this.builder});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) =>
          builder(snapshot.data?.docs.length ?? 0),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool highlight;
  final bool wide;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.highlight = false,
    this.wide = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = highlight ? AppTheme.card : Colors.white;
    final fg = highlight ? Colors.white : AppTheme.navy;
    final sub = highlight ? Colors.white70 : AppTheme.hint;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: highlight ? Colors.white : AppTheme.greenDark),
              const SizedBox(height: 10),
              Text(
                value,
                style: TextStyle(
                    fontSize: wide ? 28 : 30,
                    fontWeight: FontWeight.w900,
                    color: fg),
              ),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: sub)),
            ],
          ),
        ),
      ),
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

    // (not disposed here: the dialog is still animating closed and would
    // crash if its text field lost the controller)
    final note = noteController.text.trim();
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

    // (not disposed here: the dialog is still animating closed and would
    // crash if its text field lost the controller)
    final note = noteController.text.trim();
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
