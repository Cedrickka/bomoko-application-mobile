import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bomoko_mobile/src/config/environment.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/utils/bomoko_text_encoding.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepository {
  static const _tokensStorageKey = 'bomoko.auth.tokens';
  static const Duration _delai = Duration(seconds: 60);
  static const Duration _uploadRequestTimeout = Duration(minutes: 20);
  static const int maxSongFileSizeBytes = 250 * 1024 * 1024;
  static const Map<String, List<String>> songFileExtensions = {
    'audio': ['mp3', 'wav', 'm4a', 'aac', 'ogg'],
    'sheet': ['pdf'],
    'lyrics': ['pdf', 'txt', 'doc', 'docx'],
  };
  String _apiBaseUrl = EnvironmentConfig.apiBaseUrl;
  Future<bool>? _refreshInFlight;

  String get currentApiBaseUrl => _apiBaseUrl;

  Future<void> initialize() async {
    _apiBaseUrl = _normalizeApiBaseUrl(EnvironmentConfig.apiBaseUrl);
    // Efface l'adresse d'essai qu'une ancienne version a pu garder.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bomoko.api.base_url');
  }

  Uri _uri(String path, {Map<String, String>? queryParameters}) {
    final base = Uri.parse(_apiBaseUrl);
    final resolved = base.resolve(path);

    if (queryParameters == null || queryParameters.isEmpty) {
      return resolved;
    }

    return resolved.replace(queryParameters: queryParameters);
  }

  Future<AuthTokens> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _send(() {
      return http.post(
        _uri('auth/login'),
        headers: _publicHeaders(json: true),
        body: jsonEncode({'identifier': identifier, 'password': password}),
      );
    });

    final tokens = _readAuthTokens(response);
    if (tokens.accessToken.trim().isNotEmpty) {
      await _saveTokens(tokens);
    }

    return tokens;
  }

  Future<AuthTokens> register(RegisterPayload payload) async {
    final response = await _send(() {
      return http.post(
        _uri('auth/register'),
        headers: _publicHeaders(json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    final tokens = _readAuthTokens(response);
    await _saveTokens(tokens);
    return tokens;
  }

  Future<AdminTaxonomyDto> getPublicTaxonomies() async {
    final response = await _send(() {
      return http.get(_uri('settings/taxonomies'), headers: _publicHeaders());
    });

    _throwIfError(response);
    return AdminTaxonomyDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_delai);
    } on TimeoutException {
      throw Exception(_networkHelpMessage());
    } on SocketException {
      throw Exception(_networkHelpMessage());
    } on http.ClientException {
      throw Exception(_networkHelpMessage());
    }
  }

  Map<String, String> _publicHeaders({bool json = false}) {
    final headers = <String, String>{};
    if (json) {
      headers['Content-Type'] = 'application/json';
    }

    return headers;
  }

  Map<String, String> _authorizedHeaders(
    String accessToken, {
    bool json = false,
  }) {
    final headers = _publicHeaders(json: json);
    headers['Authorization'] = 'Bearer $accessToken';

    return headers;
  }

  void _applyAuthorizedHeaders(
    Map<String, String> headers,
    String accessToken,
  ) {
    headers.addAll(_authorizedHeaders(accessToken));
  }

  String _networkHelpMessage() =>
      'Connexion impossible. Vérifiez votre réseau Internet, puis réessayez.';

  Future<ForgotPasswordResponseDto> forgotPassword(String identifier) async {
    final response = await _send(() {
      return http.post(
        _uri('auth/forgot-password'),
        headers: _publicHeaders(json: true),
        body: jsonEncode({'identifier': identifier}),
      );
    });

    _throwIfError(response);
    return ForgotPasswordResponseDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> resetPassword(ResetPasswordPayload payload) async {
    final response = await _send(() {
      return http.post(
        _uri('auth/reset-password'),
        headers: _publicHeaders(json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  /// Sends a short-lived confirmation code to the authenticated member before
  /// a password can be changed. The current password is required by the API.
  Future<ForgotPasswordResponseDto> requestChangePasswordCode(
    String currentPassword,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('auth/change-password/request-code'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({'currentPassword': currentPassword}),
      );
    });

    _throwIfError(response);
    return ForgotPasswordResponseDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> confirmChangePassword({
    required String currentPassword,
    required String code,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('auth/change-password/confirm'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({
          'currentPassword': currentPassword,
          'code': code,
          'newPassword': newPassword,
          'confirmPassword': confirmPassword,
        }),
      );
    });

    _throwIfError(response);
  }

  Future<ProfileDto> getProfile() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('me/profile'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    return _decodeProfile(response);
  }

  Future<ProfileDto> updateProfile(UpdateProfilePayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('me/profile'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    return _decodeProfile(response);
  }

  Future<ProfileDto> uploadProfilePhoto(File file) async {
    final response = await _authorizedRequest((accessToken) async {
      final request = http.MultipartRequest('POST', _uri('me/profile/photo'))
        ..headers.addAll(_authorizedHeaders(accessToken))
        ..files.add(
          await http.MultipartFile.fromPath(
            'file',
            file.path,
            contentType: _guessImageMediaType(file.path),
          ),
        );

      return http.Response.fromStream(await request.send());
    });

    return _decodeProfile(response);
  }

  Future<MemberSpaceDto> getMemberSpace() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('me/space'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return MemberSpaceDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<ProfileDto> requestAccountDeletion(String reason) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('me/profile/deletion-request'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({'reason': reason}),
      );
    });

    return _decodeProfile(response);
  }

  /// Lecture d'une adresse de l'API ; avec le compte s'il y en a un.
  Future<dynamic> lire(String chemin, {Map<String, String>? parametres}) async {
    final uri = _uri(chemin, queryParameters: parametres);
    final compte = await getStoredTokens() != null;
    final reponse = compte
        ? await _authorizedRequest(
            (jeton) => http.get(uri, headers: _authorizedHeaders(jeton)),
          )
        : await _send(() => http.get(uri, headers: _publicHeaders()));
    _throwIfError(reponse);
    return BomokoTextEncoding.decodeJson(reponse.body);
  }

  /// Envoi vers l'API avec le compte du membre (POST, PUT ou DELETE).
  Future<dynamic> envoyer(
    String methode,
    String chemin, [
    Object? corps,
  ]) async {
    final uri = _uri(chemin);
    final reponse = await _authorizedRequest((jeton) {
      final entetes = _authorizedHeaders(jeton, json: true);
      final texte = corps == null ? null : jsonEncode(corps);
      return switch (methode) {
        'PUT' => http.put(uri, headers: entetes, body: texte),
        'DELETE' => http.delete(uri, headers: entetes, body: texte),
        _ => http.post(uri, headers: entetes, body: texte),
      };
    });
    return reponse.body.trim().isEmpty
        ? null
        : BomokoTextEncoding.decodeJson(reponse.body);
  }

  Future<List<MemberDirectoryDto>> searchMembers({
    String search = '',
    String parish = '',
    String choirName = '',
    String choirRole = '',
    String competency = '',
    String instrument = '',
  }) async {
    final query = <String, String>{};
    void add(String key, String value) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        query[key] = trimmed;
      }
    }

    add('search', search);
    add('parish', parish);
    add('choirName', choirName);
    add('choirRole', choirRole);
    add('competency', competency);
    add('instrument', instrument);

    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('members/directory', queryParameters: query),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map(
          (item) => MemberDirectoryDto.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<List<UserRolesDto>> getAdminUsers({
    String search = '',
    String parish = '',
    String choirName = '',
    String choirRole = '',
    String accountStatus = '',
    bool onlyIncomplete = false,
    bool onlyInactive = false,
  }) async {
    final query = <String, String>{};
    void add(String key, String value) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        query[key] = trimmed;
      }
    }

    add('search', search);
    add('parish', parish);
    add('choirName', choirName);
    add('choirRole', choirRole);
    add('accountStatus', accountStatus);
    if (onlyIncomplete) {
      query['onlyIncomplete'] = 'true';
    }
    if (onlyInactive) {
      query['onlyInactive'] = 'true';
    }

    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('admin/users', queryParameters: query),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map(
          (item) =>
              UserRolesDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<AdminPlatformOverviewDto> getAdminPlatformOverview() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('admin/platform/overview'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return AdminPlatformOverviewDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserRolesDto> createAdminUser(CreateUserAccountPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('admin/users'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return UserRolesDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserRolesDto> updateAdminUserAccount(
    String userId,
    UpdateUserAccountPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('admin/users/$userId'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return UserRolesDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserRolesDto> updateAdminUserAccountStatus(
    String userId, {
    required String accountStatus,
    String reason = '',
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('admin/users/$userId/account-status'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({'accountStatus': accountStatus, 'reason': reason}),
      );
    });

    _throwIfError(response);
    return UserRolesDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserRolesDto> updateAdminUserRoles(
    String userId,
    List<String> roles,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('admin/users/$userId/roles'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({'roles': roles}),
      );
    });

    _throwIfError(response);
    return UserRolesDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserRolesDto> updateAdminUserAccess(
    String userId,
    UpdateUserAccessPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('admin/users/$userId/access'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return UserRolesDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserRolesDto> resetAdminUserAccess(String userId) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('admin/users/$userId/access/reset'),
        headers: _authorizedHeaders(accessToken, json: true),
      );
    });

    _throwIfError(response);
    return UserRolesDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserRolesDto> updateAdminUserSuspension(
    String userId, {
    required bool isSuspended,
    int? durationDays,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('admin/users/$userId/suspension'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({
          'isSuspended': isSuspended,
          'durationDays': durationDays,
        }),
      );
    });

    _throwIfError(response);
    return UserRolesDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> resetAdminUserPassword(String userId, String newPassword) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('admin/users/$userId/reset-password'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({'newPassword': newPassword}),
      );
    });

    _throwIfError(response);
  }

  Future<void> deleteAdminUser(String userId) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('admin/users/$userId'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
  }

  Future<List<UserConnectionLogDto>> getAdminUserConnectionLogs(
    String userId, {
    int take = 20,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri(
          'admin/users/$userId/connection-logs',
          queryParameters: {'take': '$take'},
        ),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map(
          (item) => UserConnectionLogDto.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<AdminTaxonomyDto> getTaxonomies() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('settings/taxonomies'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return AdminTaxonomyDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<AdminSettingsExportDto> getAdminSettingsExport() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('admin/settings/export'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return AdminSettingsExportDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<AdminSettingsImportPreviewDto> previewAdminSettingsImport(
    ImportAdminSettingsPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('admin/settings/import/preview'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return AdminSettingsImportPreviewDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<AdminTaxonomyDto> importAdminSettings(
    ImportAdminSettingsPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('admin/settings/import'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return AdminTaxonomyDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<AdminSettingsImportHistoryDto>> getAdminSettingsImportHistory({
    int take = 20,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('admin/settings/imports', queryParameters: {'take': '$take'}),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    final payload =
        (BomokoTextEncoding.decodeJson(response.body) as List<dynamic>)
            .map(
              (item) => AdminSettingsImportHistoryDto.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList();

    return payload;
  }

  Future<SongListDto> getSongs({
    String? query,
    String? liturgicalSeason,
    String? songType,
    String? level,
    String? author,
    String? context,
    DateTime? createdFrom,
    DateTime? createdTo,
    String? sort,
    bool favoritesOnly = false,
    bool featuredOnly = false,
    bool duplicatesOnly = false,
  }) async {
    final queryParameters = <String, String>{};

    final normalizedQuery = query?.trim() ?? '';
    final normalizedSeason = liturgicalSeason?.trim() ?? '';
    final normalizedSongType = songType?.trim() ?? '';
    final normalizedLevel = level?.trim() ?? '';
    final normalizedAuthor = author?.trim() ?? '';
    final normalizedContext = context?.trim() ?? '';

    if (normalizedQuery.isNotEmpty) {
      queryParameters['query'] = normalizedQuery;
    }

    if (normalizedSeason.isNotEmpty) {
      queryParameters['liturgicalSeason'] = normalizedSeason;
    }

    if (normalizedSongType.isNotEmpty) {
      queryParameters['songType'] = normalizedSongType;
    }

    if (normalizedLevel.isNotEmpty) {
      queryParameters['level'] = normalizedLevel;
    }

    if (normalizedAuthor.isNotEmpty) {
      queryParameters['author'] = normalizedAuthor;
    }

    if (normalizedContext.isNotEmpty) {
      queryParameters['context'] = normalizedContext;
    }

    if (createdFrom != null) {
      queryParameters['createdFrom'] = createdFrom
          .toIso8601String()
          .split('T')
          .first;
    }

    if (createdTo != null) {
      queryParameters['createdTo'] = createdTo
          .toIso8601String()
          .split('T')
          .first;
    }

    if ((sort ?? '').trim().isNotEmpty) {
      queryParameters['sort'] = sort!.trim();
    }

    if (favoritesOnly) {
      queryParameters['favoritesOnly'] = 'true';
    }

    if (featuredOnly) {
      queryParameters['featuredOnly'] = 'true';
    }

    if (duplicatesOnly) {
      queryParameters['duplicatesOnly'] = 'true';
    }

    final uri = _uri(
      'songs',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final storedTokens = await getStoredTokens();
    final response = storedTokens == null
        ? await _send(() => http.get(uri, headers: _publicHeaders()))
        : await _authorizedRequest(
            (accessToken) =>
                http.get(uri, headers: _authorizedHeaders(accessToken)),
          );

    _throwIfError(response);
    final payload =
        BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>;
    return SongListDto.fromJson(payload);
  }

  Future<SongDto> createSong(CreateSongPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('songs'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return SongDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SongDto> reviewSongLiturgicalCompatibility(
    String id,
    ReviewSongLiturgicalCompatibilityPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('songs/$id/liturgical-review'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return SongDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SongDto> archiveSong(String id) async {
    final response = await _authorizedRequest(
      (accessToken) => http.put(
        _uri('songs/$id/archive'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: '{}',
      ),
    );
    _throwIfError(response);
    return SongDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> deleteSong(String id) async {
    final response = await _authorizedRequest(
      (accessToken) => http.delete(
        _uri('songs/$id'),
        headers: _authorizedHeaders(accessToken),
      ),
    );
    _throwIfError(response);
  }

  Future<SongDto> removeSongFile(
    String songId, {
    required String kind,
    String? url,
  }) async {
    final query = <String, String>{};
    if (url != null && url.trim().isNotEmpty) {
      query['url'] = url.trim();
    }
    final response = await _authorizedRequest(
      (accessToken) => http.delete(
        _uri(
          'songs/$songId/files/$kind',
          queryParameters: query.isEmpty ? null : query,
        ),
        headers: _authorizedHeaders(accessToken),
      ),
    );
    _throwIfError(response);
    return SongDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SongDto> uploadSongFile(
    String songId, {
    required String kind,
    required String fileName,
    List<int>? bytes,
    String? filePath,
  }) async {
    final normalizedKind = kind.trim().toLowerCase();
    final allowedExtensions = songFileExtensions[normalizedKind];
    if (allowedExtensions == null) {
      throw Exception('Type de fichier de chant inconnu.');
    }
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    if (!allowedExtensions.contains(extension)) {
      throw Exception(
        'Le fichier « $fileName » doit être au format ${allowedExtensions.map((item) => item.toUpperCase()).join(', ')}.',
      );
    }
    final usablePath = filePath?.trim() ?? '';
    final size = usablePath.isNotEmpty && await File(usablePath).exists()
        ? await File(usablePath).length()
        : bytes?.length ?? 0;
    if (size == 0) {
      throw Exception('Le fichier « $fileName » est vide ou inaccessible.');
    }
    if (size > maxSongFileSizeBytes) {
      throw Exception(
        'Le fichier « $fileName » dépasse la limite autorisée de 250 Mo.',
      );
    }

    final tokens = await getStoredTokens();
    if (tokens == null) {
      throw Exception('Session expirée. Veuillez vous reconnecter.');
    }

    var response = await _sendSongMultipartRequest(
      songId: songId,
      kind: kind,
      accessToken: tokens.accessToken,
      bytes: bytes,
      filePath: usablePath,
      fileName: fileName,
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      final refreshed = await _tryRefresh(tokens);
      if (!refreshed) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      final latest = await getStoredTokens();
      if (latest == null) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      response = await _sendSongMultipartRequest(
        songId: songId,
        kind: kind,
        accessToken: latest.accessToken,
        bytes: bytes,
        filePath: usablePath,
        fileName: fileName,
      );
    }

    _throwIfError(response);
    return SongDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SongListDto> getSuggestedSongs({
    String? date,
    String? liturgicalSeason,
    String? contextType,
    String? sectionKey,
    String? query,
  }) async {
    final queryParameters = <String, String>{};
    date ??= '';
    liturgicalSeason ??= '';
    contextType ??= '';
    sectionKey ??= '';
    query ??= '';

    if (date.trim().isNotEmpty) {
      queryParameters['date'] = date.trim();
    }

    if (liturgicalSeason.trim().isNotEmpty) {
      queryParameters['liturgicalSeason'] = liturgicalSeason.trim();
    }

    if (contextType.trim().isNotEmpty) {
      queryParameters['contextType'] = contextType.trim();
    }

    if (sectionKey.trim().isNotEmpty) {
      queryParameters['sectionKey'] = sectionKey.trim();
    }

    if (query.trim().isNotEmpty) {
      queryParameters['query'] = query.trim();
    }

    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri(
          'mass-programs/suggestions',
          queryParameters: queryParameters.isEmpty ? null : queryParameters,
        ),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    final payload =
        BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>;
    return SongListDto.fromJson(payload);
  }

  Future<SongRecommendationListDto> getRecommendations({
    String? date,
    String? language,
    String? liturgicalSeason,
    String? contextType,
    String? celebrationType,
    String? sectionKey,
    String? difficulty,
    String? author,
    bool favoritesOnly = false,
    bool sortByPopularity = false,
    String? query,
  }) async {
    final queryParameters = <String, String>{};
    date ??= '';
    language ??= '';
    liturgicalSeason ??= '';
    contextType ??= '';
    celebrationType ??= '';
    sectionKey ??= '';
    difficulty ??= '';
    author ??= '';
    query ??= '';

    if (date.trim().isNotEmpty) {
      queryParameters['date'] = date.trim();
    }

    if (language.trim().isNotEmpty) {
      queryParameters['language'] = language.trim();
    }

    if (liturgicalSeason.trim().isNotEmpty) {
      queryParameters['temps'] = liturgicalSeason.trim();
    }

    if (contextType.trim().isNotEmpty) {
      queryParameters['contexte'] = contextType.trim();
    }

    if (celebrationType.trim().isNotEmpty) {
      queryParameters['typeCelebration'] = celebrationType.trim();
    }

    if (sectionKey.trim().isNotEmpty) {
      queryParameters['partie'] = sectionKey.trim();
    }

    if (difficulty.trim().isNotEmpty) {
      queryParameters['difficulty'] = difficulty.trim();
    }

    if (author.trim().isNotEmpty) {
      queryParameters['author'] = author.trim();
    }

    if (favoritesOnly) {
      queryParameters['favoritesOnly'] = 'true';
    }

    if (sortByPopularity) {
      queryParameters['sortByPopularity'] = 'true';
    }

    if (query.trim().isNotEmpty) {
      queryParameters['query'] = query.trim();
    }

    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri(
          'liturgie/recommendations',
          queryParameters: queryParameters.isEmpty ? null : queryParameters,
        ),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return SongRecommendationListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<LiturgicalStructureDto> getLiturgicalStructure({
    String? date,
    String? liturgicalSeason,
    String? contextType,
    String? celebrationType,
    String? rite,
  }) async {
    final queryParameters = <String, String>{};
    date ??= '';
    liturgicalSeason ??= '';
    contextType ??= '';
    celebrationType ??= '';
    rite ??= '';

    if (date.trim().isNotEmpty) {
      queryParameters['date'] = date.trim();
    }

    if (liturgicalSeason.trim().isNotEmpty) {
      queryParameters['temps'] = liturgicalSeason.trim();
    }

    if (contextType.trim().isNotEmpty) {
      queryParameters['contexte'] = contextType.trim();
    }

    if (celebrationType.trim().isNotEmpty) {
      queryParameters['typeCelebration'] = celebrationType.trim();
    }

    if (rite.trim().isNotEmpty) {
      queryParameters['rite'] = rite.trim();
    }

    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri(
          'liturgie/structure',
          queryParameters: queryParameters.isEmpty ? null : queryParameters,
        ),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return LiturgicalStructureDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<LiturgicalCalendarDayDto> getLiturgicalDay(
    String date, {
    String language = 'Français',
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri(
          'liturgical-calendar/day',
          queryParameters: {'date': date, 'language': language},
        ),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return LiturgicalCalendarDayDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<LiturgicalCalendarDayDto> upsertLiturgicalDay(
    String date,
    UpsertLiturgicalCalendarDayPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('liturgical-calendar/day/$date'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return LiturgicalCalendarDayDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<LiturgicalCalendarImportResultDto> importLiturgicalCalendarExcel({
    required List<int> bytes,
    required String fileName,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return _sendLiturgicalCalendarImportRequest(
        accessToken: accessToken,
        bytes: bytes,
        fileName: fileName,
      );
    });

    _throwIfError(response);
    return LiturgicalCalendarImportResultDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<int>> downloadLiturgicalCalendarImportTemplate() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('liturgical-calendar/import-template'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<SocialAidRequestListDto> getSocialAidRequests({
    String? status,
    bool mineOnly = false,
  }) async {
    final queryParameters = <String, String>{'mineOnly': mineOnly.toString()};
    status ??= '';

    if (status.trim().isNotEmpty) {
      queryParameters['status'] = status.trim();
    }

    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('social-aid/requests', queryParameters: queryParameters),
        headers: _authorizedHeaders(accessToken),
      );
    });

    return SocialAidRequestListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SocialAidRequestDto> getSocialAidRequest(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('social-aid/requests/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    return SocialAidRequestDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SocialAidRequestDto> createSocialAidRequest(
    CreateSocialAidRequestPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('social-aid/requests'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    return SocialAidRequestDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SocialAidRequestDto> updateSocialAidStatus(
    String id,
    UpdateSocialAidStatusPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('social-aid/requests/$id/status'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    return SocialAidRequestDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SocialAidRequestDto> openExceptionalContribution(
    String id,
    OpenExceptionalContributionPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('social-aid/requests/$id/exceptional-contribution'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    return SocialAidRequestDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SocialAidRequestDto> uploadSocialAidAttachment(
    String id, {
    required List<int> bytes,
    required String fileName,
  }) async {
    final tokens = await getStoredTokens();
    if (tokens == null) {
      throw Exception('Session expirée. Veuillez vous reconnecter.');
    }

    var response = await _sendSocialAidMultipartRequest(
      id: id,
      accessToken: tokens.accessToken,
      bytes: bytes,
      fileName: fileName,
    );

    if (response.statusCode == 401) {
      final refreshed = await _tryRefresh(tokens);
      if (!refreshed) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      final latest = await getStoredTokens();
      if (latest == null) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      response = await _sendSocialAidMultipartRequest(
        id: id,
        accessToken: latest.accessToken,
        bytes: bytes,
        fileName: fileName,
      );
    }

    _throwIfError(response);
    return SocialAidRequestDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<CommunityOverviewDto> getCommunityOverview() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('community/overview'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return CommunityOverviewDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<CommunityItemDto>> getCommunityItems(String module) async =>
      ((await lire('community/$module') as List<dynamic>?) ?? [])
          .map(
            (item) => CommunityItemDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();

  Future<List<PollDto>> getPolls() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('community/polls'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map((item) => PollDto.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> createTraining(UpsertTrainingPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('training'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<void> updateTraining(String id, UpsertTrainingPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('training/$id'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<void> updateTrainingPublication(
    String id,
    UpdateTrainingPublicationPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('training/$id/publication'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<void> deleteTraining(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('training/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
  }

  Future<void> enrollTraining(String id, {int progressPercent = 0}) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('training/$id/enroll'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
  }

  Future<Map<String, dynamic>> initiateTrainingPayment(
    String id, {
    required String method,
    required String phoneNumber,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('training/$id/payment'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({
          'method': method,
          'phoneNumber': phoneNumber,
          'returnUrl': '',
        }),
      );
    });
    _throwIfError(response);
    return Map<String, dynamic>.from(
      BomokoTextEncoding.decodeJson(response.body) as Map,
    );
  }

  Future<List<TrainingPathDto>> getTrainingPaths() async {
    final uri = _uri('training');
    final storedTokens = await getStoredTokens();
    final response = storedTokens == null
        ? await _send(() => http.get(uri, headers: _publicHeaders()))
        : await _authorizedRequest(
            (accessToken) =>
                http.get(uri, headers: _authorizedHeaders(accessToken)),
          );
    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map(
          (item) =>
              TrainingPathDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<Map<String, dynamic>> getTrainingPath(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('training/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
    return Map<String, dynamic>.from(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> completeTrainingChapter(
    String chapterId, {
    int timeSpentSeconds = 0,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri(
          'training/chapters/$chapterId/complete',
          queryParameters: {'timeSpentSeconds': '$timeSpentSeconds'},
        ),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
  }

  Future<Map<String, dynamic>> startTrainingQuiz(String quizId) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('training/quizzes/$quizId/attempts'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
    return Map<String, dynamic>.from(
      BomokoTextEncoding.decodeJson(response.body) as Map,
    );
  }

  Future<Map<String, dynamic>> submitTrainingQuiz(
    String attemptId,
    List<Map<String, dynamic>> answers,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('training/attempts/$attemptId/submit'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({'answers': answers}),
      );
    });
    _throwIfError(response);
    return Map<String, dynamic>.from(
      BomokoTextEncoding.decodeJson(response.body) as Map,
    );
  }

  Future<List<Map<String, dynamic>>> getMyTrainingProgress() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('training/my-progress'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<ContributionModuleDto> getContributions() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('community/contributions'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return ContributionModuleDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<FinanceDashboardDto> getFinanceDashboard() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('finance/dashboard'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
    return FinanceDashboardDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<FinancialOperationDto>> getFinancialOperations({
    String? direction,
    String? status,
    String? socialAidRequestId,
  }) async {
    final query = <String, String>{};
    if (direction?.trim().isNotEmpty ?? false) {
      query['direction'] = direction!.trim();
    }
    if (status?.trim().isNotEmpty ?? false) query['status'] = status!.trim();
    if (socialAidRequestId?.trim().isNotEmpty ?? false) {
      query['socialAidRequestId'] = socialAidRequestId!.trim();
    }
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('finance/operations', queryParameters: query),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map(
          (item) => FinancialOperationDto.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<FinancialOperationDto> createFinancialOperation(
    CreateFinancialOperationPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('finance/operations'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
    return FinancialOperationDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<FinancialOperationDto> updateFinancialOperationStatus(
    String id,
    UpdateFinancialOperationStatusPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('finance/operations/$id/status'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
    return FinancialOperationDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> createContributionPeriod(
    UpsertContributionPeriodPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/contributions/periods'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<void> updateContributionPaymentStatus(
    String id,
    UpdateContributionPaymentStatusPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/contributions/payments/$id/status'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<List<int>> downloadContributionExport() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('community/contributions/export'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<List<int>> downloadContributionStatement() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('community/contributions/statement.pdf'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<void> submitContributionPayment(
    SubmitContributionPaymentPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/contributions/payments'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<InitiateContributionPaymentResponseDto> initiateContributionPayment(
    InitiateContributionPaymentPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/contributions/payments/initiate'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return InitiateContributionPaymentResponseDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<ContributionPaymentMethodDto>> upsertContributionPaymentMethod(
    UpsertContributionPaymentMethodPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/contributions/payment-methods'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map(
          (item) => ContributionPaymentMethodDto.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<void> uploadContributionProof({
    required String periodId,
    required num amount,
    required String paymentMethod,
    required List<int> bytes,
    required String fileName,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      final request = http.MultipartRequest(
        'POST',
        _uri('community/contributions/payments/proof'),
      );
      request.headers.addAll(_authorizedHeaders(accessToken));
      request.fields['PeriodId'] = periodId;
      request.fields['Amount'] = amount.toString();
      request.fields['PaymentMethod'] = paymentMethod;
      request.files.add(
        http.MultipartFile.fromBytes(
          'File',
          bytes,
          filename: fileName,
          contentType: MediaType('application', 'octet-stream'),
        ),
      );
      return request
          .send()
          .timeout(_uploadRequestTimeout)
          .then(http.Response.fromStream);
    });

    _throwIfError(response);
  }

  Future<void> createAnnouncement(UpsertAnnouncementPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/announcements'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<void> updateAnnouncement(
    String id,
    UpsertAnnouncementPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/announcements/$id'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
  }

  Future<void> deleteAnnouncement(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('community/announcements/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
  }

  Future<void> addAnnouncementComment(
    String announcementId,
    String body,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/announcements/$announcementId/comments'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(<String, dynamic>{'body': body}),
      );
    });
    _throwIfError(response);
  }

  Future<void> setAnnouncementCommentVisibility({
    required String announcementId,
    required String commentId,
    required bool isHidden,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri(
          'community/announcements/$announcementId/comments/$commentId/visibility',
        ),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(<String, dynamic>{'isHidden': isHidden}),
      );
    });
    _throwIfError(response);
  }

  Future<void> deleteAnnouncementComment({
    required String announcementId,
    required String commentId,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('community/announcements/$announcementId/comments/$commentId'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
  }

  Future<CommunityItemDto> createDocument(UpsertDocumentPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/documents'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
    return CommunityItemDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> updateDocument(String id, UpsertDocumentPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/documents/$id'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> deleteDocument(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('community/documents/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
  }

  Future<List<int>> downloadDocument(String fileUrl) async {
    final parsed = Uri.tryParse(fileUrl.trim());
    final uri = parsed != null && parsed.hasScheme
        ? parsed
        : Uri.parse(_apiBaseUrl).resolve(fileUrl.trim());
    final response = await _authorizedRequest((accessToken) {
      return http.get(uri, headers: _authorizedHeaders(accessToken));
    });
    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<List<SongBookSummaryDto>> getSongBooks() async {
    final response = await _authorizedRequest(
      (accessToken) => http.get(
        _uri('song-books'),
        headers: _authorizedHeaders(accessToken),
      ),
    );
    return ((BomokoTextEncoding.decodeJson(response.body) as List<dynamic>?) ??
            [])
        .map(
          (item) => SongBookSummaryDto.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<SongBookDetailDto> getSongBook(String id) async {
    final response = await _authorizedRequest(
      (accessToken) => http.get(
        _uri('song-books/$id'),
        headers: _authorizedHeaders(accessToken),
      ),
    );
    return SongBookDetailDto.fromJson(
      Map<String, dynamic>.from(
        BomokoTextEncoding.decodeJson(response.body) as Map,
      ),
    );
  }

  Future<SongBookDetailDto> uploadSongBook({
    required String title,
    required String edition,
    required String publisher,
    required String description,
    required String rightsNote,
    required String fileName,
    required String filePath,
    required List<int>? bytes,
    void Function(int percent, String stage)? onProgress,
  }) async {
    final response = await _authorizedRequest((accessToken) async {
      final request = _ProgressMultipartRequest(
        'POST',
        _uri('song-books/imports'),
        onProgress: (sent, total) {
          final percent = total <= 0 ? 1 : ((sent / total) * 10).round();
          onProgress?.call(percent.clamp(1, 10), 'Téléversement du livre');
        },
      );
      _applyAuthorizedHeaders(request.headers, accessToken);
      request.fields.addAll({
        'Title': title,
        'Edition': edition,
        'Publisher': publisher,
        'Description': description,
        'RightsNote': rightsNote,
        'RightsConfirmed': 'true',
      });
      if (filePath.isNotEmpty && await File(filePath).exists()) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'File',
            filePath,
            filename: fileName,
          ),
        );
      } else if (bytes != null && bytes.isNotEmpty) {
        request.files.add(
          http.MultipartFile.fromBytes('File', bytes, filename: fileName),
        );
      } else {
        throw Exception('Le fichier sélectionné est vide ou inaccessible.');
      }
      return http.Response.fromStream(
        await request.send().timeout(_uploadRequestTimeout),
      );
    });
    var detail = SongBookDetailDto.fromJson(
      Map<String, dynamic>.from(
        BomokoTextEncoding.decodeJson(response.body) as Map,
      ),
    );
    onProgress?.call(detail.book.progressPercent, detail.book.progressStage);
    for (var attempt = 0; attempt < 1600; attempt++) {
      if (detail.book.importError.isNotEmpty) {
        throw Exception(detail.book.importError);
      }
      if (detail.book.progressPercent >= 100) return detail;
      await Future<void>.delayed(const Duration(milliseconds: 750));
      detail = await getSongBook(detail.book.id);
      onProgress?.call(detail.book.progressPercent, detail.book.progressStage);
    }
    throw Exception(
      'L’analyse continue en arrière-plan. Revenez dans quelques instants.',
    );
  }

  Future<SongBookEntryDto> updateSongBookEntry(
    SongBookEntryDto entry, {
    String? matchedSongId,
  }) async {
    final response = await _authorizedRequest(
      (accessToken) => http.put(
        _uri('song-books/entries/${entry.id}'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({
          'extractedTitle': entry.extractedTitle,
          'composer': entry.composer,
          'firstLine': entry.firstLine,
          'language': entry.language,
          'lyricsText': entry.lyricsText,
          'structuredLyricsText': entry.structuredLyricsText,
          'startPage': entry.startPage,
          'endPage': entry.endPage,
          'matchedSongId': matchedSongId ?? entry.matchedSongId,
        }),
      ),
    );
    return SongBookEntryDto.fromJson(
      Map<String, dynamic>.from(
        BomokoTextEncoding.decodeJson(response.body) as Map,
      ),
    );
  }

  Future<SongBookEntryDto> validateSongBookEntry(
    SongBookEntryDto entry,
    String songId,
  ) async {
    final response = await _authorizedRequest(
      (accessToken) => http.post(
        _uri('song-books/entries/${entry.id}/validate'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({
          'songId': songId,
          'extractedTitle': entry.extractedTitle,
          'composer': entry.composer,
          'firstLine': entry.firstLine,
          'language': entry.language,
          'lyricsText': entry.lyricsText,
          'structuredLyricsText': entry.structuredLyricsText,
          'startPage': entry.startPage,
          'endPage': entry.endPage,
        }),
      ),
    );
    return SongBookEntryDto.fromJson(
      Map<String, dynamic>.from(
        BomokoTextEncoding.decodeJson(response.body) as Map,
      ),
    );
  }

  Future<void> rejectSongBookEntry(String id) async {
    await _authorizedRequest(
      (accessToken) => http.post(
        _uri('song-books/entries/$id/reject'),
        headers: _authorizedHeaders(accessToken),
      ),
    );
  }

  Future<void> deleteSongBook(String id) async {
    await _authorizedRequest(
      (accessToken) => http.delete(
        _uri('song-books/$id'),
        headers: _authorizedHeaders(accessToken),
      ),
    );
  }

  Future<void> uploadDocumentFile({
    required String id,
    required List<int> bytes,
    required String fileName,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      final request = http.MultipartRequest(
        'POST',
        _uri('community/documents/$id/file'),
      );
      request.headers.addAll(_authorizedHeaders(accessToken));
      request.files.add(
        http.MultipartFile.fromBytes('File', bytes, filename: fileName),
      );
      return request
          .send()
          .timeout(_uploadRequestTimeout)
          .then(http.Response.fromStream);
    });
    _throwIfError(response);
  }

  Future<void> createGalleryAlbum(UpsertGalleryAlbumPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/gallery/albums'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> createGalleryAlbumWithCover({
    required String title,
    required String eventName,
    required String description,
    required String fileName,
    required String filePath,
    required List<int>? bytes,
  }) async {
    final response = await _authorizedRequest((accessToken) async {
      final request = http.MultipartRequest(
        'POST',
        _uri('community/gallery/albums/upload'),
      );
      _applyAuthorizedHeaders(request.headers, accessToken);
      request.fields.addAll({
        'Title': title,
        'EventName': eventName,
        'Description': description,
        'Visibility': 'Public',
        'Status': 'Publié',
        'Category': 'Autre',
        'EventDateUtc': DateTime.now().toUtc().toIso8601String(),
      });
      if (filePath.isNotEmpty && await File(filePath).exists()) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'Cover',
            filePath,
            filename: fileName,
          ),
        );
      } else if (bytes != null && bytes.isNotEmpty) {
        request.files.add(
          http.MultipartFile.fromBytes('Cover', bytes, filename: fileName),
        );
      } else {
        throw Exception('L’image de couverture est inaccessible.');
      }
      return http.Response.fromStream(
        await request.send().timeout(_uploadRequestTimeout),
      );
    });
    _throwIfError(response);
  }

  Future<void> updateGalleryAlbum(
    String id,
    UpsertGalleryAlbumPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/gallery/albums/$id'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> deleteGalleryAlbum(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('community/gallery/albums/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
  }

  Future<void> createGalleryMedia(UpsertGalleryMediaPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/gallery/media'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<List<CommunityItemDto>> getGalleryMedia(String albumId) =>
      getCommunityItems('gallery/albums/$albumId/media');

  Future<void> updateGalleryMedia(
    String id,
    UpsertGalleryMediaPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/gallery/media/$id'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> deleteGalleryMedia(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('community/gallery/media/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
  }

  Future<void> createPoll(CreatePollPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/polls'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> updatePoll(String id, UpdatePollPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/polls/$id'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> updatePollStatus(
    String id,
    UpdatePollStatusPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/polls/$id/status'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> deletePoll(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('community/polls/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
  }

  Future<void> votePoll({
    required String pollId,
    required String questionId,
    required List<String> optionIds,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/polls/$pollId/vote'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode({
          'questionId': questionId.isEmpty ? null : questionId,
          'optionId': optionIds.isEmpty ? null : optionIds.first,
          'optionIds': optionIds,
        }),
      );
    });
    _throwIfError(response);
  }

  Future<CommunityItemDto> submitStudioProject(
    UpsertStudioProjectPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('community/studio'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
    return CommunityItemDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> uploadStudioProjectFiles({
    required String id,
    required List<MapEntry<String, List<int>>> files,
  }) async {
    if (files.isEmpty) return;
    final response = await _authorizedRequest((accessToken) {
      final request = http.MultipartRequest(
        'POST',
        _uri('community/studio/$id/files'),
      );
      request.headers.addAll(_authorizedHeaders(accessToken));
      for (final file in files) {
        request.files.add(
          http.MultipartFile.fromBytes('Files', file.value, filename: file.key),
        );
      }
      return request
          .send()
          .timeout(_uploadRequestTimeout)
          .then(http.Response.fromStream);
    });
    _throwIfError(response);
  }

  Future<void> updateStudioProjectStatus(
    String id,
    UpdateStudioProjectStatusPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('community/studio/$id/status'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });
    _throwIfError(response);
  }

  Future<void> archiveStudioProject(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('community/studio/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
  }

  Future<Map<String, int>> getStudioStatistics() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('community/studio/statistics'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
    return (BomokoTextEncoding.decodeJson(response.body)
            as Map<String, dynamic>)
        .map((key, value) => MapEntry(key, value as int? ?? 0));
  }

  Future<List<int>> downloadExecutiveExport() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('community/executive/export'),
        headers: _authorizedHeaders(accessToken),
      );
    });
    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<MassProgramListDto> getMassPrograms({
    bool includeArchived = false,
  }) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri(
          'mass-programs',
          queryParameters: {'includeArchived': includeArchived.toString()},
        ),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    final payload =
        BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>;
    return MassProgramListDto.fromJson(payload);
  }

  Future<MassProgramListDto> getMassProgramHistory() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('programmes/history'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return MassProgramListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramListDto> getRecentMassPrograms() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('programmes/recent'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return MassProgramListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> getMassProgram(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('mass-programs/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> createMassProgram(MassProgramPayload payload) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('mass-programs'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> updateMassProgram(
    String id,
    MassProgramPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.put(
        _uri('mass-programs/$id'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> addMassProgramItem(
    String id,
    AddMassProgramItemPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('mass-programs/$id/items'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<ProgramValidationDto> validateMassProgram(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('programmes/$id/validate'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return ProgramValidationDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> removeMassProgramItem(String id, String itemId) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('mass-programs/$id/items/$itemId'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> duplicateMassProgram(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('mass-programs/$id/duplicate'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> archiveMassProgram(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('mass-programs/$id/archive'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<GalleryMediaPageDto> getGalleryMediaCatalogue({
    String query = '',
    String albumId = '',
    String mediaType = '',
    String sort = 'recent',
    int page = 1,
    int pageSize = 24,
  }) async {
    final parameters = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      'sort': sort,
    };
    if (query.trim().isNotEmpty) parameters['query'] = query.trim();
    if (albumId.trim().isNotEmpty) parameters['albumId'] = albumId.trim();
    if (mediaType.trim().isNotEmpty) parameters['mediaType'] = mediaType.trim();
    return GalleryMediaPageDto.fromJson(
      Map<String, dynamic>.from(
        await lire('community/gallery/media', parametres: parameters) as Map,
      ),
    );
  }

  Future<GalleryMediaDto> toggleGalleryMediaLike(String id) async {
    final response = await _authorizedRequest(
      (accessToken) => http.post(
        _uri('community/gallery/media/$id/like'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: '{}',
      ),
    );
    _throwIfError(response);
    return GalleryMediaDto.fromJson(
      Map<String, dynamic>.from(
        BomokoTextEncoding.decodeJson(response.body) as Map,
      ),
    );
  }

  Future<void> registerGalleryMediaView(String id) async {
    final response = await _authorizedRequest(
      (accessToken) => http.post(
        _uri('community/gallery/media/$id/view'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: '{}',
      ),
    );
    _throwIfError(response);
  }

  Future<void> uploadGalleryMediaBatch({
    required String albumId,
    required List<File> files,
    String visibility = 'Public',
    String status = 'Publié',
    bool allowDownload = true,
    bool allowLike = true,
    bool allowShare = true,
  }) async {
    if (files.isEmpty) {
      throw Exception('Sélectionnez au moins une photo ou une vidéo.');
    }
    final response = await _authorizedRequest((accessToken) async {
      final request =
          http.MultipartRequest(
              'POST',
              _uri('community/gallery/media/upload-batch'),
            )
            ..headers.addAll(_authorizedHeaders(accessToken))
            ..fields.addAll({
              'AlbumId': albumId,
              'Visibility': visibility,
              'Status': status,
              'AllowDownload': '$allowDownload',
              'AllowLike': '$allowLike',
              'AllowShare': '$allowShare',
            });
      for (final file in files) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'Files',
            file.path,
            contentType: _guessGalleryMediaType(file.path),
          ),
        );
      }
      return http.Response.fromStream(await request.send());
    });
    _throwIfError(response);
  }

  Uri galleryMediaDownloadUri(String id) =>
      _uri('community/gallery/media/$id/download');

  Future<void> deleteMassProgram(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.delete(
        _uri('mass-programs/$id'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
  }

  Future<MassProgramDto> duplicateMassProgramSections(
    String id,
    DuplicateProgramSectionsPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('programmes/$id/duplicate-sections'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<int>> downloadMassProgramPdf(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('mass-programs/$id/pdf'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<List<int>> downloadMassProgramWord(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('mass-programs/$id/word'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<List<int>> downloadMassProgramSongbook(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('mass-programs/$id/songbook'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<List<int>> downloadMassProgramPartitions(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('mass-programs/$id/partitions'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<List<int>> downloadMassProgramLyricsWord(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('mass-programs/$id/lyrics-word'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<List<int>> downloadMassProgramZip(String id) async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('mass-programs/$id/zip'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return response.bodyBytes;
  }

  Future<String> uploadMassProgramLogo({
    required List<int> bytes,
    required String fileName,
  }) async {
    final tokens = await getStoredTokens();
    if (tokens == null) {
      throw Exception('Session expirée. Veuillez vous reconnecter.');
    }

    var response = await _sendMassProgramLogoMultipartRequest(
      accessToken: tokens.accessToken,
      bytes: bytes,
      fileName: fileName,
    );

    if (response.statusCode == 401) {
      final refreshed = await _tryRefresh(tokens);
      if (!refreshed) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      final latest = await getStoredTokens();
      if (latest == null) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      response = await _sendMassProgramLogoMultipartRequest(
        accessToken: latest.accessToken,
        bytes: bytes,
        fileName: fileName,
      );
    }

    _throwIfError(response);
    final payload =
        BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>;
    return payload['url'] as String? ?? '';
  }

  Future<ProgramShareLinkDto> createMassProgramShareLink(
    String id,
    CreateProgramShareLinkPayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('programmes/$id/share-link'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    return ProgramShareLinkDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<ProgramTemplateListDto> getProgramTemplates() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('templates'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return ProgramTemplateListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<ProgramTemplateDto> saveProgramTemplate(
    String programId,
    SaveProgramTemplatePayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('programmes/$programId/save-template'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return ProgramTemplateDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<MassProgramDto> createMassProgramFromTemplate(
    String templateId,
    CreateProgramFromTemplatePayload payload,
  ) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('templates/$templateId/create-programme'),
        headers: _authorizedHeaders(accessToken, json: true),
        body: jsonEncode(payload.toJson()),
      );
    });

    _throwIfError(response);
    return MassProgramDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SongListDto> getFavoriteSongs() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('chants/favorites'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return SongListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SongListDto> getRecentlyViewedSongs() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('chants/recently-viewed'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return SongListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<SongListDto> getRecentlyUsedSongs() async {
    final response = await _authorizedRequest((accessToken) {
      return http.get(
        _uri('chants/recently-used'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
    return SongListDto.fromJson(
      BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> setSongFavorite(String songId, bool isFavorite) async {
    final response = await _authorizedRequest((accessToken) {
      return isFavorite
          ? http.post(
              _uri('chants/$songId/favorite'),
              headers: _authorizedHeaders(accessToken),
            )
          : http.delete(
              _uri('chants/$songId/favorite'),
              headers: _authorizedHeaders(accessToken),
            );
    });

    _throwIfError(response);
  }

  Future<void> markSongViewed(String songId) async {
    final response = await _authorizedRequest((accessToken) {
      return http.post(
        _uri('chants/$songId/view'),
        headers: _authorizedHeaders(accessToken),
      );
    });

    _throwIfError(response);
  }

  Future<void> logout() async {
    final tokens = await getStoredTokens();

    try {
      if (tokens != null) {
        await _send(() {
          return http.post(
            _uri('auth/logout'),
            headers: _authorizedHeaders(tokens.accessToken, json: true),
            body: jsonEncode({'refreshToken': tokens.refreshToken}),
          );
        });
      }
    } catch (_) {
      // best-effort
    }

    await clearTokens();
  }

  Future<bool> ensureSession() async {
    final tokens = await getStoredTokens();
    if (tokens == null) {
      return false;
    }

    if (tokens.accessTokenExpiresAtUtc.isAfter(
      DateTime.now().toUtc().add(const Duration(seconds: 30)),
    )) {
      return true;
    }

    return _tryRefresh(tokens);
  }

  Future<AuthTokens?> getStoredTokens() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = prefs.getString(_tokensStorageKey);

    if (payload == null || payload.isEmpty) {
      return null;
    }

    try {
      return AuthTokens.fromJson(
        BomokoTextEncoding.decodeJson(payload) as Map<String, dynamic>,
      );
    } catch (_) {
      await clearTokens();
      return null;
    }
  }

  Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokensStorageKey);
  }

  String toAbsoluteUrl(String maybeRelativeUrl) {
    if (maybeRelativeUrl.trim().isEmpty) {
      return '';
    }

    final parsed = Uri.tryParse(maybeRelativeUrl);
    if (parsed != null && parsed.hasScheme) {
      return parsed.toString();
    }

    final apiBase = Uri.parse(_apiBaseUrl);
    return apiBase.resolve(maybeRelativeUrl).toString();
  }

  Future<List<int>> downloadMediaFile(String maybeRelativeUrl) async {
    final absolute = toAbsoluteUrl(maybeRelativeUrl);
    if (absolute.isEmpty) {
      throw Exception('Aucun fichier disponible.');
    }

    final tokens = await getStoredTokens();
    final headers = <String, String>{
      'Accept': 'audio/*,application/pdf,image/*,*/*',
    };
    if (tokens != null && tokens.accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    final response = await _send(
      () => http.get(Uri.parse(absolute), headers: headers),
    );
    _throwIfError(response);
    return response.bodyBytes;
  }

  /// Fichier public du site, demandé sans le compte du membre.
  Future<List<int>> telechargerPublic(String adresse) async {
    final response = await _send(() => http.get(Uri.parse(adresse)));
    _throwIfError(response);
    return response.bodyBytes;
  }

  String _normalizeApiBaseUrl(String value) {
    final trimmed = value.trim();
    final withScheme =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : 'http://$trimmed';
    final uri = Uri.parse(withScheme);
    final path = uri.path.endsWith('/api/')
        ? uri.path
        : uri.path.endsWith('/api')
        ? '${uri.path}/'
        : '${uri.path}api/';
    return uri.replace(path: path).toString();
  }

  Future<void> _saveTokens(AuthTokens tokens) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokensStorageKey, jsonEncode(tokens.toJson()));
  }

  Future<http.Response> _authorizedRequest(
    Future<http.Response> Function(String accessToken) requestBuilder,
  ) async {
    if (!await ensureSession()) {
      throw Exception('Session expirée. Veuillez vous reconnecter.');
    }

    final latestTokens = await getStoredTokens();
    if (latestTokens == null) {
      throw Exception('Session expirée. Veuillez vous reconnecter.');
    }

    var response = await _send(() => requestBuilder(latestTokens.accessToken));

    if (response.statusCode == 401) {
      final refreshed = await _tryRefresh(latestTokens);
      if (!refreshed) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      final updatedTokens = await getStoredTokens();
      if (updatedTokens == null) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      response = await _send(() => requestBuilder(updatedTokens.accessToken));
    }

    _throwIfError(response);
    return response;
  }

  Future<bool> _tryRefresh(AuthTokens existingTokens) {
    // Les refresh tokens sont rotatifs. Plusieurs requêtes simultanées ne
    // doivent donc jamais lancer plusieurs renouvellements concurrents.
    final activeRefresh = _refreshInFlight;
    if (activeRefresh != null) {
      return activeRefresh;
    }

    final refresh = () async {
      if (existingTokens.refreshTokenExpiresAtUtc.isBefore(
        DateTime.now().toUtc(),
      )) {
        await clearTokens();
        return false;
      }

      final response = await _send(() {
        return http.post(
          _uri('auth/refresh'),
          headers: _publicHeaders(json: true),
          body: jsonEncode({'refreshToken': existingTokens.refreshToken}),
        );
      });

      if (response.statusCode < 200 || response.statusCode >= 300) {
        // Si une autre requête a déjà renouvelé la session, conserver les
        // identifiants les plus récents au lieu de déconnecter le membre.
        final latest = await getStoredTokens();
        if (latest != null &&
            latest.refreshToken != existingTokens.refreshToken) {
          return true;
        }
        await clearTokens();
        return false;
      }

      final refreshed = _readAuthTokens(response);
      await _saveTokens(refreshed);
      return true;
    }();

    _refreshInFlight = refresh.whenComplete(() => _refreshInFlight = null);
    return _refreshInFlight!;
  }

  Future<http.Response> _sendSocialAidMultipartRequest({
    required String id,
    required String accessToken,
    required List<int> bytes,
    required String fileName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri('social-aid/requests/$id/attachments'),
    );

    _applyAuthorizedHeaders(request.headers, accessToken);
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(
      _uploadRequestTimeout,
    );
    return http.Response.fromStream(streamedResponse);
  }

  Future<http.Response> _sendMassProgramLogoMultipartRequest({
    required String accessToken,
    required List<int> bytes,
    required String fileName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri('mass-programs/assets/logo'),
    );

    _applyAuthorizedHeaders(request.headers, accessToken);
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(
      _uploadRequestTimeout,
    );
    return http.Response.fromStream(streamedResponse);
  }

  Future<http.Response> _sendSongMultipartRequest({
    required String songId,
    required String kind,
    required String accessToken,
    required List<int>? bytes,
    required String filePath,
    required String fileName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri('songs/$songId/files/$kind'),
    );

    _applyAuthorizedHeaders(request.headers, accessToken);
    if (filePath.isNotEmpty && await File(filePath).exists()) {
      request.files.add(
        await http.MultipartFile.fromPath('file', filePath, filename: fileName),
      );
    } else {
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes!, filename: fileName),
      );
    }

    final streamedResponse = await request.send().timeout(
      _uploadRequestTimeout,
    );
    return http.Response.fromStream(streamedResponse);
  }

  Future<http.Response> _sendLiturgicalCalendarImportRequest({
    required String accessToken,
    required List<int> bytes,
    required String fileName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri('liturgical-calendar/import-excel'),
    );

    _applyAuthorizedHeaders(request.headers, accessToken);
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(_delai);
    return http.Response.fromStream(streamedResponse);
  }

  AuthTokens _readAuthTokens(http.Response response) {
    _throwIfError(response);
    final payload =
        BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>;
    return AuthTokens.fromJson(payload);
  }

  ProfileDto _decodeProfile(http.Response response) {
    _throwIfError(response);
    final payload =
        BomokoTextEncoding.decodeJson(response.body) as Map<String, dynamic>;
    return ProfileDto.fromJson(payload);
  }

  void _throwIfError(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    final message = _extractErrorMessage(response);
    throw Exception(message);
  }

  MediaType _guessImageMediaType(String filePath) {
    final extension = filePath.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'gif' => MediaType('image', 'gif'),
      'webp' => MediaType('image', 'webp'),
      'bmp' => MediaType('image', 'bmp'),
      'heic' => MediaType('image', 'heic'),
      'heif' => MediaType('image', 'heif'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  MediaType _guessGalleryMediaType(String filePath) {
    final extension = filePath.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'gif' => MediaType('image', 'gif'),
      'webp' => MediaType('image', 'webp'),
      'heic' || 'heif' => MediaType('image', extension),
      'mp4' => MediaType('video', 'mp4'),
      'mov' => MediaType('video', 'quicktime'),
      'webm' => MediaType('video', 'webm'),
      'mkv' => MediaType('video', 'x-matroska'),
      _ => MediaType('application', 'octet-stream'),
    };
  }

  String _extractErrorMessage(http.Response response) {
    final fallback = _friendlyHttpError(response.statusCode);
    if (response.body.trim().isEmpty) {
      return fallback;
    }

    try {
      final payload = BomokoTextEncoding.decodeJson(response.body);
      if (payload is Map<String, dynamic>) {
        final errors = payload['errors'];
        if (errors is Map<String, dynamic>) {
          final messages = <String>[];
          for (final entry in errors.entries) {
            final value = entry.value;
            if (value is List) {
              messages.addAll(
                value
                    .map((item) => _cleanErrorText(item.toString()))
                    .where((item) => item.trim().isNotEmpty),
              );
            } else if (value != null) {
              final text = _cleanErrorText(value.toString());
              if (text.trim().isNotEmpty) {
                messages.add(text);
              }
            }
          }
          if (messages.isNotEmpty) {
            return messages.join(' ');
          }
        }

        for (final key in ['detail', 'message', 'title']) {
          final value = payload[key].toString().trim();
          if (value.isNotEmpty) {
            return _cleanErrorText(value);
          }
        }
      }
    } catch (_) {
      // Le corps de réponse n'est pas toujours du JSON.
    }

    final text = _cleanErrorText(response.body.trim());
    return text.isEmpty ? fallback : text;
  }

  String _friendlyHttpError(int statusCode) {
    return switch (statusCode) {
      400 => 'Les informations envoyées sont incomplètes ou incorrectes.',
      401 => 'Votre session est expirée. Veuillez vous reconnecter.',
      403 => "Votre compte n'a pas les droits nécessaires pour cette action.",
      404 => "L'élément demandé est introuvable ou n'est plus disponible.",
      409 => 'Les données ont changé. Rechargez la page puis réessayez.',
      413 => 'Le fichier envoyé dépasse la taille autorisée.',
      415 => "Le format du fichier n'est pas accepté.",
      500 =>
        'Une erreur technique est survenue. Veuillez réessayer dans un instant.',
      _ => "La demande n'a pas pu être traitée. Code erreur : $statusCode.",
    };
  }

  String _cleanErrorText(String value) {
    var text = value.trim();
    if (text.startsWith('Exception:')) {
      text = text.substring('Exception:'.length).trim();
    }

    return text
        .replaceAll('Réponse', 'Réponse')
        .replaceAll('Désactivez', 'Désactivez')
        .replaceAll('hébergement', 'hébergement')
        .replaceAll('côté', 'côté')
        .replaceAll('Session expirée', 'Session expirée')
        .replaceAll('autorisée', 'autorisée')
        .replaceAll('autorisé', 'autorisé')
        .replaceAll('é', 'é')
        .replaceAll('è', 'è')
        .replaceAll('ê', 'ê')
        .replaceAll('à', 'à')
        .replaceAll('ô', 'ô')
        .replaceAll('ç', 'ç')
        .replaceAll(
          'validation errors occurred',
          'Certains champs sont invalides. Vérifiez le formulaire puis réessayez.',
        )
        .replaceAll(
          'Failed to fetch',
          "Connexion impossible à l'API. Vérifiez votre connexion et réessayez.",
        );
  }
}

class _ProgressMultipartRequest extends http.MultipartRequest {
  _ProgressMultipartRequest(
    super.method,
    super.url, {
    required this.onProgress,
  });

  final void Function(int sent, int total) onProgress;

  @override
  http.ByteStream finalize() {
    final total = contentLength;
    var sent = 0;
    final stream = super.finalize();
    return http.ByteStream(
      stream.transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleData: (data, sink) {
            sent += data.length;
            onProgress(sent, total);
            sink.add(data);
          },
        ),
      ),
    );
  }
}
