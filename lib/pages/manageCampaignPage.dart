import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../custom_widgets/project_images.dart';
import '../services/project_service.dart';

class manageCampaignPage extends StatelessWidget {
  final String projectId;
  const manageCampaignPage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Campaign')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ProjectService().projectStream(projectId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.data!.exists) {
            return const Center(child: Text('This campaign no longer exists.'));
          }

          final data = snapshot.data!.data()!;
          final goal = (data['goal'] ?? 0).toDouble();
          final raised = (data['raised'] ?? 0).toDouble();
          final progress = goal > 0 ? (raised / goal).clamp(0.0, 1.0) : 0.0;
          final status = (data['fundingStatus'] ?? 'active').toString();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ProjectImage(url: data['imageUrl'], height: 180),
              const SizedBox(height: 14),

              Text(
                data['title'] ?? '',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              Wrap(
                spacing: 8,
                children: [
                  Chip(label: Text(data['category'] ?? '')),
                  Chip(
                    label: Text('Funding: $status'),
                    backgroundColor: status == 'active'
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              LinearProgressIndicator(value: progress, minHeight: 8),
              const SizedBox(height: 6),
              Text('Rs ${raised.toStringAsFixed(0)} raised of Rs ${goal.toStringAsFixed(0)}'),
              if (status == 'paused') ...[
                const SizedBox(height: 10),
                const Text(
                  'Funding is paused by an admin. Check your milestones for '
                  'feedback, then submit proof or contact support.',
                  style: TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: 20),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text('Edit campaign'),
                  subtitle: const Text('Title, category, description, image'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/edit/$projectId'),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Update log'),
                  subtitle: const Text('Post news and pictures for your backers'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/updates/$projectId'),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.flag),
                  title: const Text('Milestones'),
                  subtitle: const Text('Plan and prove each funding stage'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/milestones/$projectId'),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.visibility),
                  title: const Text('View public page'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/project/$projectId'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}