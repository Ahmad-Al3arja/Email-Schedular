class JobAttachment {
  final int id;
  final String fileName;
  final String? contentType;
  final int length;
  JobAttachment({required this.id, required this.fileName, this.contentType, required this.length});
  factory JobAttachment.fromJson(Map<String, dynamic> j) => JobAttachment(
    id: j['id'] as int,
    fileName: j['fileName'] as String,
    contentType: j['contentType'] as String?,
    length: (j['length'] as num?)?.toInt() ?? 0,
  );
}
