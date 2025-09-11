
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/smtp_account.dart';
import 'api_service.dart';

final smtpProvider = StateNotifierProvider<SmtpNotifier, AsyncValue<List<SmtpAccount>>>(
  (ref) => SmtpNotifier(ref.read(apiServiceProvider)),
);

class SmtpNotifier extends StateNotifier<AsyncValue<List<SmtpAccount>>> {
  SmtpNotifier(this._api) : super(const AsyncValue.loading()) {
    // Defer the first refresh to the next microtask to avoid modifying providers during build.
    Future.microtask(() => refresh());
  }

  final ApiService _api;

  Future<void> refresh() async {
    try {
      state = const AsyncValue.loading();
      final rows = await _api.getSmtpAccounts();
      state = AsyncValue.data(rows);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<int> create(SmtpAccount a) async {
    final id = await _api.createSmtp(a);
    await refresh();
    return id;
  }

  Future<void> update(SmtpAccount a) async {
    await _api.updateSmtp(a.id, a);
    await refresh();
  }

  Future<void> remove(int id) async {
    await _api.deleteSmtp(id);
    await refresh();
  }
}
