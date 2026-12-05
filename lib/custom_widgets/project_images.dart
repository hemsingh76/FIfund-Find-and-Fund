import 'package:flutter/material.dart';

class ProjectImage extends StatelessWidget {
  final String? url;
  final double height;
  final double radius;
  const ProjectImage({
    super.key,
    required this.url,
    required this.height,
    this.radius = 16,
  });

  Widget _placeholder() => Container(
    height: height,
    width: double.infinity,
    decoration: BoxDecoration(
      color: const Color(0xFFCFD0F5),
      borderRadius: BorderRadius.circular(radius),
    ),
    child: const Icon(Icons.image_outlined, size: 40, color: Color(0xFF8A8CB5)),
  );

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _placeholder();

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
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