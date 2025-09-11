import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job_attachment.dart';
import '../providers/api_service.dart';


class AttachmentList extends ConsumerStatefulWidget {
  final int jobId;
  const AttachmentList({super.key, required this.jobId});

  @override
  ConsumerState<AttachmentList> createState() => _AttachmentListState();
}

class _AttachmentListState extends ConsumerState<AttachmentList> {
  late Future<List<JobAttachment>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(apiServiceProvider).listJobAttachments(widget.jobId);
  }

  Future<void> _refresh() async {
    setState(() {
      _future = ref.read(apiServiceProvider).listJobAttachments(widget.jobId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<JobAttachment>>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator());
        final items = snap.data!;
        if (items.isEmpty) return const Text('No attachments');

        return Column(
          children: [
            for (final a in items)
              ListTile(
                leading: const Icon(Icons.insert_drive_file),
                title: Text(a.fileName),
                subtitle: Text('${a.contentType ?? 'file'} • ${(a.length/1024).toStringAsFixed(1)} KB'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    await ref.read(apiServiceProvider).deleteJobAttachment(widget.jobId, a.id);
                    await _refresh();
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
