import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../custom_widgets/project_extras.dart';
import '../custom_widgets/project_images.dart';
import '../services/project_service.dart';

class milestonesPage extends StatelessWidget {
  final String projectId;
  const milestonesPage({super.key, required this.projectId});

  void _openAdd(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddMilestoneSheet(projectId: projectId),
    );
  }

  void _openProof(BuildContext context, String milestoneId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SubmitProofSheet(
        projectId: projectId,
        milestoneId: milestoneId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Milestones')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAdd(context),
        icon: const Icon(Icons.add),
        label: const Text('Add milestone'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ProjectService().milestonesStream(projectId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No milestones yet. Add milestones to show backers how the '
                  'money will be used. Funding continues as each one is approved.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final total = docs.fold<double>(
            0,
            (s, d) => s + (d.data()['amount'] ?? 0).toDouble(),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Text('Allocated so far: Rs ${total.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ...docs.map((d) {
                final m = d.data();
                final status = (m['status'] ?? 'pending').toString();
                final amount = (m['amount'] ?? 0).toDouble();
                final canSubmit = status == 'pending' || status == 'rejected';

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                m['title'] ?? '',
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.bold),
                              ),
                            ),
                            statusChip(status),
                          ],
                        ),
                        Text(
                          'Rs ${amount.toStringAsFixed(0)} • due ${formatDate(m['dueDate'])}',
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 6),
                        Text(m['description'] ?? ''),

                        if (status == 'rejected' &&
                            (m['adminNote'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('Admin note: ${m['adminNote']}',
                              style: const TextStyle(color: Colors.red)),
                        ],

                        if (status == 'submitted') ...[
                          const SizedBox(height: 8),
                          const Text('Proof sent. Waiting for admin review.',
                              style: TextStyle(color: Colors.orange)),
                        ],

                        if ((m['proofImageUrl'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ProjectImage(url: m['proofImageUrl'], height: 130),
                        ],

                        if (canSubmit) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => _openProof(context, d.id),
                            icon: const Icon(Icons.upload_file),
                            label: Text(status == 'rejected'
                                ? 'Resubmit proof'
                                : 'Submit proof of completion'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

// ---------------- add milestone sheet ----------------

class _AddMilestoneSheet extends StatefulWidget {
  final String projectId;
  const _AddMilestoneSheet({required this.projectId});

  @override
  State<_AddMilestoneSheet> createState() => _AddMilestoneSheetState();
}

class _AddMilestoneSheetState extends State<_AddMilestoneSheet> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final amountController = TextEditingController();
  final ProjectService _service = ProjectService();
  DateTime? dueDate;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => dueDate = picked);
  }

  Future<void> _save() async {
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final amount = double.tryParse(amountController.text.trim());

    if (title.isEmpty || description.isEmpty) {
      setState(() => _error = 'Add a title and a description.');
      return;
    }
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter a valid amount.');
      return;
    }
    if (dueDate == null) {
      setState(() => _error = 'Pick a due date.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final error = await _service.addMilestone(
      projectId: widget.projectId,
      title: title,
      description: description,
      amount: amount,
      dueDate: dueDate!,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _loading = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('New milestone',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: 'Title',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'What will be completed?',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: 'Amount unlocked (Rs)',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(dueDate == null
                  ? 'Pick due date'
                  : 'Due: ${dueDate!.day}/${dueDate!.month}/${dueDate!.year}'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Add milestone',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- submit proof sheet ----------------

class _SubmitProofSheet extends StatefulWidget {
  final String projectId;
  final String milestoneId;
  const _SubmitProofSheet({required this.projectId, required this.milestoneId});

  @override
  State<_SubmitProofSheet> createState() => _SubmitProofSheetState();
}

class _SubmitProofSheetState extends State<_SubmitProofSheet> {
  final proofController = TextEditingController();
  final ProjectService _service = ProjectService();
  Uint8List? pickedBytes;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    proofController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() => pickedBytes = bytes);
  }

  Future<void> _submit() async {
    final text = proofController.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Describe what was completed.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    String? imageUrl;
    if (pickedBytes != null) {
      imageUrl = await _service.uploadImage(pickedBytes!);
      if (imageUrl == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Image upload failed. Please try again.';
        });
        return;
      }
    }

    final error = await _service.submitMilestoneProof(
      projectId: widget.projectId,
      milestoneId: widget.milestoneId,
      proofText: text,
      proofImageUrl: imageUrl,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _loading = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Proof of completion',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: proofController,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: 'Explain what you completed...',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            if (pickedBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  pickedBytes!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            TextButton.icon(
              onPressed: _loading ? null : _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(
                  pickedBytes == null ? 'Add photo proof' : 'Change photo'),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Submit for review',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
