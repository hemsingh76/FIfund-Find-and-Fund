import 'dart:async';

import 'package:fifund/pages/bottomShell.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../pages/dashboard.dart';
import '../pages/loginPage.dart';
import '../pages/registerPage.dart';
import '../pages/projectDetailPage.dart';
import '../pages/manageCampaignPage.dart';
import '../pages/editCampaignPage.dart';
import '../pages/updateLogPage.dart';
import '../pages/milestonesPage.dart';
import '../pages/adminPage.dart';
import '../pages/editProfilePage.dart';
import '../pages/creatorProfilePage.dart';
import '../pages/verificationPage.dart';

/// Makes GoRouter re-run `redirect` whenever the auth state changes.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<User?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<User?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

//routes for the app
final GoRouter router = GoRouter(
  initialLocation: '/loginPage',
  refreshListenable: _AuthRefresh(FirebaseAuth.instance.authStateChanges()),
  redirect: (context, state) {
    final loggedIn = FirebaseAuth.instance.currentUser != null;
    final loc = state.matchedLocation;
    final onAuthPage = loc == '/loginPage' || loc == '/registerPage';

    if (!loggedIn && !onAuthPage) return '/loginPage'; // must log in first
    if (loggedIn && onAuthPage) return '/dashboard'; // already logged in
    return null;
  },
  routes: [
    GoRoute(
      path: '/loginPage',
      builder: (context, state) => const loginPage(),
    ),
    GoRoute(
      path: '/registerPage',
      builder: (context, state) => const registerPage(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const bottomShell(),
    ),
    GoRoute(
      path: '/project/:id',
      builder: (context, state) =>
          projectDetailPage(projectId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/manage/:id',
      builder: (context, state) =>
          manageCampaignPage(projectId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/edit/:id',
      builder: (context, state) =>
          editCampaignPage(projectId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/updates/:id',
      builder: (context, state) =>
          updateLogPage(projectId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/milestones/:id',
      builder: (context, state) =>
          milestonesPage(projectId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const adminPage(),
    ),
    GoRoute(
      path: '/edit-profile',
      builder: (context, state) => const editProfilePage(),
    ),
    GoRoute(
      path: '/verification',
      builder: (context, state) => const verificationPage(),
    ),
    GoRoute(
      path: '/creator/:uid',
      builder: (context, state) =>
          creatorProfilePage(uid: state.pathParameters['uid']!),
    ),
  ],
);
