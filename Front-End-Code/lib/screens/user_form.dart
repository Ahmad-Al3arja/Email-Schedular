import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../providers/users_provider.dart';
import '../widgets/common.dart';

class UserFormScreen extends ConsumerStatefulWidget {
  final User? existing;
  const UserFormScreen({super.key, this.existing});

  @override
  ConsumerState<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends ConsumerState<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _userNameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  bool _emailConfirmed = false;
  bool _lockoutEnabled = false;
  List<String> _selectedRoles = [];
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  final List<String> _availableRoles = ['Admin', 'User', 'Moderator'];

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final user = widget.existing!;
      _emailCtrl.text = user.email;
      _userNameCtrl.text = user.userName ?? user.email;
      _emailConfirmed = user.emailConfirmed;
      _lockoutEnabled = user.lockoutEnabled;
      _selectedRoles = List.from(user.roles);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _userNameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  bool get isEditing => widget.existing != null;

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (!isEditing && (value == null || value.isEmpty)) {
      return 'Password is required';
    }
    if (value != null && value.isNotEmpty && value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (!isEditing && _passwordCtrl.text.isNotEmpty) {
      if (value != _passwordCtrl.text) {
        return 'Passwords do not match';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit User' : 'Add User'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            label: const Text('Cancel'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Basic Information
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Basic Information',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Email Address *',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: _validateEmail,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextFormField(
                                controller: _userNameCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (!isEditing) ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _passwordCtrl,
                                  obscureText: _hidePassword,
                                  decoration: InputDecoration(
                                    labelText: 'Password *',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                      icon: Icon(_hidePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined),
                                    ),
                                  ),
                                  validator: _validatePassword,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextFormField(
                                  controller: _confirmPasswordCtrl,
                                  obscureText: _hideConfirmPassword,
                                  decoration: InputDecoration(
                                    labelText: 'Confirm Password *',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _hideConfirmPassword = !_hideConfirmPassword),
                                      icon: Icon(_hideConfirmPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined),
                                    ),
                                  ),
                                  validator: _validateConfirmPassword,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Roles
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Roles & Permissions',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _availableRoles.map((role) {
                            final isSelected = _selectedRoles.contains(role);
                            return FilterChip(
                              label: Text(role),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedRoles.add(role);
                                  } else {
                                    _selectedRoles.remove(role);
                                  }
                                });
                              },
                              avatar: isSelected ? const Icon(Icons.check, size: 18) : null,
                            );
                          }).toList(),
                        ),
                        if (_selectedRoles.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Note: Users without roles will have basic access only',
                              style: TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Account Settings
                if (isEditing)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Account Settings',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 16),
                          SwitchListTile(
                            title: const Text('Email Confirmed'),
                            subtitle: const Text('Whether the user has confirmed their email address'),
                            value: _emailConfirmed,
                            onChanged: (value) => setState(() => _emailConfirmed = value),
                          ),
                          SwitchListTile(
                            title: const Text('Lockout Enabled'),
                            subtitle: const Text('Whether the user account can be locked out'),
                            value: _lockoutEnabled,
                            onChanged: (value) => setState(() => _lockoutEnabled = value),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 32),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      label: const Text('Cancel'),
                    ),
                    const SizedBox(width: 16),
                    FilledButton.icon(
                      onPressed: _handleSave,
                      icon: const Icon(Icons.save),
                      label: Text(isEditing ? 'Update User' : 'Create User'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final user = User(
        id: widget.existing?.id ?? '',
        email: _emailCtrl.text.trim(),
        userName: _userNameCtrl.text.trim().isEmpty ? null : _userNameCtrl.text.trim(),
        roles: _selectedRoles,
        emailConfirmed: _emailConfirmed,
        lockoutEnabled: _lockoutEnabled,
      );

      if (isEditing) {
        await ref.read(usersProvider.notifier).updateUser(user);
        if (mounted) {
          showSnack(context, 'User updated successfully');
          Navigator.pop(context);
        }
      } else {
        await ref.read(usersProvider.notifier).createUser(user, _passwordCtrl.text);
        if (mounted) {
          showSnack(context, 'User created successfully');
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Error: $e', error: true);
      }
    }
  }
}