
class User {
  final String id;
  final String email;
  final String? userName;
  final List<String> roles;
  final bool emailConfirmed;
  final bool lockoutEnabled;
  final DateTime? lockoutEnd;
  final DateTime? createdAt;
  final DateTime? lastLogin;

  User({
    required this.id,
    required this.email,
    this.userName,
    this.roles = const [],
    this.emailConfirmed = false,
    this.lockoutEnabled = false,
    this.lockoutEnd,
    this.createdAt,
    this.lastLogin,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'] ?? '',
    email: j['email'] ?? '',
    userName: j['userName'],
    roles: (j['roles'] as List<dynamic>?)?.cast<String>() ?? [],
    emailConfirmed: j['emailConfirmed'] ?? false,
    lockoutEnabled: j['lockoutEnabled'] ?? false,
    lockoutEnd: j['lockoutEnd'] != null ? DateTime.tryParse(j['lockoutEnd']) : null,
    createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt']) : null,
    lastLogin: j['lastLogin'] != null ? DateTime.tryParse(j['lastLogin']) : null,
  );

  Map<String, dynamic> toCreateJson() => {
    'email': email,
    'userName': userName ?? email,
    'password': '', // Will be set in the form
    'roles': roles,
  };

  Map<String, dynamic> toUpdateJson() => {
    'email': email,
    'userName': userName ?? email,
    'roles': roles,
    'emailConfirmed': emailConfirmed,
    'lockoutEnabled': lockoutEnabled,
  };

  User copyWith({
    String? id,
    String? email,
    String? userName,
    List<String>? roles,
    bool? emailConfirmed,
    bool? lockoutEnabled,
    DateTime? lockoutEnd,
    DateTime? createdAt,
    DateTime? lastLogin,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      userName: userName ?? this.userName,
      roles: roles ?? this.roles,
      emailConfirmed: emailConfirmed ?? this.emailConfirmed,
      lockoutEnabled: lockoutEnabled ?? this.lockoutEnabled,
      lockoutEnd: lockoutEnd ?? this.lockoutEnd,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  bool get isAdmin => roles.contains('Admin');
  String get displayName => userName ?? email;
  String get rolesList => roles.isEmpty ? 'User' : roles.join(', ');
}
