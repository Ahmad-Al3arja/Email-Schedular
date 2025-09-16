import 'dart:async';
import 'package:data_table_2/data_table_2.dart';
import 'package:email_scheduler_flutter/models/user.dart';
import 'package:email_scheduler_flutter/providers/users_provider.dart';
import 'package:email_scheduler_flutter/screens/user_form.dart';
import 'package:email_scheduler_flutter/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class UserListScreen extends ConsumerStatefulWidget {
  const UserListScreen({super.key});

  @override
  ConsumerState<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends ConsumerState<UserListScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(userSearchQueryProvider.notifier).state = value.trim();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(usersProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('User Management',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const UserFormScreen(),
                  ),
                ),
                icon: const Icon(Icons.person_add),
                label: const Text('Add User'),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 320,
                child: TextField(
                  controller: _controller,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: 'Search users by email or username',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    suffixIcon: (_controller.text.isEmpty)
                        ? null
                        : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        _onChanged('');
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (rows) => UserTable(rows: rows),
            ),
          ),
        ],
      ),
    );
  }
}

class UserTable extends ConsumerWidget {
  final List<User> rows;
  const UserTable({super.key, required this.rows});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: DataTable2(
        columnSpacing: 12,
        horizontalMargin: 12,
        headingTextStyle: const TextStyle(fontWeight: FontWeight.bold),
        columns: const [
          DataColumn2(label: Text('User'), size: ColumnSize.M),
          DataColumn2(label: Text('Email'), size: ColumnSize.L),
          DataColumn2(label: Text('Roles'), size: ColumnSize.S),
          DataColumn2(label: Text('Status'), size: ColumnSize.S),
          DataColumn2(label: Text('Created'), size: ColumnSize.S),
          DataColumn2(label: Text('Actions'), size: ColumnSize.M, fixedWidth: 200),
        ],
        rows: rows
            .map((user) => DataRow(cells: [
          DataCell(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  user.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                if (user.userName != null && user.userName != user.email)
                  Text(
                    user.userName!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
              ],
            ),
          ),
          DataCell(Text(user.email)),
          DataCell(
            Wrap(
              spacing: 4,
              children: user.roles.map((role) => Chip(
                label: Text(role),
                backgroundColor: role == 'Admin'
                  ? Colors.red.shade100
                  : Colors.blue.shade100,
                labelStyle: TextStyle(
                  fontSize: 10,
                  color: role == 'Admin' ? Colors.red.shade800 : Colors.blue.shade800,
                ),
              )).toList(),
            ),
          ),
          DataCell(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  user.emailConfirmed ? Icons.verified : Icons.pending,
                  size: 16,
                  color: user.emailConfirmed ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 4),
                Text(
                  user.emailConfirmed ? 'Verified' : 'Pending',
                  style: TextStyle(
                    fontSize: 12,
                    color: user.emailConfirmed ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
          ),
          DataCell(
            Text(
              user.createdAt != null
                ? DateFormat('MMM d, y').format(user.createdAt!)
                : 'Unknown',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          DataCell(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 18),
                  tooltip: 'Edit User',
                  onPressed: () => _editUser(context, user),
                ),
                IconButton(
                  icon: Icon(
                    user.lockoutEnabled ? Icons.lock : Icons.lock_open,
                    size: 18,
                  ),
                  tooltip: user.lockoutEnabled ? 'Unlock User' : 'Lock User',
                  onPressed: () => _toggleLockout(context, ref, user),
                ),
                IconButton(
                  icon: const Icon(Icons.key, size: 18),
                  tooltip: 'Reset Password',
                  onPressed: () => _resetPassword(context, ref, user),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                  tooltip: 'Delete User',
                  onPressed: () => _deleteUser(context, ref, user),
                ),
              ],
            ),
          ),
        ]))
            .toList(),
      ),
    );
  }

  void _editUser(BuildContext context, User user) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => UserFormScreen(existing: user),
      ),
    );
  }

  void _toggleLockout(BuildContext context, WidgetRef ref, User user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user.lockoutEnabled ? 'Unlock User' : 'Lock User'),
        content: Text(
          user.lockoutEnabled
            ? 'Are you sure you want to unlock ${user.displayName}?'
            : 'Are you sure you want to lock ${user.displayName}? They will not be able to log in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(user.lockoutEnabled ? 'Unlock' : 'Lock'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(usersProvider.notifier).toggleUserLockout(user.id, !user.lockoutEnabled);
        if (context.mounted) {
          showSnack(context,
            '${user.displayName} has been ${user.lockoutEnabled ? 'unlocked' : 'locked'}');
        }
      } catch (e) {
        if (context.mounted) {
          showSnack(context, 'Error: $e', error: true);
        }
      }
    }
  }

  void _resetPassword(BuildContext context, WidgetRef ref, User user) {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reset Password for ${user.displayName}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm Password',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value != passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  await ref.read(usersProvider.notifier).resetUserPassword(
                    user.id,
                    passwordController.text
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    showSnack(context, 'Password reset for ${user.displayName}');
                  }
                } catch (e) {
                  if (context.mounted) {
                    showSnack(context, 'Error: $e', error: true);
                  }
                }
              }
            },
            child: const Text('Reset Password'),
          ),
        ],
      ),
    );
  }

  void _deleteUser(BuildContext context, WidgetRef ref, User user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text(
          'Are you sure you want to delete ${user.displayName}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(usersProvider.notifier).deleteUser(user.id);
        if (context.mounted) {
          showSnack(context, '${user.displayName} has been deleted');
        }
      } catch (e) {
        if (context.mounted) {
          showSnack(context, 'Error: $e', error: true);
        }
      }
    }
  }
}
