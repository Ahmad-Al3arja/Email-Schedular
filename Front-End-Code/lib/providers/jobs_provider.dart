
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/job.dart';
import 'api_service.dart';

final jobsProvider = StateNotifierProvider<JobsNotifier, AsyncValue<List<Job>>>(
  (ref) => JobsNotifier(ref.read(apiServiceProvider)),
);

class JobsNotifier extends StateNotifier<AsyncValue<List<Job>>> {
  JobsNotifier(this._api) : super(const AsyncValue.loading()) {
    // Defer the first refresh to the next microtask to avoid modifying providers during build.
    Future.microtask(() => refresh());
  }

  final ApiService _api;


  Future<void> refresh() async {
    try {
      state = const AsyncValue.loading();
      final rows = await _api.getJobs();
      state = AsyncValue.data(rows);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> create(Job j) async {
    await _api.createJob(j.toPayloadJson());
    await refresh();
  }

  Future<void> update(Job j) async {
    await _api.updateJob(j.id, j.toPayloadJson());
    await refresh();
  }

  Future<void> remove(int id) async {
    await _api.deleteJob(id);
    await refresh();
  }

  Future<void> toggle(int id, bool enabled) async {
    await _api.toggleJob(id, enabled);
    await refresh();
  }
}
