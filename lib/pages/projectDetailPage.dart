import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../custom_widgets/creator_widgets.dart';
import '../custom_widgets/project_extras.dart';
import '../custom_widgets/project_images.dart';
import '../services/project_service.dart';

class projectDetailPage extends StatefulWidget {
  final String projectId;
  const projectDetailPage({super.key, required this.projectId});

  @override
  State<projectDetailPage> createState() => _projectDetailPageState();
}

class _projectDetailPageState extends State<projectDetailPage> {
  final amountController = TextEditingController();
  final ProjectService _projectService = ProjectService();
  bool _loading = false;

  final List<int> quickAmounts = [500, 1000, 2000, 5000];

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _daysLeft(Map<String, dynamic> data) {
    final ends = data['endsAt'];
    if (ends is! Timestamp) return '${data['durationDays'] ?? '-'} days';
    final left = ends.toDate().difference(DateTime.now()).inDays;
    return left < 0 ? 'Ended' : '$left days left';
  }

  bool _hasEnded(Map<String, dynamic> data) {
    final ends = data['endsAt'];
    return ends is Timestamp && ends.toDate().isBefore(DateTime.now());
  }

  Future<void> _pledge() async {
    final amount = double.tryParse(amountController.text.trim());
    if (amount == null || amount <= 0) {
      _showMessage('Enter a valid pledge amount.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final error = await _projectService.pledge(
      projectId: widget.projectId,
      amount: amount,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      _showMessage(error);
      return;
    }

    amountController.clear();
    _showMessage('Thank you! You pledged Rs ${amount.toStringAsFixed(0)}.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Project Details')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _projectService.projectStream(widget.projectId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.data!.exists) {
            return const Center(child: Text('This project no longer exists.'));
          }

          final data = snapshot.data!.data()!;
          final goal = (data['goal'] ?? 0).toDouble();
          final raised = (data['raised'] ?? 0).toDouble();
          final progress = goal > 0 ? (raised / goal).clamp(0.0, 1.0) : 0.0;
          final percent =
          goal > 0 ? (raised / goal * 100).toStringAsFixed(0) : '0';
          final owner = (data['ownerName'] ?? '').toString();
          final ended = _hasEnded(data);
          final paused = data['fundingStatus'] == 'paused';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProjectImage(url: data['imageUrl'], height: 200),
                const SizedBox(height: 16),

                Text(
                  data['title'] ?? '',
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                Chip(label: Text(data['category'] ?? '')),
                const SizedBox(height: 8),

                // who is behind this campaign (with the verified tick)
                CreatorTile(uid: data['ownerId'], fallbackName: owner),
                const SizedBox(height: 8),

                LinearProgressIndicator(value: progress, minHeight: 10),
                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _stat('Rs ${raised.toStringAsFixed(0)}', 'raised'),
                    _stat('Rs ${goal.toStringAsFixed(0)}', 'goal'),
                    _stat('$percent%', 'funded'),
                    _stat(_daysLeft(data), 'remaining'),
                  ],
                ),
                const SizedBox(height: 24),

                const Text(
                  'About this project',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(data['description'] ?? '',
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 24),

                PublicMilestones(projectId: widget.projectId),
                const SizedBox(height: 24),

                PublicUpdates(projectId: widget.projectId),
                const SizedBox(height: 30),

                const Text(
                  'Back this project',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                if (ended)
                  const Text('This campaign has ended.',
                      style: TextStyle(color: Colors.red))
                else if (paused)
                  const Text(
                    'Funding is paused for this campaign until its next '
                    'milestone is approved.',
                    style: TextStyle(color: Colors.red),
                  )
                else ...[
                  Wrap(
                    spacing: 8,
                    children: quickAmounts
                        .map((a) => ActionChip(
                      label: Text('Rs $a'),
                      onPressed: () => setState(
                              () => amountController.text = '$a'),
                    ))
                        .toList(),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Pledge amount (Rs)',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _loading ? null : _pledge,
                      child: _loading
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                          : const Text(
                        'Pledge',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}