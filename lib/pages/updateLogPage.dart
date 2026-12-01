import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../custom_widgets/project_extras.dart';
import '../services/project_service.dart';

class updateLogPage extends StatelessWidget {
  final String projectId;
  const updateLogPage({super.key, required this.projectId});

  void _openSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // lets the sheet rise above the keyboard
      builder: (_) => _PostUpdateSheet(projectId: projectId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Update Log')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Post update'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ProjectService().updatesStream(projectId),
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
                child: Text('No updates yet. Post the first one!'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: docs.length,
            itemBuilder: (context, i) => UpdateCard(data: docs[i].data()),
          );
        },
      ),
    );
  }
}

class _PostUpdateSheet extends StatefulWidget {
  final String projectId;
  const _PostUpdateSheet({required this.projectId});

  @override
  State<_PostUpdateSheet> createState() => _PostUpdateSheetState();
}

class _PostUpdateSheetState extends State<_PostUpdateSheet> {
  final textController = TextEditingController();
  final ProjectService _service = ProjectService();
  Uint8List? pickedBytes;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    textController.dispose();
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

  Future<void> _post() async {
    final text = textController.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Write something for the update.');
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

    final error = await _service.postUpdate(
      projectId: widget.projectId,
      text: text,
      imageUrl: imageUrl,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _loading = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context); // close the sheet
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
            const Text('New update',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: 'What is new with your campaign?',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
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
              label:
                  Text(pickedBytes == null ? 'Add picture' : 'Change picture'),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _loading ? null : _post,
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
                    : const Text('Post update',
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
