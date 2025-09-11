import 'package:email_scheduler_flutter/screens/user_list.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/material.dart';
import '../providers/auth_provider.dart';
import 'jobs_list.dart';
import 'login_screen.dart';
import 'smtp_list.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    // Debug: print auth state
    print(
        'Auth State - isAuthed: ${authState.isAuthed}, isAdmin: ${authState.isAdmin}, roles: ${authState.roles}');

    final List<({IconData icon, String label, Widget child})> tabs = [
      (icon: Icons.work_outline, label: 'Jobs', child: const JobsListScreen()),
      (
        icon: Icons.mark_email_unread_outlined,
        label: 'SMTP Accounts',
        child: const SmtpListScreen()
      ),
    ];

    // Only add Users tab for admin users
    if (authState.isAdmin) {
      print('Adding Users tab - user is admin');
      tabs.add((
        icon: Icons.supervised_user_circle_outlined,
        label: 'Users',
        child: const UserListScreen()
      ));
    } else {
      print('Not adding Users tab - user is not admin');
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Email Scheduler Admin'), actions: [
        Builder(builder: (context) {
          return IconButton(
            tooltip: 'Logout',
            onPressed: () {
              // use context.read is not available; we navigate via a Consumer in body
              Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const _LogoutProxy()));
            },
            icon: const Icon(Icons.logout),
          );
        }),
      ]),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _idx,
            onDestinationSelected: (i) => setState(() => _idx = i),
            labelType: NavigationRailLabelType.all,
            destinations: tabs
                .map((t) => NavigationRailDestination(
                    icon: Icon(t.icon), label: Text(t.label)))
                .toList(),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: tabs[_idx].child),
        ],
      ),
    );
  }
}

class _LogoutProxy extends ConsumerWidget {
  const _LogoutProxy();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.read(authProvider.notifier).logout();
    return const LoginScreen();
  }
}
