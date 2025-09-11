
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/smtp_account.dart';
import '../providers/smtp_provider.dart';
import '../widgets/common.dart';
import 'smtp_form.dart';

class SmtpListScreen extends ConsumerWidget {
  const SmtpListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(smtpProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('SMTP Accounts', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              FilledButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SmtpFormScreen())),
                icon: const Icon(Icons.add),
                label: const Text('New SMTP'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (rows) => SmtpTable(rows: rows),
            ),
          ),
        ],
      ),
    );
  }
}

class SmtpTable extends ConsumerWidget {
  final List<SmtpAccount> rows;
  const SmtpTable({super.key, required this.rows});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: DataTable2(
        columnSpacing: 12,
        horizontalMargin: 12,
        headingTextStyle: const TextStyle(fontWeight: FontWeight.bold),
        columns: const [
          DataColumn2(label: Text('ID'), size: ColumnSize.S),
          DataColumn(label: Text('Name')),
          DataColumn(label: Text('Host')),
          DataColumn2(label: Text('Port'), size: ColumnSize.S),
          DataColumn2(label: Text('TLS'), size: ColumnSize.S),
          DataColumn2(label: Text('User'), size: ColumnSize.M),
          DataColumn2(label: Text('Actions'), size: ColumnSize.M),
        ],
        rows: rows.map((a) => DataRow(cells: [
          DataCell(Text(a.id.toString())),
          DataCell(Text(a.name)),
          DataCell(Text(a.host)),
          DataCell(Text(a.port.toString())),
          DataCell(Icon(a.useTls ? Icons.lock : Icons.lock_open, size: 18)),
          DataCell(Text(a.username ?? '—')),
          DataCell(Row(children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SmtpFormScreen(existing: a))),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: () async {
                final ok = await confirmDialog(context, 'Delete SMTP', 'Delete "${a.name}"? (Must not be in use by any job)');
                if (ok == true) {
                  try {
                    await ref.read(smtpProvider.notifier).remove(a.id);
                    showSnack(context, 'Deleted');
                  } catch (e) { showSnack(context, 'Delete failed: $e', error: true); }
                }
              },
            ),
          ])),
        ])).toList(),
      ),
    );
  }
}
