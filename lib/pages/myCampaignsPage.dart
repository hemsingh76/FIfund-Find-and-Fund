import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../custom_widgets/empty_state.dart';
import '../custom_widgets/project_images.dart';
import '../services/auth_service.dart';
import '../services/project_service.dart';

class myCampaignsPage extends StatelessWidget {
  const myCampaignsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('My Campaigns')),
      body: user == null
          ? const Center(child: Text('Not logged in.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ProjectService().myProjectsStream(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs.toList();

          // newest first (sorted here so no Firestore index is needed)
          docs.sort((a, b) {
            final ta = a.data()['createdAt'];
            final tb = b.data()['createdAt'];
            if (ta is! Timestamp || tb is! Timestamp) return 0;
            return tb.compareTo(ta);
          });

          if (docs.isEmpty) {
            return const EmptyState(
              icon: Icons.campaign_outlined,
              message: "You haven't created any campaigns yet.\nTap Create to start one!",
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final data = docs[i].data();
              final goal = (data['goal'] ?? 0).toDouble();
              final raised = (data['raised'] ?? 0).toDouble();
              final progress =
              goal > 0 ? (raised / goal).clamp(0.0, 1.0) : 0.0;

              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  // next step: this will open the manage page instead
                  onTap: () => context.push('/manage/${docs[i].id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 90,
                          child: ProjectImage(
                              url: data['imageUrl'], height: 90),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['title'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                data['category'] ?? '',
                                style: TextStyle(
                                    color: Colors.grey.shade700),
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                  value: progress, minHeight: 6),
                              const SizedBox(height: 4),
                              Text(
                                'Rs ${raised.toStringAsFixed(0)} of Rs ${goal.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}