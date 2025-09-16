import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:email_scheduler_flutter/models/user.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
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
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<List<JobAttachment>> listJobAttachments(int jobId) async {
    final r = await _dio.get('/api/jobs/$jobId/attachments');
    final list = (r.data as List).cast<Map<String, dynamic>>();
    return list.map(JobAttachment.fromJson).toList();
  }

// DELETE /api/jobs/{id}/attachments/{attId}
  Future<void> deleteJobAttachment(int jobId, int attId) async {
    await _dio.delete('/api/jobs/$jobId/attachments/$attId');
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
    final token = await _storage.read(key: 'auth_token');
    var url = '${Config.baseUrl}/api/jobs';
    try {
      return await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Authorization": "Bearer $token",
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
    final token = await _storage.read(key: 'auth_token');
    var url =
        '${Config.baseUrl}/api/Users?search=${(search == null || search.isEmpty) ? '' : search}';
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
    var url =
        '${Config.baseUrl}/api/auth/login?t=${DateTime.now().millisecondsSinceEpoch}';
    var model = json.encode({'email': email, 'password': password});
    try {
      final response = await http.post(
        Uri.parse(url),
        body: model,
        headers: {
          "Content-Type": "application/json",
          "Cache-Control": "no-cache, no-store, must-revalidate",
          "Pragma": "no-cache",
          "Expires": "0",
        },
      );

      if (response.statusCode == 200) {
        var jsonValue = json.decode(response.body);
        return [
          (jsonValue['token'] ?? '').toString(),
          (jsonValue['userId'] ?? '').toString()
        ];
      } else {
        // Log the error response for debugging
        print('Login failed with status: ${response.statusCode}');
        print('Response body: ${response.body}');
        return [];
      }
    } catch (e) {
      print('Login error: $e');
      return [];
    }
  }

  Future<String> register(String email, String password) async {
    var url =
        '${Config.baseUrl}/api/auth/register?t=${DateTime.now().millisecondsSinceEpoch}';
    var model = json.encode({'email': email, 'password': password});

    // Debug logging
    print('Registration request:');
    print('URL: $url');
    print('Body: $model');
    print('Email: $email');
    print('Password length: ${password.length}');

    try {
      final response = await http.post(
        Uri.parse(url),
        body: model,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "Cache-Control": "no-cache, no-store, must-revalidate",
          "Pragma": "no-cache",
          "Expires": "0",
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response headers: ${response.headers}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        var jsonValue = json.decode(response.body);
        return (jsonValue['token'] ?? '').toString();
      } else {
        // Log the error response for debugging
        print('Registration failed with status: ${response.statusCode}');
        print('Response body: ${response.body}');
        return '';
      }
    } catch (e) {
      print('Registration error: $e');
      return '';
    }
  }
}
