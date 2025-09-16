
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/auth_token_store.dart';
import '../models/job.dart';
import '../providers/jobs_provider.dart';
import '../providers/smtp_provider.dart';
import '../widgets/attachment_button.dart';
import '../widgets/schedule_editor.dart';
import '../widgets/common.dart';
import '../widgets/form_section.dart';
import 'attachment_list.dart';

class JobFormScreen extends ConsumerStatefulWidget {
  final Job? existing;
  const JobFormScreen({super.key, this.existing});

  @override
  ConsumerState<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends ConsumerState<JobFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  final _ccCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _timezoneCtrl = TextEditingController(text: 'Asia/Riyadh');
  final _maxRunsCtrl = TextEditingController();
  bool _enabled = true;
  int? _smtpAccountId;
  Map<String, dynamic> _schedule = {'type': 'daily', 'at': '09:00'};

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final j = widget.existing!;
      _nameCtrl.text = j.name;
      _fromCtrl.text = j.fromAddr;
      _toCtrl.text = j.toAddrs.join(', ');
      _ccCtrl.text = j.ccAddrs.join(', ');
      _subjectCtrl.text = j.subject;
      _bodyCtrl.text = j.body;
      _maxRunsCtrl.text = j.maxRuns?.toString() ?? '';
      _enabled = j.enabled;
      _timezoneCtrl.text = j.timezone;
      _schedule = Map<String, dynamic>.from(j.schedule);
      // Don't set _smtpAccountId here - wait for SMTP data to load first
    }
    // Schedule provider refresh after first frame to avoid modifying providers during build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        await ref.read(smtpProvider.notifier).refresh();
        // Set SMTP account ID after data is loaded
        if (widget.existing != null) {
          final smtpState = ref.read(smtpProvider);
          smtpState.whenData((accounts) {
            final accountExists = accounts.any((a) => a.id == widget.existing!.smtpAccountId);
            if (accountExists && mounted) {
              setState(() {
                _smtpAccountId = widget.existing!.smtpAccountId;
              });
            }
          });
        }
      }
    });
  }

  List<String> _splitEmails(String s) {
    return s.split(RegExp(r'[;,\s]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Widget build(BuildContext context) {
    final smtpState = ref.watch(smtpProvider);
    final isEditing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Job' : 'New Job'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(child: Text(_enabled ? 'Enabled' : 'Disabled')),
          ),
          Switch(
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FormSection(
              title: 'Basics',
              subtitle: 'Name this job and choose an SMTP account',
              children: [
                Wrap(spacing: 16, runSpacing: 16, children: [
                  SizedBox(
                    width: 420,
                    child: TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Job name', prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                  ),
                  SizedBox(
                    width: 420,
                    child: DropdownButtonFormField<int>(
                      value: smtpState.when(
                        loading: () => null,
                        error: (_, __) => null,
                        data: (accounts) {
                          // Only return the value if it exists in the available accounts
                          if (_smtpAccountId != null && accounts.any((a) => a.id == _smtpAccountId)) {
                            return _smtpAccountId;
                          }
                          return null;
                        },
                      ),
                      items: smtpState.when(
                        loading: () => const [DropdownMenuItem(value: null, child: Text('Loading...'))],
                        error: (e, _) => [DropdownMenuItem(value: null, child: Text('Error loading accounts'))],
                        data: (rows) {
                          // Ensure unique values by using a Set to remove duplicates
                          final uniqueRows = <int, dynamic>{};
                          for (final account in rows) {
                            uniqueRows[account.id] = account;
                          }
                          return uniqueRows.values
                              .map((a) => DropdownMenuItem<int>(value: a.id, child: Text('${a.id} • ${a.name}')))
                              .toList();
                        },
                      ),
                      onChanged: (v) => setState(() => _smtpAccountId = v),
                      decoration: const InputDecoration(
                        labelText: 'SMTP account', prefixIcon: Icon(Icons.mark_email_unread_outlined),
                      ),
                      validator: (v) => v == null ? 'Select SMTP account' : null,
                    ),
                  ),
                  SizedBox(
                    width: 300,
                    child: TextFormField(
                      controller: _timezoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Timezone (IANA)', prefixIcon: Icon(Icons.public_outlined),
                        helperText: 'e.g. Asia/Riyadh, UTC',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: TextFormField(
                      controller: _maxRunsCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Max runs (optional)', prefixIcon: Icon(Icons.countertops_outlined),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 16),
            FormSection(
              title: 'Recipients',
              subtitle: 'From, To and CC addresses',
              children: [
                Wrap(spacing: 16, runSpacing: 16, children: [
                  SizedBox(
                    width: 420,
                    child: TextFormField(
                      controller: _fromCtrl,
                      decoration: const InputDecoration(
                        labelText: 'From address', prefixIcon: Icon(Icons.alternate_email),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                  ),
                  SizedBox(
                    width: 560,
                    child: TextFormField(
                      controller: _toCtrl,
                      decoration: const InputDecoration(
                        labelText: 'To (comma/space separated)',
                        prefixIcon: Icon(Icons.send_to_mobile_outlined),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 560,
                    child: TextFormField(
                      controller: _ccCtrl,
                      decoration: const InputDecoration(
                        labelText: 'CC (comma/space separated)',
                        prefixIcon: Icon(Icons.forward_to_inbox_outlined),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 16),
            FormSection(
              title: 'Message',
              subtitle: 'Subject and HTML body',
              children: [
                TextFormField(
                  controller: _subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subject', prefixIcon: Icon(Icons.subject_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bodyCtrl,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Body (HTML allowed)',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.notes_outlined),
                    helperText: 'You can paste HTML here; it will be sent as-is.',
                  ),
                ),
                if (widget.existing != null) ...[
                  AttachmentUploadButton(jobId: widget.existing!.id),
                  const SizedBox(height: 12),
                  AttachmentList(jobId: widget.existing!.id),
                ] else ...[
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Attachments can be added after saving the job.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            FormSection(
              title: 'Scheduling',
              subtitle: 'Choose when and how often this job runs',
              children: [
                ScheduleEditor(
                  initial: _schedule,
                  onChanged: (m) => _schedule = m,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    if (_smtpAccountId == null) { showSnack(context, 'Select SMTP Account', error: true); return; }
                    final _userID = await _storage.read(key: 'userID');
                    final j = Job(
                      id: widget.existing?.id ?? 0,
                      name: _nameCtrl.text.trim(),
                      fromAddr: _fromCtrl.text.trim(),
                      toAddrs: _splitEmails(_toCtrl.text),
                      ccAddrs: _splitEmails(_ccCtrl.text),
                      subject: _subjectCtrl.text.trim(),
                      body: _bodyCtrl.text,
                      smtpAccountId: _smtpAccountId!,
                      maxRuns: _maxRunsCtrl.text.isEmpty ? null : int.tryParse(_maxRunsCtrl.text),
                      runsDone: widget.existing?.runsDone ?? 0,
                      enabled: _enabled,
                      timezone: _timezoneCtrl.text.trim().isEmpty ? 'UTC' : _timezoneCtrl.text.trim(),
                      schedule: _schedule,
                    );
                    try {
                      if (widget.existing == null) {
                        await ref.read(jobsProvider.notifier).create(j);
                        if (mounted) Navigator.pop(context);
                        showSnack(context, 'Job created');
                      } else {
                        await ref.read(jobsProvider.notifier).update(j);
                        if (mounted) Navigator.pop(context);
                        showSnack(context, 'Job updated');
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
