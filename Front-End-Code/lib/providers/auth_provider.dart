import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../core/auth_token_store.dart';
import 'api_service.dart';
import 'dart:html' as html show window;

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
  (ref) => AuthController(),
);

class AuthController extends StateNotifier<AuthState> {
  // Web-compatible storage
  Future<void> _writeStorage(String key, String value) async {
    if (kIsWeb) {
      html.window.localStorage[key] = value;
    }
  }

  Future<String?> _readStorage(String key) async {
    if (kIsWeb) {
      return html.window.localStorage[key];
    }
    return null;
  }

  Future<void> _deleteStorage(String key) async {
    if (kIsWeb) {
      html.window.localStorage.remove(key);
    }
  }

  AuthController() : super(const AuthState(checking: true)) {
    _bootstrap();
  }

  Map<String, dynamic> _decodeJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        throw Exception('Invalid JWT token format');
      }

      // Decode the payload (second part)
      final payload = parts[1];
      // Add padding if needed
      final normalized = base64Url.normalize(payload);
      final resp = utf8.decode(base64Url.decode(normalized));
      return json.decode(resp);
    } catch (e) {
      throw Exception('Failed to decode JWT: $e');
    }
  }

  List<String> _extractRolesFromToken(String token) {
    try {
      final payload = _decodeJwt(token);

      // Debug: print all claims to see what's available
      print('JWT Payload keys: ${payload.keys.toList()}');
      print('JWT Payload: $payload');

      // Check for role claims - ASP.NET Core uses ClaimTypes.Role which maps to this URI
      final rolesClaim = payload[
          'http://schemas.microsoft.com/ws/2008/06/identity/claims/role'];
      if (rolesClaim is List) {
        print('Found roles (URI): $rolesClaim');
        return rolesClaim.cast<String>();
      } else if (rolesClaim is String) {
        print('Found role (URI): $rolesClaim');
        return [rolesClaim];
      }

      // Also check for simple 'role' claim as fallback
      final simpleRoleClaim = payload['role'];
      if (simpleRoleClaim is List) {
        print('Found roles (simple): $simpleRoleClaim');
        return simpleRoleClaim.cast<String>();
      } else if (simpleRoleClaim is String) {
        print('Found role (simple): $simpleRoleClaim');
        return [simpleRoleClaim];
      }

      print('No roles found in token');
      return [];
    } catch (e) {
      print('Error decoding JWT token: $e');
      return [];
    }
  }

  Future<void> _bootstrap() async {
    final t = await _readStorage('auth_token');
    final userID = await _readStorage('userID');

    AuthTokenStore.token = t;
    AuthTokenStore.userID = userID;
    AuthTokenStore.onUnauthorized = () {
      logout();
    };

    List<String> roles = [];
    String? email;

    if (t != null && t.isNotEmpty) {
      roles = _extractRolesFromToken(t);
      try {
        final payload = _decodeJwt(t);
        email = payload['email'] ?? payload['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress'];
      } catch (e) {
        print('Error decoding email from token: $e');
      }
    }

    state = AuthState(
      checking: false,
      token: t,
      email: email,
      userID: userID,
      roles: roles
    );

    print('Bootstrap complete - Auth state: ${state.isAuthed}, roles: ${state.roles}');
  }

  Future<bool> login(String email, String password) async {
    try {
      print('Login attempt for: $email');
      final api = ApiService(Dio());
      final responseList = await api.login(email, password);

      if (responseList.isEmpty || responseList[0].isEmpty) {
        print('Login failed: Empty response');
        return false;
      }

      final token = responseList[0];
      final userID = responseList.length > 1 ? responseList[1] : '';

      print('Login successful, storing token and userID');
      await _writeStorage('auth_token', token);
      await _writeStorage('userID', userID);
      AuthTokenStore.token = token;
      AuthTokenStore.userID = userID;

      final roles = _extractRolesFromToken(token);
      print('Setting auth state - isAuthed will be: ${token.isNotEmpty}, roles: $roles');

      state = AuthState(
          checking: false,
          token: token,
          email: email,
          userID: userID,
          roles: roles);

      print('Auth state updated - isAuthed: ${state.isAuthed}, roles: ${state.roles}');

      // Force a rebuild by notifying listeners again
      Future.microtask(() {
        if (mounted) {
          state = state.copyWith(); // Trigger rebuild
        }
      });

      return true;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  Future<bool> register(String email, String password) async {
    try {
      final api = ApiService(Dio());
      final token = await api.register(email, password);

      if (token.isEmpty) {
        return false;
      }

      await _writeStorage('auth_token', token);
      AuthTokenStore.token = token;

      final roles = _extractRolesFromToken(token);
      state =
          AuthState(checking: false, token: token, email: email, roles: roles);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> logout() async {
    await _deleteStorage('auth_token');
    await _deleteStorage('userID');
    AuthTokenStore.token = null;
    AuthTokenStore.userID = null;
    state = const AuthState(checking: false, token: null, roles: []);
  }
}
