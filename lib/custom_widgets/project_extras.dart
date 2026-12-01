import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/project_service.dart';
import 'project_images.dart';

String formatDate(dynamic ts) {
  if (ts is! Timestamp) return '';
  final d = ts.toDate();
  return '${d.day}/${d.month}/${d.year}';
}

Widget statusChip(String status) {
  Color color;
  switch (status) {
    case 'submitted':
      color = Colors.orange.shade100;
      break;
    case 'approved':
      color = Colors.green.shade100;
      break;
    case 'rejected':
      color = Colors.red.shade100;
      break;
    default:
      color = Colors.grey.shade300; // pending
  }
  return Chip(
    label: Text(status),
    backgroundColor: color,
    visualDensity: VisualDensity.compact,
  );
}

/// One update-log entry: date, text, optional picture.
class UpdateCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const UpdateCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final hasImage = (data['imageUrl'] ?? '').toString().isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formatDate(data['createdAt']),
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 6),
            Text(data['text'] ?? '', style: const TextStyle(fontSize: 15)),
            if (hasImage) ...[
              const SizedBox(height: 10),
              ProjectImage(url: data['imageUrl'], height: 170),
            ],
          ],
        ),
      ),
    );
  }
}

/// Read-only updates section for the public details page.
class PublicUpdates extends StatelessWidget {
  final String projectId;
  const PublicUpdates({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Updates',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ProjectService().updatesStream(projectId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const SizedBox.shrink();
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Text('No updates yet.');
            return Column(
              children: docs.map((d) => UpdateCard(data: d.data())).toList(),
            );
          },
        ),
      ],
    );
  }
}

/// Read-only milestones section for the public details page.
class PublicMilestones extends StatelessWidget {
  final String projectId;
  const PublicMilestones({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Milestones',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ProjectService().milestonesStream(projectId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const SizedBox.shrink();
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Text('No milestones yet.');
            return Column(
              children: docs.map((d) {
                final m = d.data();
                final amount = (m['amount'] ?? 0).toDouble();
                return Card(
                  child: ListTile(
                    title: Text(m['title'] ?? ''),
                    subtitle: Text(
                      'Rs ${amount.toStringAsFixed(0)} • due ${formatDate(m['dueDate'])}',
                    ),
                    trailing: statusChip((m['status'] ?? 'pending').toString()),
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
