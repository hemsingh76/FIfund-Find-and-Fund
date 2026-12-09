import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../custom_widgets/creator_widgets.dart';
import '../custom_widgets/empty_state.dart';
import '../custom_widgets/project_images.dart';
import '../services/project_service.dart';
import '../theme/app_theme.dart';

class dashboard extends StatefulWidget {
  const dashboard({super.key});

  @override
  State<dashboard> createState() => _dashboardState();
}

class _dashboardState extends State<dashboard> {
  final List<String> categories = ['All', 'Games', 'Comics', 'Animation'];
  String selectedOption = "All";
  String searchQuery = "";
  final ProjectService _projectService = ProjectService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.rocket_launch, size: 22),
            SizedBox(width: 8),
            Text('FiFund'),
          ],
        ),
      ),
      body: Column(
        children: [
          // header: continues the app bar colour, holds the search box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            decoration: const BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Find a project to back',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Fund ideas, one milestone at a time',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (v) =>
                      setState(() => searchQuery = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Search projects',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ],
            ),
          ),

          // category filter
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: categories
                    .map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: selectedOption == c,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selectedOption == c
                                ? Colors.white
                                : AppTheme.navy,
                          ),
                          onSelected: (_) =>
                              setState(() => selectedOption = c),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _projectService.projectsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.where((d) {
                  final data = d.data();
                  final matchesCategory = selectedOption == "All" ||
                      data['category'] == selectedOption;
                  final matchesSearch = searchQuery.isEmpty ||
                      (data['title'] ?? '')
                          .toString()
                          .toLowerCase()
                          .contains(searchQuery);
                  return matchesCategory && matchesSearch;
                }).toList();

                if (docs.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'No projects found.\nTry another search or category.',
                  );
                }

                return ListView.separated(
                  itemCount: docs.length,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, i) => ProjectCard(
                    id: docs[i].id,
                    data: docs[i].data(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ProjectCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;
  const ProjectCard({super.key, required this.id, required this.data});

  String _daysLeft() {
    final ends = data['endsAt'];
    if (ends is! Timestamp) return '${data['durationDays'] ?? '-'} days';
    final left = ends.toDate().difference(DateTime.now()).inDays;
    return left < 0 ? 'Ended' : '$left days left';
  }

  @override
  Widget build(BuildContext context) {
    final goal = (data['goal'] ?? 0).toDouble();
    final raised = (data['raised'] ?? 0).toDouble();
    final progress = goal > 0 ? (raised / goal).clamp(0.0, 1.0) : 0.0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/project/$id'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ProjectImage(url: data['imageUrl'], height: 170, radius: 0),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      (data['category'] ?? '').toString(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['title'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  CreatorName(
                    uid: data['ownerId'],
                    fallbackName: (data['ownerName'] ?? '').toString(),
                    prefix: 'by ',
                    style: const TextStyle(color: AppTheme.hint, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data['description'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppTheme.navy.withValues(alpha: 0.75)),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: progress, minHeight: 8),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Rs ${raised.toStringAsFixed(0)} of Rs ${goal.toStringAsFixed(0)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(_daysLeft(),
                          style: const TextStyle(
                              color: AppTheme.greenDark,
                              fontWeight: FontWeight.w700)),
                    ],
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
