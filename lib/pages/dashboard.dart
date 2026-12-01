import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../custom_widgets/creator_widgets.dart';
import '../custom_widgets/project_images.dart';
import '../services/project_service.dart';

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
      appBar: AppBar(title: const Text('Explore')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    onChanged: (v) =>
                        setState(() => searchQuery = v.trim().toLowerCase()),
                    decoration: const InputDecoration(
                      labelText: 'Search',
                      hintText: 'Search',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    "Explore Projects",
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories
                          .map(
                            (c) => Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ChoiceChip(
                            label: Text(c),
                            selected: selectedOption == c,
                            onSelected: (_) =>
                                setState(() => selectedOption = c),
                            selectedColor: Colors.green,
                          ),
                        ),
                      )
                          .toList(),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _projectService.projectsStream(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(child: Text('Error: ${snapshot.error}'));
                        }
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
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
                          return const Center(child: Text('No projects found.'));
                        }

                        return ListView.separated(
                          itemCount: docs.length,
                          separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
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
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProjectImage(url: data['imageUrl'], height: 140),
              const SizedBox(height: 10),
              Text(
                data['title'] ?? '',
                style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                data['category'] ?? '',
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 2),
              CreatorName(
                uid: data['ownerId'],
                fallbackName: (data['ownerName'] ?? '').toString(),
                prefix: 'by ',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Text(
                data['description'] ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: progress, minHeight: 8),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Rs ${raised.toStringAsFixed(0)} raised of Rs ${goal.toStringAsFixed(0)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(_daysLeft()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}