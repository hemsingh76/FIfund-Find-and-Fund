import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../services/project_service.dart';

class createPage extends StatefulWidget {
  const createPage({super.key});

  @override
  State<createPage> createState() => _createPageState();
}

class _createPageState extends State<createPage> {
  final List<String> categories = ['Games', 'Comics', 'Animation'];
  String selectedCategory = 'Games';

  final titleController = TextEditingController();
  final goalController = TextEditingController();
  final durationController = TextEditingController();
  final descriptionController = TextEditingController();

  final ProjectService _projectService = ProjectService();
  bool _loading = false;
  Uint8List? pickedBytes;

  @override
  void dispose() {
    titleController.dispose();
    goalController.dispose();
    durationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280, // shrink big photos before upload
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() => pickedBytes = bytes);
  }

  Future<void> _publishProject() async {
    final title = titleController.text.trim();
    final goal = double.tryParse(goalController.text.trim());
    final days = int.tryParse(durationController.text.trim());
    final description = descriptionController.text.trim();

    if (title.isEmpty ||
        goal == null ||
        goal <= 0 ||
        days == null ||
        days <= 0 ||
        description.isEmpty) {
      _showMessage('Please fill in every field correctly.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    // 1) upload the image first (optional)
    String? imageUrl;
    if (pickedBytes != null) {
      imageUrl = await _projectService.uploadImage(pickedBytes!);
      if (imageUrl == null) {
        if (!mounted) return;
        setState(() => _loading = false);
        _showMessage('Image upload failed. Please try again.');
        return;
      }
    }

    // 2) save the project
    final error = await _projectService.createProject(
      title: title,
      category: selectedCategory,
      goal: goal,
      durationDays: days,
      description: description,
      imageUrl: imageUrl,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      _showMessage(error);
      return;
    }

    _showMessage('Project published!');
    titleController.clear();
    goalController.clear();
    durationController.clear();
    descriptionController.clear();
    setState(() {
      selectedCategory = categories.first;
      pickedBytes = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Project')),
      body: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.all(10),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text(
                        "START A CAMPAIGN",
                        style: TextStyle(
                            fontSize: 25,
                            color: Colors.black,
                            fontWeight: FontWeight.bold),
                      ),
                      Icon(Icons.rocket_launch, size: 40, color: Colors.black),
                    ],
                  ),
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
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) {
                      setState(() => selectedCategory = value!);
                    },
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: goalController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                          ],
                          decoration: InputDecoration(
                            labelText: '(Rs) Funding Goal',
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: TextField(
                          controller: durationController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: 'Duration (Days)',
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: descriptionController,
                    minLines: 5,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      hintText: 'Provide project description..',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // image picker box
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _loading ? null : _pickImage,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey, width: 1.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: pickedBytes == null
                          ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cloud_upload, size: 40),
                            SizedBox(height: 8),
                            Text('[+Upload Image]'),
                          ],
                        ),
                      )
                          : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          pickedBytes!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  ElevatedButton(
                    onPressed: _loading ? null : _publishProject,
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
                        : const Text(
                      'Publish Project',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}