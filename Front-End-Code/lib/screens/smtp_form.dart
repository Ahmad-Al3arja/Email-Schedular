
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/smtp_account.dart';
import '../providers/smtp_provider.dart';
import '../widgets/common.dart';
import '../widgets/form_section.dart';

class SmtpFormScreen extends ConsumerStatefulWidget {
  final SmtpAccount? existing;
  const SmtpFormScreen({super.key, this.existing});

  @override
  ConsumerState<SmtpFormScreen> createState() => _SmtpFormScreenState();
}

class _SmtpFormScreenState extends ConsumerState<SmtpFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '587');
  bool _useTls = true;
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final a = widget.existing!;
      _nameCtrl.text = a.name;
      _hostCtrl.text = a.host;
      _portCtrl.text = a.port.toString();
      _useTls = a.useTls;
      _userCtrl.text = a.username ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit SMTP Account' : 'New SMTP Account')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FormSection(
              title: 'Server',
              subtitle: 'SMTP host and port',
              children: [
                Wrap(spacing: 16, runSpacing: 16, children: [
                  SizedBox(
                    width: 420,
                    child: TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Display name', prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                  ),
                  SizedBox(
                    width: 420,
                    child: TextFormField(
                      controller: _hostCtrl,
                      decoration: const InputDecoration(
                        labelText: 'SMTP host', prefixIcon: Icon(Icons.cloud_outlined),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: TextFormField(
                      controller: _portCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Port', prefixIcon: Icon(Icons.numbers_outlined),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => (int.tryParse(v ?? '') == null) ? 'Number' : null,
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Use TLS'),
                      value: _useTls,
                      onChanged: (v) => setState(() => _useTls = v),
                    ),
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 16),
            FormSection(
              title: 'Credentials',
              subtitle: 'Optional login for authenticated SMTP',
              children: [
                Wrap(spacing: 16, runSpacing: 16, children: [
                  SizedBox(
                    width: 420,
                    child: TextFormField(
                      controller: _userCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Username (optional)', prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 420,
                    child: TextFormField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password (optional)', prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    final a = SmtpAccount(
                      id: widget.existing?.id ?? 0,
                      name: _nameCtrl.text.trim(),
                      host: _hostCtrl.text.trim(),
                      port: int.tryParse(_portCtrl.text) ?? 25,
                      useTls: _useTls,
                      username: _userCtrl.text.trim().isEmpty ? null : _userCtrl.text.trim(),
                      password: _passCtrl.text.isEmpty ? null : _passCtrl.text,
                    );
                    try {
                      if (widget.existing == null) {
                        await ref.read(smtpProvider.notifier).create(a);
                        if (mounted) Navigator.pop(context);
                        showSnack(context, 'SMTP created');
                      } else {
                        await ref.read(smtpProvider.notifier).update(a);
                        if (mounted) Navigator.pop(context);
                        showSnack(context, 'SMTP updated');
                      }
                    } catch (e) {
                      showSnack(context, 'Save failed: $e', error: true);
                    }
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  label: const Text('Cancel'),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
