import 'package:flutter/material.dart';

class ProjectImage extends StatelessWidget {
  final String? url;
  final double height;
  const ProjectImage({super.key, required this.url, required this.height});

  Widget _placeholder() => Container(
    height: height,
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.grey.shade300,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Icon(Icons.image_outlined, size: 40),
  );

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _placeholder();

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url!,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : SizedBox(
          height: height,
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorBuilder: (_, __, ___) => _placeholder(),
      ),
    );
  }
}