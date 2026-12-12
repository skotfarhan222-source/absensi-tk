
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class ApiService {
  // ==========================================
  // TOKEN
  // ==========================================

  Future<String?> get token async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('token');

    if (savedToken == null || savedToken.trim().isEmpty) {
      return null;
    }

    return savedToken.trim();
  }

  // ==========================================
  // MENGAMBIL DATA USER
  // ==========================================

  Future<Map<String, dynamic>> getStoredUser() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUser = prefs.getString('user');

    if (savedUser == null || savedUser.isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(savedUser);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      return {};
    } catch (e) {
      print('ERROR MEMBACA USER: $e');
      return {};
    }
  }

  // ==========================================
  // MEMBANGUN URL API
  // ==========================================

  Uri _buildUrl(String path) {
    final cleanPath =
        path.startsWith('/') ? path.substring(1) : path;

    final baseUrl = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(
            0,
            ApiConfig.baseUrl.length - 1,
          )
        : ApiConfig.baseUrl;

    return Uri.parse('$baseUrl/$cleanPath');
  }

  // ==========================================
  // HEADER REQUEST
  // ==========================================

  Future<Map<String, String>> _headers({
    bool withToken = true,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (withToken) {
      final savedToken = await token;

      if (savedToken != null && savedToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $savedToken';
      }
    }

    return headers;
  }

  // ==========================================
  // MEMERIKSA TOKEN
  // ==========================================

  Future<bool> hasToken() async {
    final savedToken = await token;

    return savedToken != null && savedToken.isNotEmpty;
  }

  // ==========================================
  // MEMERIKSA STATUS LOGIN
  // ==========================================

  Future<bool> isLoggedIn() async {
    return await hasToken();
  }

  // ==========================================
  // MEMBACA RESPONSE JSON
  // ==========================================

  Map<String, dynamic> _decodeResponse(
    http.Response response,
  ) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      return {
        'success': false,
        'message': 'Format respons server tidak valid.',
      };
    } catch (e) {
      print('JSON RESPONSE ERROR: $e');
      print('RESPONSE BODY: ${response.body}');

      return {
        'success': false,
        'message': 'Server mengirim respons yang tidak valid.',
      };
    }
  }

  // ==========================================
  // REQUEST API JSON
  // GET, POST, PUT, DELETE
  // ==========================================

  Future<Map<String, dynamic>> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    try {
      final uri = _buildUrl(path);
      final requestMethod = method.toUpperCase();

      final savedToken = await token;
      final headers = await _headers();

      print('========== API REQUEST ==========');
      print('URL: $uri');
      print('METHOD: $requestMethod');

      print(
        'TOKEN TERSIMPAN: '
        '${savedToken != null && savedToken.isNotEmpty}',
      );

      print(
        'HEADER AUTH TERKIRIM: '
        '${headers.containsKey('Authorization')}',
      );

      // Request yang membutuhkan autentikasi
      // tidak boleh dikirim tanpa token.
      if (savedToken == null || savedToken.isEmpty) {
        return {
          'success': false,
          'message': 'Token lokal tidak ditemukan. Silakan login ulang.',
        };
      }

      late http.Response response;

      switch (requestMethod) {
        case 'GET':
          response = await http.get(
            uri,
            headers: headers,
          );
          break;

        case 'POST':
          response = await http.post(
            uri,
            headers: headers,
            body: jsonEncode(body ?? {}),
          );
          break;

        case 'PUT':
          response = await http.put(
            uri,
            headers: headers,
            body: jsonEncode(body ?? {}),
          );
          break;

        case 'DELETE':
          response = await http.delete(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          );
          break;

        default:
          return {
            'success': false,
            'message': 'Metode request tidak didukung.',
          };
      }

      print('HTTP STATUS: ${response.statusCode}');
      print('========== API RESPONSE ==========');

      final result = _decodeResponse(response);

      print('API SUCCESS: ${result['success']}');
      print('API MESSAGE: ${result['message']}');

      result['http_status'] = response.statusCode;

      if (response.statusCode == 401) {
        print('TOKEN DITOLAK SERVER');

        result['success'] = false;
        result['message'] =
            result['message'] ??
            'Sesi login berakhir. Silakan login kembali.';
      }

      return result;
    } catch (e) {
      print('API REQUEST ERROR: $e');

      return {
        'success': false,
        'message': 'Gagal menghubungi server: $e',
      };
    }
  }

  // ==========================================
  // UPLOAD FILE
  // ==========================================

  Future<Map<String, dynamic>> uploadFile({
    required String path,
    required String fileField,
    required List<int> fileBytes,
    required String fileName,
    Map<String, String>? fields,
  }) async {
    try {
      final uri = _buildUrl(path);
      final savedToken = await token;

      print('========== API UPLOAD ==========');
      print('URL: $uri');

      print(
        'TOKEN TERSIMPAN: '
        '${savedToken != null && savedToken.isNotEmpty}',
      );

      if (savedToken == null || savedToken.isEmpty) {
        return {
          'success': false,
          'message': 'Token tidak ditemukan. Silakan login ulang.',
        };
      }

      final multipartRequest = http.MultipartRequest(
        'POST',
        uri,
      );

      multipartRequest.headers.addAll({
        'Authorization': 'Bearer $savedToken',
        'Accept': 'application/json',
      });

      if (fields != null) {
        multipartRequest.fields.addAll(fields);
      }

      multipartRequest.files.add(
        http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: fileName,
        ),
      );

      final streamedResponse = await multipartRequest.send();

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      print('UPLOAD STATUS: ${response.statusCode}');

      final result = _decodeResponse(response);

      result['http_status'] = response.statusCode;

      print('UPLOAD SUCCESS: ${result['success']}');
      print('UPLOAD MESSAGE: ${result['message']}');

      return result;
    } catch (e) {
      print('UPLOAD ERROR: $e');

      return {
        'success': false,
        'message': 'Upload gagal: $e',
      };
    }
  }

  // ==========================================
  // LOGIN
  // ==========================================

  Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      print('========== LOGIN ==========');
      print('EMAIL: ${email.trim()}');

      final response = await http.post(
        Uri.parse(ApiConfig.login),
        headers: await _headers(withToken: false),
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
        }),
      );

      print('LOGIN HTTP STATUS: ${response.statusCode}');

      final decoded = _decodeResponse(response);

      print('LOGIN SUCCESS: ${decoded['success']}');

      if (response.statusCode != 200 ||
          decoded['success'] != true) {
        print('LOGIN GAGAL: ${decoded['message']}');

        return {
          ...decoded,
          'success': false,
        };
      }

      // Mengambil token dari respons server.
      final receivedToken = decoded['token'];

      if (receivedToken is! String ||
          receivedToken.trim().isEmpty) {
        return {
          'success': false,
          'message': 'Login berhasil tetapi token tidak diterima.',
        };
      }

      // Data user berasal dari key data pada API login.
      final receivedUser = decoded['data'];

      if (receivedUser is! Map) {
        return {
          'success': false,
          'message': 'Data pengguna tidak diterima dari server.',
        };
      }

      final prefs = await SharedPreferences.getInstance();

      // Simpan token.
      await prefs.setString(
        'token',
        receivedToken.trim(),
      );

      // Simpan data pengguna.
      await prefs.setString(
        'user',
        jsonEncode(
          Map<String, dynamic>.from(receivedUser),
        ),
      );

      // Verifikasi token tersimpan.
      final savedToken = prefs.getString('token');

      final savedUser = prefs.getString('user');

      print(
        'TOKEN BERHASIL DISIMPAN: '
        '${savedToken != null && savedToken.isNotEmpty}',
      );

      print(
        'USER BERHASIL DISIMPAN: '
        '${savedUser != null && savedUser.isNotEmpty}',
      );

      if (savedToken == null || savedToken.isEmpty) {
        return {
          'success': false,
          'message': 'Token gagal disimpan ke perangkat.',
        };
      }

      print('LOGIN BERHASIL');

      return {
        ...decoded,
        'success': true,
        'token': savedToken,
        'data': Map<String, dynamic>.from(receivedUser),
      };
    } catch (e) {
      print('LOGIN ERROR: $e');

      return {
        'success': false,
        'message': 'Server tidak dapat dihubungi: $e',
      };
    }
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> logout() async {
    try {
      final savedToken = await token;

      if (savedToken != null && savedToken.isNotEmpty) {
        final response = await http.post(
          _buildUrl('api/auth/logout.php'),
          headers: {
            'Authorization': 'Bearer $savedToken',
            'Accept': 'application/json',
          },
        );

        print('LOGOUT HTTP STATUS: ${response.statusCode}');
      }
    } catch (e) {
      print('LOGOUT ERROR: $e');
    } finally {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('token');
      await prefs.remove('user');

      print('TOKEN DAN USER LOKAL DIHAPUS');
    }
  }
}
