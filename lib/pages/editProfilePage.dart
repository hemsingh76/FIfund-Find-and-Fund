import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../custom_widgets/creator_widgets.dart';
import '../services/auth_service.dart';
import '../services/project_service.dart';
import '../services/user_service.dart';

/// Full profile editor: photo, name, bio, contact details, and what backers see.
class editProfilePage extends StatefulWidget {
  const editProfilePage({super.key});

  @override
  State<editProfilePage> createState() => _editProfilePageState();
}

class _editProfilePageState extends State<editProfilePage> {
  final nameController = TextEditingController();
  final bioController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final locationController = TextEditingController();
  final websiteController = TextEditingController();

  final UserService _userService = UserService();

  bool showEmail = false;
  bool showPhone = false;

  bool _loadingData = true;
  bool _saving = false;
  String? _error;

  String? existingPhotoUrl;
  Uint8List? pickedBytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    phoneController.dispose();
    emailController.dispose();
    locationController.dispose();
    websiteController.dispose();
    super.dispose();
  }

  // Fill the form with the saved values.
  Future<void> _load() async {
    final user = AuthService().currentUser;
    if (user == null) return;

    final profile = (await _userService.getProfile(user.uid)).data() ?? {};
    final contact = await _userService.getPrivateContact(user.uid);
    if (!mounted) return;

    nameController.text = (profile['displayName'] ?? user.displayName ?? '').toString();
    bioController.text = (profile['bio'] ?? '').toString();
    locationController.text = (profile['location'] ?? '').toString();
    websiteController.text = (profile['website'] ?? '').toString();
    phoneController.text = (contact['phone'] ?? '').toString();
    emailController.text =
        (contact['email'] ?? user.email ?? '').toString(); // default: login email
    showEmail = profile['showEmail'] == true;
    showPhone = profile['showPhone'] == true;
    existingPhotoUrl = profile['photoUrl'];

    setState(() => _loadingData = false);
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() => pickedBytes = bytes);
  }

  String? _validate() {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final website = websiteController.text.trim();

    if (name.isEmpty) return 'Please enter your name.';
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'That email address looks invalid.';
    }
    if (phone.isNotEmpty && !RegExp(r'^[0-9+\-\s()]{6,20}$').hasMatch(phone)) {
      return 'Phone can only contain digits, +, - and spaces.';
    }
    if (website.isNotEmpty &&
        !RegExp(r'^(https?://)?[^\s/]+\.[^\s]+$').hasMatch(website)) {
      return 'That website address looks invalid.';
    }
    if (showEmail && email.isEmpty) {
      return 'Add an email address, or turn off "Show email to backers".';
    }
    if (showPhone && phone.isEmpty) {
      return 'Add a phone number, or turn off "Show phone to backers".';
    }
    return null;
  }

  Future<void> _save() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    // upload a new photo only if one was picked
    String? photoUrl;
    if (pickedBytes != null) {
      photoUrl = await ProjectService().uploadImage(pickedBytes!);
      if (photoUrl == null) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _error = 'Photo upload failed. Please try again.';
        });
        return;
      }
    }

    final error = await _userService.saveProfile(
      name: nameController.text.trim(),
      bio: bioController.text.trim(),
      phone: phoneController.text.trim(),
      contactEmail: emailController.text.trim(),
      location: locationController.text.trim(),
      website: websiteController.text.trim(),
      showEmail: showEmail,
      showPhone: showPhone,
      photoUrl: photoUrl,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile saved.')));
    context.pop();
  }

  InputDecoration _decoration(String label, {String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: _loadingData
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // ----- photo -----
                  GestureDetector(
                    onTap: _saving ? null : _pickPhoto,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        pickedBytes != null
                            ? CircleAvatar(
                                radius: 50,
                                backgroundImage: MemoryImage(pickedBytes!),
                              )
                            : UserAvatar(
                                url: existingPhotoUrl,
                                name: nameController.text,
                                radius: 50,
                              ),
                        const CircleAvatar(
                          radius: 16,
                          child: Icon(Icons.camera_alt, size: 16),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('Tap the photo to change it',
                      style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 20),

                  // ----- about you -----
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _decoration('Full name', icon: Icons.person),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: bioController,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 300,
                    decoration: _decoration(
                      'About you',
                      hint: 'Tell backers who you are and what you create',
                    ).copyWith(alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 8),

                  TextField(
                    controller: locationController,
                    decoration:
                        _decoration('Location', icon: Icons.location_on_outlined),
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: websiteController,
                    keyboardType: TextInputType.url,
                    decoration: _decoration('Website or social link',
                        icon: Icons.link),
                  ),
                  const SizedBox(height: 24),

                  // ----- contact -----
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Contact details',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Only details you switch on are shown on your public '
                      'profile. The rest stay private.',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _decoration('Contact email', icon: Icons.email),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show email to backers'),
                    value: showEmail,
                    onChanged: (v) => setState(() => showEmail = v),
                  ),

                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: _decoration('Phone number', icon: Icons.phone),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show phone to backers'),
                    value: showPhone,
                    onChanged: (v) => setState(() => showPhone = v),
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 20),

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
                          : const Text('Save profile',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
