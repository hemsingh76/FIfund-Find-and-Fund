import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../custom_widgets/project_images.dart';
import '../services/auth_service.dart';
import '../services/project_service.dart';

class editCampaignPage extends StatefulWidget {
  final String projectId;
  const editCampaignPage({super.key, required this.projectId});

  @override
  State<editCampaignPage> createState() => _editCampaignPageState();
}

class _editCampaignPageState extends State<editCampaignPage> {
  final List<String> categories = ['Games', 'Comics', 'Animation'];
  String selectedCategory = 'Games';

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  final ProjectService _projectService = ProjectService();

  bool _loadingData = true;   // loading the existing project
  bool _saving = false;       // saving the changes
  String? _blockMessage;      // shown instead of the form if editing isn't allowed
  String? existingImageUrl;
  Uint8List? pickedBytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // Fill the form with the project's current values.
  Future<void> _load() async {
    final snap = await _projectService.getProject(widget.projectId);
    if (!mounted) return;

    if (!snap.exists) {
      setState(() {
        _blockMessage = 'This campaign no longer exists.';
        _loadingData = false;
      });
      return;
    }

    final data = snap.data()!;
    if (data['ownerId'] != AuthService().currentUser?.uid) {
      setState(() {
        _blockMessage = 'You can only edit your own campaigns.';
        _loadingData = false;
      });
      return;
    }

    titleController.text = data['title'] ?? '';
    descriptionController.text = data['description'] ?? '';
    final cat = data['category'];
    if (categories.contains(cat)) selectedCategory = cat;
    existingImageUrl = data['imageUrl'];

    setState(() => _loadingData = false);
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

  Future<void> _save() async {
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    if (title.isEmpty || description.isEmpty) {
      _showMessage('Title and description cannot be empty.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    // upload a new image only if the user picked one
    String? newImageUrl;
    if (pickedBytes != null) {
      newImageUrl = await _projectService.uploadImage(pickedBytes!);
      if (newImageUrl == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        _showMessage('Image upload failed. Please try again.');
        return;
      }
    }

    final error = await _projectService.updateProject(
      id: widget.projectId,
      title: title,
      category: selectedCategory,
      description: description,
      imageUrl: newImageUrl, // null = keep the old image
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _showMessage(error);
      return;
    }

    _showMessage('Campaign updated.');
    context.pop(); // back to the manage page
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Campaign')),
      body: _loadingData
          ? const Center(child: CircularProgressIndicator())
          : _blockMessage != null
          ? Center(child: Text(_blockMessage!))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // image: tap to change
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _saving ? null : _pickImage,
              child: pickedBytes != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  pickedBytes!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
                  : ProjectImage(url: existingImageUrl, height: 180),
            ),
            const SizedBox(height: 6),
            const Text('Tap the image to change it',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),

            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: 'Project Title',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: categories
                  .map((c) =>
                  DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => selectedCategory = v!),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: descriptionController,
              minLines: 5,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: 'Description',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _saving
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : const Text('Save changes',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}