import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import 'api_service.dart';

/// Holds the current search text (empty = no filter)
final userSearchQueryProvider = StateProvider<String>((ref) => '');

/// Users notifier
final usersProvider = StateNotifierProvider.autoDispose<UsersNotifier, AsyncValue<List<User>>>(
      (ref) => UsersNotifier(ref.read(apiServiceProvider), ref),
);

class UsersNotifier extends StateNotifier<AsyncValue<List<User>>> {
  UsersNotifier(this._api, this._ref) : super(const AsyncValue.loading()) {
    // react to search text changes
    _ref.listen<String>(userSearchQueryProvider, (prev, next) {
      refresh(); // re-fetch whenever search changes
    });

    // initial load
    Future.microtask(() => refresh());
  }

  final ApiService _api;
  final Ref _ref;

  Future<void> refresh() async {
    try {
      state = const AsyncValue.loading();
      final query = _ref.read(userSearchQueryProvider).trim();
      final rows = await _api.getUsers(search: (query.isEmpty) ? '' : query);

      state = AsyncValue.data(rows);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createUser(User user, String password) async {
    final userData = user.toCreateJson();
    userData['password'] = password;
    await _api.createUser(userData);
    await refresh();
  }

  Future<void> updateUser(User user) async {
    await _api.updateUser(user.id, user.toUpdateJson());
    await refresh();
  }

  Future<void> deleteUser(String userId) async {
    await _api.deleteUser(userId);
    await refresh();
  }

  Future<void> toggleUserLockout(String userId, bool lockout) async {
    await _api.toggleUserLockout(userId, lockout);
    await refresh();
  }

  Future<void> resetUserPassword(String userId, String newPassword) async {
    await _api.resetUserPassword(userId, newPassword);
    await refresh();
  }
}
