import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/auth_token_store.dart';
import 'api_service.dart';

class AuthState {
  final bool checking; // true while loading token from storage
  final String? token;
  final String? email;
  final String? userID;
  final List<String> roles;
  const AuthState(
      {required this.checking,
      this.token,
      this.email,
      this.userID,
      this.roles = const []});

  AuthState copyWith(
          {bool? checking,
          String? token,
          String? email,
          String? userID,
          List<String>? roles}) =>
      AuthState(
          checking: checking ?? this.checking,
          token: token ?? this.token,
          email: email ?? this.email,
          userID: userID ?? this.userID,
          roles: roles ?? this.roles);

  bool get isAuthed => token != null && token!.isNotEmpty;
  bool get isAdmin => email == 'faisal@faisal.com'; // Manual admin check for now
}

final authProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(),
);

class AuthController extends StateNotifier<AuthState> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  AuthController() : super(const AuthState(checking: true)) {
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final t = await _storage.read(key: 'auth_token');
    AuthTokenStore.token = t;
    AuthTokenStore.onUnauthorized = () {
      logout();
    };

    print('Bootstrap: token exists = ${t != null && t.isNotEmpty}');
    
    // Skip all JWT decoding - just check if token exists
    state = AuthState(checking: false, token: t, roles: []);
  }

  Future<bool> login(String email, String password) async {
    try {
      print('Starting login process...');
      final api = ApiService(Dio());
      final responseList = await api.login(email, password);

      if (responseList.isEmpty || responseList[0].isEmpty) {
        print('Login failed - no token received');
        return false;
      }

      final token = responseList[0];
      final userID = responseList.length > 1 ? responseList[1] : '';

      await _storage.write(key: 'auth_token', value: token);
      await _storage.write(key: 'userID', value: userID);
      AuthTokenStore.token = token;
      AuthTokenStore.userID = userID;

      print('Login successful, updating auth state');
      state = AuthState(
          checking: false,
          token: token,
          email: email,
          userID: userID,
          roles: []); // No role parsing for now
      return true;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  Future<bool> register(String email, String password) async {
    try {
      print('Starting registration process...');
      final api = ApiService(Dio());
      final token = await api.register(email, password);

      print('Auth provider received token: "$token"');
      print('Token is empty: ${token.isEmpty}');

      if (token.isEmpty) {
        print('Registration failed - no token received');
        return false;
      }

      await _storage.write(key: 'auth_token', value: token);
      AuthTokenStore.token = token;

      print('Registration successful, updating auth state');
      state = AuthState(
          checking: false,
          token: token,
          email: email,
          roles: []); // No role parsing for now
          
      print('Auth state updated successfully');
      return true;
    } catch (e) {
      print('Registration error: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: 'auth_token');
    AuthTokenStore.token = null;
    state = const AuthState(checking: false, token: null, roles: []);
  }
}