import 'dart:convert';
import 'dart:html' as html;

import 'package:dio/dio.dart';
import 'package:email_scheduler_flutter/models/user.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:flutter/foundation.dart';
import '../core/dio_client.dart';
import '../core/config.dart';
import '../models/job.dart';
import '../models/job_attachment.dart';
import '../models/smtp_account.dart';

final dioProvider = Provider<Dio>((ref) => DioClient.build());
final apiServiceProvider =
    Provider<ApiService>((ref) => ApiService(ref.read(dioProvider)));

class ApiService {
  final Dio _dio;
  ApiService(this._dio);

  // Web-compatible storage
  String? _getStorageToken() {
    if (kIsWeb) {
      return html.window.localStorage['auth_token'];
    }
    return null;
  }

  Future<List<JobAttachment>> listJobAttachments(int jobId) async {
    final r = await _dio.get('/api/jobs/$jobId/attachments');
    final list = (r.data as List).cast<Map<String, dynamic>>();
    return list.map(JobAttachment.fromJson).toList();
  }

// DELETE /api/jobs/{id}/attachments/{attId}
  Future<void> deleteJobAttachment(int jobId, int attId) async {
    await _dio.delete('/api/jobs/$jobId/attachments/$attId');
  }

  // Download attachment with proper authentication
  Future<void> downloadAttachment(int jobId, int attId, String fileName) async {
    final response = await _dio.get(
      '/api/jobs/$jobId/attachments/$attId/download',
      options: Options(responseType: ResponseType.bytes),
    );

    // For web, create a download link
    final bytes = response.data as List<int>;
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  /// Upload one or more attachments for a job
  Future<void> uploadJobAttachments({
    required int jobId,
    required List<PlatformFile> files,
    void Function(int sent, int total)? onProgress,
  }) async {
    if (files.isEmpty) return;

    final form = FormData();

    for (final f in files) {
      // We prefer readStream so large files don't load fully into memory.
      if (f.readStream == null || f.size == 0) continue;

      final mime = lookupMimeType(f.name) ?? 'application/octet-stream';
      final parts = mime.split('/');
      final mediaType =
          MediaType(parts.first, parts.length > 1 ? parts[1] : 'octet-stream');

      form.files.add(MapEntry(
        'files',
        MultipartFile(
          f.readStream!, // Stream<List<int>>
          f.size, // length
          filename: f.name, // original filename
          contentType: mediaType,
        ),
      ));
    }

    await _dio.post(
      '/api/jobs/$jobId/attachments',
      data: form,
      options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      onSendProgress: onProgress,
    );
  }

  Future<List<Job>> getJobs() async {
    final token = _getStorageToken();
    var url = '${Config.baseUrl}/api/jobs';
    try {
      return await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          if (token != null) "Authorization": "Bearer $token",
        },
      ).then((response) async {
        if (response.statusCode == 200) {
          var jsonValue = json.decode(response.body);
          return (jsonValue as List).map((e) => Job.fromJson(e)).toList();
        } else {
          return [];
        }
      });
    } catch (e) {
      return [];
    }
  }

  Future<List<User>> getUsers({String? search}) async {
    final token = _getStorageToken();
    var url =
        '${Config.baseUrl}/api/users?search=${(search == null || search.isEmpty) ? '' : search}';
    try {
      return await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          if (token != null) "Authorization": "Bearer $token",
        },
      ).then((response) async {
        if (response.statusCode == 200) {
          var jsonValue = json.decode(response.body);
          return (jsonValue['items'] as List)
              .map((e) => User.fromJson(e))
              .toList();
        } else {
          return [];
        }
      });
    } catch (e) {
      return [];
    }
  }

  Future<void> createUser(Map<String, dynamic> userData) async {
    await _dio.post('/api/users', data: userData);
  }

  Future<void> updateUser(String userId, Map<String, dynamic> userData) async {
    await _dio.put('/api/users/$userId', data: userData);
  }

  Future<void> deleteUser(String userId) async {
    await _dio.delete('/api/users/$userId');
  }

  Future<void> toggleUserLockout(String userId, bool lockout) async {
    await _dio.patch('/api/users/$userId/lockout', data: {'lockout': lockout});
  }

  Future<void> resetUserPassword(String userId, String newPassword) async {
    await _dio.patch('/api/users/$userId/password', data: {'password': newPassword});
  }

  Future<void> createJob(Map<String, dynamic> payload) async {
    await _dio.post('/api/jobs', data: payload);
  }

  Future<void> updateJob(int id, Map<String, dynamic> payload) async {
    await _dio.patch('/api/jobs/$id', data: payload);
  }

  Future<void> deleteJob(int id) async {
    await _dio.delete('/api/jobs/$id');
  }

  Future<void> toggleJob(int id, bool enabled) async {
    await _dio.patch('/api/jobs/$id/enabled', data: {'enabled': enabled});
  }

  Future<List<SmtpAccount>> getSmtpAccounts() async {
    final r = await _dio.get('/api/smtp-accounts');
    final list = (r.data as List).map((e) => SmtpAccount.fromJson(e)).toList();
    return list;
  }

  Future<int> createSmtp(SmtpAccount a) async {
    final r =
        await _dio.post('/api/smtp-accounts', data: a.toCreateUpdateJson());
    return r.data['id'] as int;
  }

  Future<void> updateSmtp(int id, SmtpAccount a) async {
    await _dio.patch('/api/smtp-accounts/$id', data: a.toCreateUpdateJson());
  }

  Future<void> deleteSmtp(int id) async {
    await _dio.delete('/api/smtp-accounts/$id');
  }

  Future<List<String>> login(String email, String password) async {
    var url = '${Config.baseUrl}/api/auth/login';
    var model = json.encode({'email': email, 'password': password});
    try {
      final response = await http.post(
        Uri.parse(url),
        body: model,
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        var jsonValue = json.decode(response.body);
        return [
          (jsonValue['token'] ?? '').toString(),
          (jsonValue['userId'] ?? '').toString()
        ];
      } else {
        print('Login failed: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      print('Login error: $e');
      return [];
    }
  }

  Future<String> register(String email, String password) async {
    var url = '${Config.baseUrl}/api/auth/register';
    var model = json.encode({'email': email, 'password': password});
    try {
      final response = await http.post(
        Uri.parse(url),
        body: model,
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        var jsonValue = json.decode(response.body);
        return (jsonValue['token'] ?? '').toString();
      } else {
        return '';
      }
    } catch (e) {
      return '';
    }
  }
}
