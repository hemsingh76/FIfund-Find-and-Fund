import 'package:fifund/pages/dashboard.dart';
import 'package:fifund/pages/profilePage.dart';
import 'package:flutter/material.dart';

import 'createPage.dart';
import 'myCampaignsPage.dart';

class bottomShell extends StatefulWidget {
  const bottomShell({super.key});

  @override
  State<bottomShell> createState() => _bottomShellState();
}

class _bottomShellState extends State<bottomShell> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    dashboard(),        // Explore
    myCampaignsPage(),  // Campaigns (new)
    createPage(),       // Create
    profilePage(),      // Profile
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'Campaigns',
            ),
            NavigationDestination(
              icon: Icon(Icons.create_outlined),
              selectedIcon: Icon(Icons.create),
              label: 'Create',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_circle_outlined),
              selectedIcon: Icon(Icons.account_circle),
              label: 'Profile',
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}
