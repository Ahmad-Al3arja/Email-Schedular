import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/api_service.dart';

class AttachmentUploadButton extends ConsumerStatefulWidget {
  final int jobId;
  const AttachmentUploadButton({super.key, required this.jobId});

  @override
  ConsumerState<AttachmentUploadButton> createState() => _AttachmentUploadButtonState();
}

class _AttachmentUploadButtonState extends ConsumerState<AttachmentUploadButton> {
  double _progress = 0;

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withReadStream: true, // important for large files
    );
    if (result == null) return;

    final api = ref.read(apiServiceProvider);
    setState(() => _progress = 0);

    await api.uploadJobAttachments(
      jobId: widget.jobId,
      files: result.files,
      onProgress: (sent, total) {
        if (total > 0) {
          setState(() => _progress = (sent / total).clamp(0, 1));
        }
      },
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attachments uploaded')),
      );
      setState(() => _progress = 0);
      // TODO: refresh attachments list if you show it
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: _pickAndUpload,
          icon: const Icon(Icons.attach_file),
          label: const Text('Add attachments'),
        ),
        if (_progress > 0) ...[
          const SizedBox(width: 12),
          SizedBox(
            width: 160,
            child: LinearProgressIndicator(value: _progress),
          ),
          const SizedBox(width: 8),
          Text('${(_progress * 100).toStringAsFixed(0)}%'),
        ]
      ],
    );
  }
}
