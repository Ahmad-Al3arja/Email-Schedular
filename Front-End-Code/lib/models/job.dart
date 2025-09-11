
class Job {
  final int id;
  final String name;
  final String fromAddr;
  final List<String> toAddrs;
  final List<String> ccAddrs;
  final String subject;
  final String body;
  final int smtpAccountId;
  final int? maxRuns;
  final int runsDone;
  final bool enabled;
  final String timezone;
  final Map<String, dynamic> schedule;

  Job({
    required this.id,
    required this.name,
    required this.fromAddr,
    required this.toAddrs,
    required this.ccAddrs,
    required this.subject,
    required this.body,
    required this.smtpAccountId,
    required this.maxRuns,
    required this.runsDone,
    required this.enabled,
    required this.timezone,
    required this.schedule,
  });

  factory Job.fromJson(Map<String, dynamic> j) => Job(
    id: j['id'],
    name: j['name'] ?? '',
    fromAddr: j['fromAddr'] ?? '',
    toAddrs: (j['toAddrs'] as List?)?.map((e) => e.toString()).toList() ?? <String>[],
    ccAddrs: (j['ccAddrs'] as List?)?.map((e) => e.toString()).toList() ?? <String>[],
    subject: j['subject'] ?? '',
    body: j['body'] ?? '',
    smtpAccountId: j['smtpAccountId'] ?? 0,
    maxRuns: j['maxRuns'],
    runsDone: j['runsDone'] ?? 0,
    enabled: j['enabled'] ?? true,
    timezone: j['timezone'] ?? 'UTC',
    schedule: Map<String, dynamic>.from(j['schedule'] ?? {}),
  );

  Map<String, dynamic> toPayloadJson() => {
    'name': name,
    'fromAddr': fromAddr,
    'toAddrs': toAddrs,
    'ccAddrs': ccAddrs,
    'subject': subject,
    'body': body,
    'smtpAccountId': smtpAccountId,
    'maxRuns': maxRuns,
    'runsDone': runsDone,
    'enabled': enabled,
    'timezone': timezone,
    'schedule': schedule,
  };
}
