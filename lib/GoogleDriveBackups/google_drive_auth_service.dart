
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

class GoogleDriveAuthService {
  // Keep your existing Desktop OAuth Client ID here.
  static const String clientId = '46646363137-h84d119e94osufst97gu5gmpt8bh8a1t.apps.googleusercontent.com';

  static const List<String> scopes = [
    'https://www.googleapis.com/auth/drive.file',
  ];

  static const String _authorizationEndpoint =
      'https://accounts.google.com/o/oauth2/v2/auth';

  static const String _tokenEndpoint =
      'https://oauth2.googleapis.com/token';

  static const String _accessTokenKey = 'google_access_token';
  static const String _refreshTokenKey = 'google_refresh_token';
  static const String _expiryKey = 'google_token_expiry';

  static const String _backupPrefix = 'BillBuddy_';

  final FlutterSecureStorage _storage =
      const FlutterSecureStorage();

  final http.Client _httpClient = http.Client();

  late final _GoogleDriveHttpClient _driveHttpClient =
      _GoogleDriveHttpClient(this);

  // Generate secure random string.
  String _generateRandomString(int length) {
    const characters =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

    final random = Random.secure();

    return List.generate(
      length,
      (_) => characters[random.nextInt(characters.length)],
    ).join();
  }

  // Generate PKCE code challenge.
  String _generateCodeChallenge(String verifier) {
    final bytes = utf8.encode(verifier);
    final digest = sha256.convert(bytes);

    return base64Url.encode(digest.bytes).replaceAll('=', '');
  }

  // Google Login.
  Future<bool> signInWithGoogle() async {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        'This authentication method is for Windows only.',
      );
    }

    HttpServer? server;

    try {
      server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        0,
      );

      final redirectUri = 'http://127.0.0.1:${server.port}';

      final codeVerifier = _generateRandomString(64);
      final codeChallenge = _generateCodeChallenge(codeVerifier);
      final state = _generateRandomString(32);

      final authUri = Uri.parse(_authorizationEndpoint).replace(
        queryParameters: {
          'client_id': clientId,
          'redirect_uri': redirectUri,
          'response_type': 'code',
          'scope': scopes.join(' '),
          'access_type': 'offline',
          'prompt': 'consent',
          'state': state,
          'code_challenge': codeChallenge,
          'code_challenge_method': 'S256',
        },
      );

      final launched = await launchUrl(
        authUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception('Unable to open Google login.');
      }

      final request = await server.first.timeout(
        const Duration(minutes: 5),
      );

      final params = request.uri.queryParameters;

      if (params['state'] != state) {
        request.response.statusCode = HttpStatus.badRequest;
        request.response.write('Invalid authentication request.');
        await request.response.close();

        throw Exception('OAuth state validation failed.');
      }

      final error = params['error'];

      if (error != null) {
        request.response.write(
          'Google login was cancelled or denied. You can close this page.',
        );
        await request.response.close();

        throw Exception('Google authorization failed: $error');
      }

      final authorizationCode = params['code'];

      if (authorizationCode == null) {
        request.response.write(
          'Authorization code not received. You can close this page.',
        );
        await request.response.close();

        throw Exception('Authorization code missing.');
      }

      request.response.headers.contentType = ContentType.html;

      request.response.write(
        '<html><body>'
        '<h2>Google Drive connected successfully!</h2>'
        '<p>You can close this browser and return to BillBuddy.</p>'
        '</body></html>',
      );

      await request.response.close();

      final tokenResponse = await _httpClient.post(
        Uri.parse(_tokenEndpoint),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'client_id': clientId,
          'code': authorizationCode,
          'code_verifier': codeVerifier,
          'redirect_uri': redirectUri,
          'grant_type': 'authorization_code',
        },
      );

      if (tokenResponse.statusCode != 200) {
        throw Exception(
          'Google token request failed: ${tokenResponse.body}',
        );
      }

      final tokenData =
          jsonDecode(tokenResponse.body) as Map<String, dynamic>;

      await _saveTokens(tokenData);

      return true;
    } finally {
      if (server != null) {
        await server.close(force: true);
      }
    }
  }

  // Save Google tokens securely.
  Future<void> _saveTokens(
    Map<String, dynamic> tokenData,
  ) async {
    final accessToken = tokenData['access_token'];

    if (accessToken == null) {
      throw Exception('Access token not received.');
    }

    await _storage.write(
      key: _accessTokenKey,
      value: accessToken.toString(),
    );

    final refreshToken = tokenData['refresh_token'];

    if (refreshToken != null) {
      await _storage.write(
        key: _refreshTokenKey,
        value: refreshToken.toString(),
      );
    }

    final expiresIn =
        (tokenData['expires_in'] as num?)?.toInt() ?? 3600;

    final expiry = DateTime.now()
        .add(Duration(seconds: expiresIn))
        .millisecondsSinceEpoch;

    await _storage.write(
      key: _expiryKey,
      value: expiry.toString(),
    );
  }

  // Get valid access token.
  // Refresh automatically when expired.
  Future<String> getAccessToken() async {
    final accessToken =
        await _storage.read(key: _accessTokenKey);

    final expiryString =
        await _storage.read(key: _expiryKey);

    if (accessToken != null && expiryString != null) {
      final expiry = int.tryParse(expiryString);

      if (expiry != null &&
          DateTime.now().millisecondsSinceEpoch < expiry - 60000) {
        return accessToken;
      }
    }

    return _refreshAccessToken();
  }

  // Refresh expired access token.
  Future<String> _refreshAccessToken() async {
    final refreshToken =
        await _storage.read(key: _refreshTokenKey);

    if (refreshToken == null) {
      throw Exception(
        'Google login expired. Please login again.',
      );
    }

    final response = await _httpClient.post(
      Uri.parse(_tokenEndpoint),
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'client_id': clientId,
        'refresh_token': refreshToken,
        'grant_type': 'refresh_token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Unable to refresh Google login. Please login again.',
      );
    }

    final tokenData =
        jsonDecode(response.body) as Map<String, dynamic>;

    await _saveTokens(tokenData);

    final newAccessToken =
        await _storage.read(key: _accessTokenKey);

    if (newAccessToken == null) {
      throw Exception('New access token not available.');
    }

    return newAccessToken;
  }

  // Create authenticated Google Drive API.
  Future<drive.DriveApi> getDriveApi() async {
    await getAccessToken();

    return drive.DriveApi(_driveHttpClient);
  }

  // Check Google account connection.
  Future<bool> isSignedIn() async {
    final refreshToken =
        await _storage.read(key: _refreshTokenKey);

    return refreshToken != null;
  }

  // Upload a local SQLite backup to Google Drive.
  //
  // Returns the uploaded Google Drive file ID.
  Future<String> uploadBackupFile(String localFilePath) async {
    final localFile = File(localFilePath);

    if (!await localFile.exists()) {
      throw Exception('Backup file does not exist: $localFilePath');
    }

    final fileSize = await localFile.length();

    if (fileSize <= 0) {
      throw Exception('Backup file is empty.');
    }

    final fileName = p.basename(localFilePath);

    if (!fileName.startsWith(_backupPrefix)) {
      throw Exception(
        'Invalid backup filename. It must start with $_backupPrefix',
      );
    }

    // Retry temporary upload failures up to 3 times.
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final api = await getDriveApi();

        final metadata = drive.File()
          ..name = fileName
          ..mimeType = 'application/x-sqlite3';

        final media = drive.Media(
          localFile.openRead(),
          fileSize,
          contentType: 'application/x-sqlite3',
        );

        final uploadedFile = await api.files.create(
          metadata,
          uploadMedia: media,
          $fields: 'id,name,size,createdTime',
        );

        final uploadedId = uploadedFile.id;

        if (uploadedId == null || uploadedId.isEmpty) {
          throw Exception('Google Drive did not return a file ID.');
        }

        // Verify the uploaded file before deleting old backups.
        final verifiedFile = await api.files.get(
          uploadedId,
          $fields: 'id,name,size',
        ) as drive.File;

        final uploadedSize =
            int.tryParse(verifiedFile.size ?? '');

        if (verifiedFile.id != uploadedId ||
            uploadedSize != fileSize) {
          throw Exception(
            'Backup upload verification failed. '
            'The old backups have not been deleted.',
          );
        }

        // Delete older backups only after verification succeeds.
        await deleteBackupsOlderThan30Days(
          api: api,
          keepFileId: uploadedId,
        );

        return uploadedId;
      } catch (e) {
        final errorText = e.toString();

        if (_isStorageFull(errorText)) {
          throw Exception(
            'Google Drive storage is full. '
            'Please free up Drive storage. '
            'Your local backup is safe.',
          );
        }

        if (attempt == 3 || !_isTemporaryError(errorText)) {
          rethrow;
        }

        await Future.delayed(
          Duration(seconds: attempt * 2),
        );
      }
    }

    throw Exception('Google Drive backup upload failed.');
  }

  // Delete backups older than 30 days.
  // The newly uploaded file is always protected.
  Future<void> deleteBackupsOlderThan30Days({
    required drive.DriveApi api,
    required String keepFileId,
  }) async {
    final cutoffDate = DateTime.now().subtract(
      const Duration(days: 30),
    );

    String? pageToken;

    do {
      final result = await api.files.list(
        q: "name contains '$_backupPrefix' and trashed = false",
        pageSize: 1000,
        orderBy: 'createdTime desc',
        pageToken: pageToken,
        $fields: 'files(id,name,size,createdTime),nextPageToken',
      );

      final files = result.files ?? [];

      for (final backup in files) {
        final id = backup.id;
        final name = backup.name ?? '';
        final createdTime = backup.createdTime;

        if (id == null ||
            id == keepFileId ||
            !name.startsWith(_backupPrefix) ||
            createdTime == null) {
          continue;
        }

        if (createdTime.isBefore(cutoffDate)) {
          await api.files.delete(id);
        }
      }

      pageToken = result.nextPageToken;
    } while (pageToken != null);
  }

  bool _isStorageFull(String error) {
    final value = error.toLowerCase();

    return value.contains('storagequotaexceeded') ||
        value.contains('storage quota') ||
        value.contains('insufficientstorage');
  }

  bool _isTemporaryError(String error) {
    final value = error.toLowerCase();

    return value.contains('socketexception') ||
        value.contains('timeoutexception') ||
        value.contains('429') ||
        value.contains('500') ||
        value.contains('502') ||
        value.contains('503') ||
        value.contains('504') ||
        value.contains('ratelimitexceeded') ||
        value.contains('backenderror');
  }

  // Clear saved Google login.
  Future<void> signOut() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _expiryKey);
  }

  void dispose() {
    _httpClient.close();
    _driveHttpClient.close();
  }
}

// HTTP client that automatically attaches Google access token.
class _GoogleDriveHttpClient extends http.BaseClient {
  final GoogleDriveAuthService authService;

  final http.Client _innerClient = http.Client();

  _GoogleDriveHttpClient(this.authService);

  @override
  Future<http.StreamedResponse> send(
    http.BaseRequest request,
  ) async {
    final accessToken = await authService.getAccessToken();

    request.headers['Authorization'] = 'Bearer $accessToken';

    return _innerClient.send(request);
  }

  @override
  void close() {
    _innerClient.close();
  }
}
