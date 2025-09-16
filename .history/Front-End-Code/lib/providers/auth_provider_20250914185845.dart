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

  List<String> _extractRolesFromToken(String token) {
    try {
      print('Attempting to decode JWT token...');
      
      // Simple JWT decoder without external dependencies
      final parts = token.split('.');
      if (parts.length != 3) {
        print('Invalid JWT token format');
        return [];
      }

      // Decode the payload (middle part)
      final payload = parts[1];
      // Add padding if needed
      final paddedPayload = payload + '=' * (4 - payload.length % 4);
      
      // Decode base64
      final decodedBytes = base64Url.decode(paddedPayload);
      final decodedString = utf8.decode(decodedBytes);
      final payloadMap = json.decode(decodedString);

      // Debug: print all claims to see what's available
      print('JWT Payload keys: ${payloadMap.keys.toList()}');
      print('JWT Payload: $payloadMap');

      // Check for role claims - ASP.NET Core uses ClaimTypes.Role which maps to this URI
      final rolesClaim = payloadMap[
          'http://schemas.microsoft.com/ws/2008/06/identity/claims/role'];
      if (rolesClaim is List) {
        print('Found roles (URI): $rolesClaim');
        return rolesClaim.cast<String>();
      } else if (rolesClaim is String) {
        print('Found role (URI): $rolesClaim');
        return [rolesClaim];
      }

      // Also check for simple 'role' claim as fallback
      final simpleRoleClaim = payloadMap['role'];
      if (simpleRoleClaim is List) {
        print('Found roles (simple): $simpleRoleClaim');
        return simpleRoleClaim.cast<String>();
      } else if (simpleRoleClaim is String) {
        print('Found role (simple): $simpleRoleClaim');
        return [simpleRoleClaim];
      }

      print('No roles found in token - user has no special roles');
      return [];
    } catch (e) {
      print('Error decoding JWT token: $e');
      print('Continuing without role extraction - user will have no special roles');
      return [];
    }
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
