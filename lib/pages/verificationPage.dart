import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../custom_widgets/creator_widgets.dart';
import '../services/auth_service.dart';
import '../services/project_service.dart';
import '../services/user_service.dart';

/// Where a creator asks to be verified and sees the result.
class verificationPage extends StatefulWidget {
  const verificationPage({super.key});

  @override
  State<verificationPage> createState() => _verificationPageState();
}

class _verificationPageState extends State<verificationPage> {
  final messageController = TextEditingController();
  final UserService _userService = UserService();
  Uint8List? pickedBytes;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    messageController.dispose();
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

  Future<void> _send() async {
    final message = messageController.text.trim();
    if (message.length < 20) {
      setState(() => _error =
          'Please write a little more (at least 20 characters) so the admin can check who you are.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });

    String? imageUrl;
    if (pickedBytes != null) {
      imageUrl = await ProjectService().uploadImage(pickedBytes!);
      if (imageUrl == null) {
        if (!mounted) return;
        setState(() {
          _sending = false;
          _error = 'Image upload failed. Please try again.';
        });
        return;
      }
    }

    final error = await _userService.requestVerification(
      message: message,
      imageUrl: imageUrl,
    );
    if (!mounted) return;

    setState(() {
      _sending = false;
      _error = error;
      if (error == null) {
        messageController.clear();
        pickedBytes = null;
      }
    });
  }

  Widget _statusCard({
    required IconData icon,
    required Color color,
    required String title,
    required String text,
  }) {
    return Card(
      color: color.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(text),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Request verification',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text(
          'Verified creators get a blue tick on their campaigns and profile. '
          'Tell the admin who you are and how they can check it, for example '
          'a link to your studio, portfolio or social page.',
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber, color: Colors.orange),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Do not upload ID cards, passports or ID numbers. Images '
                  'uploaded here can be opened by anyone with the link.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: messageController,
          minLines: 4,
          maxLines: 8,
          decoration: InputDecoration(
            labelText: 'About you and how to verify you',
            alignLabelWithHint: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 12),
        if (pickedBytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              pickedBytes!,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        TextButton.icon(
          onPressed: _sending ? null : _pickImage,
          icon: const Icon(Icons.image_outlined),
          label: Text(pickedBytes == null
              ? 'Add a supporting picture (optional)'
              : 'Change picture'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _sending ? null : _send,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: _sending
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Send request',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Get Verified')),
      body: user == null
          ? const Center(child: Text('Not logged in.'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _userService.profileStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final data = snapshot.data?.data() ?? {};
                final status = (data['verificationStatus'] ?? 'none').toString();
                final note = (data['verificationNote'] ?? '').toString();

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (status == 'verified')
                      _statusCard(
                        icon: Icons.verified,
                        color: Colors.blue,
                        title: 'You are verified',
                        text: 'A blue tick now shows next to your name on your '
                            'campaigns and profile.',
                      ),
                    if (status == 'pending')
                      _statusCard(
                        icon: Icons.hourglass_top,
                        color: Colors.orange,
                        title: 'Request under review',
                        text: 'An admin will look at your request. You will see '
                            'the result here.',
                      ),
                    if (status == 'rejected') ...[
                      _statusCard(
                        icon: Icons.cancel,
                        color: Colors.red,
                        title: 'Request not approved',
                        text: note.isEmpty
                            ? 'You can send a new request with more details.'
                            : 'Admin note: $note',
                      ),
                      const SizedBox(height: 16),
                      _form(),
                    ],
                    if (status == 'none') _form(),
                    if (status == 'verified' || status == 'pending') ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Text('Your public name: '),
                          Flexible(
                            child: CreatorName(
                              uid: user.uid,
                              fallbackName: user.displayName ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
    );
  }
}
