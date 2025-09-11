
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/job.dart';
import '../providers/jobs_provider.dart';
import 'job_form.dart';
import '../widgets/common.dart';

class JobsListScreen extends ConsumerWidget {
  const JobsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(jobsProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Jobs', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              FilledButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JobFormScreen())),
                icon: const Icon(Icons.add),
                label: const Text('New Job'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (rows) => JobsTable(rows: rows),
            ),
          ),
        ],
      ),
    );
  }
}

class JobsTable extends ConsumerWidget {
  final List<Job> rows;
  const JobsTable({super.key, required this.rows});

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
          DataColumn2(label: Text('Enabled'), size: ColumnSize.S),
          DataColumn2(label: Text('Runs'), size: ColumnSize.S),
          DataColumn2(label: Text('SMTP'), size: ColumnSize.M),
          DataColumn2(label: Text('Actions'), size: ColumnSize.M),
        ],
        rows: rows.map((j) => DataRow(cells: [
          DataCell(Text(j.id.toString())),
          DataCell(Text(j.name)),
          DataCell(Switch(
            value: j.enabled,
            onChanged: (v) async {
              try { await ref.read(jobsProvider.notifier).toggle(j.id, v); }
              catch (e) { showSnack(context, 'Toggle failed: $e', error: true); }
            },
          )),
          DataCell(Text('${j.runsDone}${j.maxRuns != null ? ' / ${j.maxRuns}' : ''}')),
          DataCell(Text(j.smtpAccountId.toString())),
          DataCell(Row(children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JobFormScreen(existing: j))),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: () async {
                final ok = await confirmDialog(context, 'Delete Job', 'Are you sure you want to delete "${j.name}"?');
                if (ok == true) {
                  try {
                    await ref.read(jobsProvider.notifier).remove(j.id);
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
