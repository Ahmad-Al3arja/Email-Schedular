import 'dart:convert';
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
  bool get isAdmin => roles.contains('Admin');
}

final authProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) =>
      AuthController(), // Removed the `ref.read` since `Reader` isn't needed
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

    List<String> roles = [];
    if (t != null && t.isNotEmpty) {
      roles = _extractRolesFromToken(t);
    }

    state = AuthState(checking: false, token: t, roles: roles);
  }

  Future<bool> login(String email, String password) async {
    try {
      final api = ApiService(Dio());
      final responseList = await api.login(email, password);

      if (responseList.isEmpty || responseList[0].isEmpty) {
        return false;
      }

      final token = responseList[0];
      final userID = responseList.length > 1 ? responseList[1] : '';

      await _storage.write(key: 'auth_token', value: token);
      await _storage.write(key: 'userID', value: userID);
      AuthTokenStore.token = token;
      AuthTokenStore.userID = userID;

      final roles = _extractRolesFromToken(token);
      state = AuthState(
          checking: false,
          token: token,
          email: email,
          userID: userID,
          roles: roles);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> register(String email, String password) async {
    try {
      final api = ApiService(Dio());
      final token = await api.register(email, password);

      print('Auth provider received token: "$token"');
      print('Token is empty: ${token.isEmpty}');

      if (token.isEmpty) {
        print('Token is empty, returning false');
        return false;
      }

      await _storage.write(key: 'auth_token', value: token);
      AuthTokenStore.token = token;

      // Extract roles with error handling
      List<String> roles = [];
      try {
        roles = _extractRolesFromToken(token);
      } catch (e) {
        print('Role extraction failed, continuing with empty roles: $e');
        roles = [];
      }

      state =
          AuthState(checking: false, token: token, email: email, roles: roles);
      print('Auth state updated successfully');
      return true;
    } catch (e) {
      print('Auth provider error: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: 'auth_token');
    AuthTokenStore.token = null;
    state = const AuthState(checking: false, token: null, roles: []);
  }
}
