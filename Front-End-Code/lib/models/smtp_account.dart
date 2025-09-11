
class SmtpAccount {
  final int id;
  final String name;
  final String host;
  final int port;
  final bool useTls;
  final String? username;
  final String? password;

  SmtpAccount({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.useTls,
    this.username,
    this.password,
  });

  factory SmtpAccount.fromJson(Map<String, dynamic> j) => SmtpAccount(
    id: j['id'],
    name: j['name'] ?? '',
    host: j['host'] ?? '',
    port: j['port'] ?? 25,
    useTls: j['useTls'] ?? false,
    username: j['username'],
  );

  Map<String, dynamic> toCreateUpdateJson() => {
    'name': name,
    'host': host,
    'port': port,
    'useTls': useTls,
    'username': username,
    if (password != null) 'password': password,
  };
}
