
class User {
  final String id;
  final String email;

  User({
    required this.id,
    required this.email,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'],
    email: j['email'] ?? '',
  );

  Map<String, dynamic> toCreateUpdateJson() => {
    'email': email,
  };
}
