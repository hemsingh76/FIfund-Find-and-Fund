import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../services/project_service.dart';
import '../theme/app_theme.dart';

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

    FocusScope.of(context).unfocus(); // removes on screen keyboard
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

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(left: 6, bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Project')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: AppTheme.slatePanel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Flexible(
                    child: Text(
                      'START A CAMPAIGN',
                      style: TextStyle(
                          fontSize: 24,
                          color: Colors.white,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                  SizedBox(width: 10),
                  Icon(Icons.rocket_launch, size: 36, color: Colors.white),
                ],
              ),
              const SizedBox(height: 22),

              _label('Project title'),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(hintText: 'Name your project'),
              ),
              const SizedBox(height: 18),

              _label('Category'),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                dropdownColor: AppTheme.appBar,
                borderRadius: BorderRadius.circular(20),
                icon: const Icon(Icons.keyboard_arrow_down,
                    color: AppTheme.navy),
                items: categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (value) {
                  setState(() => selectedCategory = value!);
                },
              ),
              const SizedBox(height: 18),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('(Rs) Funding goal'),
                        TextField(
                          controller: goalController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                          ],
                          decoration: const InputDecoration(hintText: '50000'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Duration (days)'),
                        TextField(
                          controller: durationController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(hintText: '30'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              _label('Description'),
              TextField(
                controller: descriptionController,
                minLines: 5,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: 'Provide project description..',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide:
                        const BorderSide(color: AppTheme.green, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              _label('Cover image'),
              InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: _loading ? null : _pickImage,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.field.withValues(alpha: 0.18),
                    border: Border.all(color: Colors.white54, width: 1.5),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: pickedBytes == null
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 26),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.cloud_upload_outlined,
                                  size: 40, color: Colors.white),
                              SizedBox(height: 8),
                              Text('[+ Upload image]',
                                  style: TextStyle(color: Colors.white)),
                            ],
                          ),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.memory(
                            pickedBytes!,
                            height: 190,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _loading ? null : _publishProject,
                child: _loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Publish Project',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
