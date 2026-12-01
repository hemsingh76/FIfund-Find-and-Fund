import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/user_service.dart';

/// The blue tick shown next to verified creators.
class VerifiedBadge extends StatelessWidget {
  final double size;
  const VerifiedBadge({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Verified creator',
      child: Icon(Icons.verified, color: Colors.blue, size: size),
    );
  }
}

/// Round profile picture, or the first letter of the name when there is none.
class UserAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double radius;
  const UserAvatar({
    super.key,
    required this.url,
    required this.name,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final hasUrl = url != null && url!.isNotEmpty;
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey.shade300,
      backgroundImage: hasUrl ? NetworkImage(url!) : null,
      onBackgroundImageError: hasUrl ? (_, __) {} : null,
      child: hasUrl
          ? null
          : Text(letter,
              style: TextStyle(
                  fontSize: radius * 0.9,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54)),
    );
  }
}

/// A creator's name with the verified tick when they are verified.
/// Reads the live profile, so a renamed or newly verified creator is
/// up to date everywhere. Until it loads, fallbackName is shown.
class CreatorName extends StatelessWidget {
  final String? uid;
  final String fallbackName;
  final String prefix;
  final TextStyle? style;
  final bool tappable;

  const CreatorName({
    super.key,
    required this.uid,
    required this.fallbackName,
    this.prefix = '',
    this.style,
    this.tappable = false,
  });

  @override
  Widget build(BuildContext context) {
    if (uid == null || uid!.isEmpty) {
      return Text('$prefix$fallbackName', style: style);
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().profileStream(uid!),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final liveName = (data?['displayName'] ?? '').toString();
        final name = liveName.isNotEmpty ? liveName : fallbackName;
        final verified = data?['verificationStatus'] == 'verified';

        final row = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '$prefix$name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            if (verified) ...[
              const SizedBox(width: 4),
              const VerifiedBadge(size: 16),
            ],
          ],
        );

        if (!tappable) return row;
        return InkWell(
          onTap: () => context.push('/creator/$uid'),
          child: row,
        );
      },
    );
  }
}

/// A row for the project page: picture, name + tick, "View creator profile".
class CreatorTile extends StatelessWidget {
  final String? uid;
  final String fallbackName;
  const CreatorTile({super.key, required this.uid, required this.fallbackName});

  @override
  Widget build(BuildContext context) {
    if (uid == null || uid!.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().profileStream(uid!),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final liveName = (data?['displayName'] ?? '').toString();
        final name = liveName.isNotEmpty ? liveName : fallbackName;
        final verified = data?['verificationStatus'] == 'verified';

        return Card(
          child: ListTile(
            leading: UserAvatar(url: data?['photoUrl'], name: name),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    name.isEmpty ? 'Creator' : name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (verified) ...[
                  const SizedBox(width: 6),
                  const VerifiedBadge(),
                ],
              ],
            ),
            subtitle: const Text('View creator profile'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/creator/$uid'),
          ),
        );
      },
    );
  }
}
