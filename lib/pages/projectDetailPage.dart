import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../custom_widgets/creator_widgets.dart';
import '../custom_widgets/project_extras.dart';
import '../custom_widgets/project_images.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/esewa_service.dart';
import '../services/project_service.dart';
import 'esewaPaymentPage.dart';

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

  /// Step 1: pay on eSewa. Step 2: only if the payment is verified, save it.
  Future<void> _payWithEsewa(String projectTitle) async {
    final amount = int.tryParse(amountController.text.trim());
    if (amount == null || amount <= 0) {
      _showMessage('Enter a valid pledge amount.');
      return;
    }
    if (amount > EsewaService.maxAmount) {
      _showMessage('The most you can pledge at once is Rs ${EsewaService.maxAmount}.');
      return;
    }

    FocusScope.of(context).unfocus();

    final outcome = await Navigator.of(context).push<EsewaOutcome>(
      MaterialPageRoute(
        builder: (_) => esewaPaymentPage(
          projectTitle: projectTitle,
          amount: amount,
        ),
      ),
    );
    if (!mounted) return;

    if (outcome == null) {
      _showMessage('Payment cancelled.');
      return;
    }
    if (!outcome.success || outcome.result == null) {
      _showMessage(outcome.message);
      return;
    }

    await _recordPledge(outcome.result!);
  }

  Future<void> _recordPledge(EsewaResult paid) async {
    setState(() => _loading = true);
    final error = await _projectService.recordPledge(
      projectId: widget.projectId,
      amount: paid.amount,
      transactionUuid: paid.transactionUuid,
      transactionCode: paid.transactionCode,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error == null) {
      amountController.clear();
      _showMessage('Payment received. Thank you for backing this project!');
      return;
    }

    // The money was paid but saving failed. Trying again is safe, because the
    // same payment can never be counted twice.
    final retry = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Payment received'),
        content: Text(
          'Your eSewa payment went through, but it could not be saved yet.\n\n'
          'eSewa reference: ${paid.transactionCode}\n$error',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
    if (retry == true && mounted) await _recordPledge(paid);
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
          final isOwner =
              data['ownerId'] == AuthService().currentUser?.uid;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProjectImage(url: data['imageUrl'], height: 210, radius: 24),
                const SizedBox(height: 16),

                Text(
                  data['title'] ?? '',
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    label: Text(data['category'] ?? '',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                    backgroundColor: AppTheme.card,
                  ),
                ),
                const SizedBox(height: 8),

                // who is behind this campaign (with the verified tick)
                CreatorTile(uid: data['ownerId'], fallbackName: owner),
                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                            value: progress, minHeight: 10),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _stat('Rs ${raised.toStringAsFixed(0)}', 'raised'),
                          _stat('Rs ${goal.toStringAsFixed(0)}', 'goal'),
                          _stat('$percent%', 'funded'),
                          _stat(_daysLeft(data), 'remaining'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'About this project',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(data['description'] ?? '',
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 24),

                PublicMilestones(projectId: widget.projectId),
                const SizedBox(height: 24),

                PublicUpdates(projectId: widget.projectId),
                const SizedBox(height: 30),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.slatePanel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Back this project',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white),
                      ),
                      const SizedBox(height: 12),

                      if (isOwner)
                        const Text(
                          'This is your campaign, so you cannot back it. '
                          'Manage it from the Campaigns tab.',
                          style: TextStyle(color: Colors.white),
                        )
                      else if (ended)
                        const Text('This campaign has ended.',
                            style: TextStyle(color: Colors.white))
                      else if (paused)
                        const Text(
                          'Funding is paused for this campaign until its next '
                          'milestone is approved.',
                          style: TextStyle(color: Colors.white),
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
                        const SizedBox(height: 14),
                        TextField(
                          controller: amountController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: const InputDecoration(
                            hintText: 'Pledge amount (Rs)',
                            prefixIcon: Icon(Icons.payments_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loading
                              ? null
                              : () => _payWithEsewa(
                                  (data['title'] ?? '').toString()),
                          child: _loading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Pay with eSewa',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900)),
                        ),
                      ],
                    ],
                  ),
                ),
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
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.hint)),
      ],
    );
  }
}