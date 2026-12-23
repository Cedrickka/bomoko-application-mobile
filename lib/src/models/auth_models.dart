class AuthTokens {
  AuthTokens({
    required this.userId,
    required this.accessToken,
    required this.accessTokenExpiresAtUtc,
    required this.refreshToken,
    required this.refreshTokenExpiresAtUtc,
    required this.roles,
    this.accountStatus = '',
    this.accountStatusLabel = '',
    this.message = '',
  });

  final String userId;
  final String accessToken;
  final DateTime accessTokenExpiresAtUtc;
  final String refreshToken;
  final DateTime refreshTokenExpiresAtUtc;
  final List<String> roles;
  final String accountStatus;
  final String accountStatusLabel;
  final String message;

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      userId: json['userId'] as String? ?? '',
      accessToken: json['accessToken'] as String? ?? '',
      accessTokenExpiresAtUtc: DateTime.parse(
        json['accessTokenExpiresAtUtc'] as String? ??
            DateTime.now().toUtc().toIso8601String(),
      ),
      refreshToken: json['refreshToken'] as String? ?? '',
      refreshTokenExpiresAtUtc: DateTime.parse(
        json['refreshTokenExpiresAtUtc'] as String? ??
            DateTime.now().toUtc().toIso8601String(),
      ),
      roles: ((json['roles'] as List<dynamic>?) ?? [])
          .whereType<String>()
          .toList(),
      accountStatus: json['accountStatus'] as String? ?? '',
      accountStatusLabel: json['accountStatusLabel'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'accessToken': accessToken,
      'accessTokenExpiresAtUtc': accessTokenExpiresAtUtc.toIso8601String(),
      'refreshToken': refreshToken,
      'refreshTokenExpiresAtUtc': refreshTokenExpiresAtUtc.toIso8601String(),
      'roles': roles,
      'accountStatus': accountStatus,
      'accountStatusLabel': accountStatusLabel,
      'message': message,
    };
  }
}

class RegisterPayload {
  RegisterPayload({
    required this.firstName,
    required this.lastName,
    this.email = '',
    this.phoneNumber = '',
    this.parish = '',
    this.choirName = '',
    this.choirRole = '',
    this.competencies = '',
    this.playsInstrument = false,
    this.instruments = '',
    required this.password,
    required this.confirmPassword,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String parish;
  final String choirName;
  final String choirRole;
  final String competencies;
  final bool playsInstrument;
  final String instruments;
  final String password;
  final String confirmPassword;

  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'fullName': '$firstName $lastName'.trim(),
      'email': email,
      'phoneNumber': phoneNumber,
      'parish': parish,
      'choirName': choirName,
      'choirRole': choirRole,
      'competencies': competencies,
      'playsInstrument': playsInstrument,
      'instruments': instruments,
      'password': password,
      'confirmPassword': confirmPassword,
    };
  }
}

class ProfileDto {
  ProfileDto({
    required this.userId,
    required this.fullName,
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phoneNumber = '',
    this.parish = '',
    this.choirName = '',
    this.choirRole = '',
    this.competencies = '',
    this.showPhoneInDirectory = true,
    this.playsInstrument = false,
    this.instruments = '',
    this.photoUrl = '',
    this.accountStatus = '',
    this.accountStatusLabel = '',
    this.deletionRequestedAtUtc,
    required this.isAccountDisabled,
    required this.assistantAccessEnabled,
    required this.musicLibraryAccessEnabled,
    required this.socialAidAccessEnabled,
    this.lastLoginAtUtc,
    required this.roles,
  });

  final String userId;
  final String fullName;
  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String parish;
  final String choirName;
  final String choirRole;
  final String competencies;
  final bool showPhoneInDirectory;
  final bool playsInstrument;
  final String instruments;
  final String photoUrl;
  final String accountStatus;
  final String accountStatusLabel;
  final DateTime? deletionRequestedAtUtc;
  final bool isAccountDisabled;
  final bool assistantAccessEnabled;
  final bool musicLibraryAccessEnabled;
  final bool socialAidAccessEnabled;
  final DateTime? lastLoginAtUtc;
  final List<String> roles;

  factory ProfileDto.fromJson(Map<String, dynamic> json) {
    return ProfileDto(
      userId: json['userId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      parish: json['parish'] as String? ?? '',
      choirName: json['choirName'] as String? ?? '',
      choirRole: json['choirRole'] as String? ?? '',
      competencies: json['competencies'] as String? ?? '',
      showPhoneInDirectory: json['showPhoneInDirectory'] as bool? ?? true,
      playsInstrument: json['playsInstrument'] as bool? ?? false,
      instruments: json['instruments'] as String? ?? '',
      photoUrl: json['photoUrl'] as String? ?? '',
      isAccountDisabled: json['isAccountDisabled'] as bool? ?? false,
      accountStatus: json['accountStatus'] as String? ?? '',
      accountStatusLabel: json['accountStatusLabel'] as String? ?? '',
      deletionRequestedAtUtc: json['deletionRequestedAtUtc'] == null
          ? null
          : DateTime.parse(json['deletionRequestedAtUtc'] as String),
      assistantAccessEnabled: json['assistantAccessEnabled'] as bool? ?? false,
      musicLibraryAccessEnabled:
          json['musicLibraryAccessEnabled'] as bool? ?? false,
      socialAidAccessEnabled: json['socialAidAccessEnabled'] as bool? ?? false,
      lastLoginAtUtc: json['lastLoginAtUtc'] == null
          ? null
          : DateTime.parse(json['lastLoginAtUtc'] as String),
      roles: ((json['roles'] as List<dynamic>?) ?? [])
          .whereType<String>()
          .toList(),
    );
  }
}

class UpdateProfilePayload {
  UpdateProfilePayload({
    required this.firstName,
    required this.lastName,
    this.email = '',
    this.phoneNumber = '',
    this.parish = '',
    this.choirName = '',
    this.choirRole = '',
    this.competencies = '',
    this.showPhoneInDirectory = true,
    this.playsInstrument = false,
    this.instruments = '',
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String parish;
  final String choirName;
  final String choirRole;
  final String competencies;
  final bool showPhoneInDirectory;
  final bool playsInstrument;
  final String instruments;

  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phoneNumber': phoneNumber,
      'parish': parish,
      'choirName': choirName,
      'choirRole': choirRole,
      'competencies': competencies,
      'showPhoneInDirectory': showPhoneInDirectory,
      'playsInstrument': playsInstrument,
      'instruments': instruments,
    };
  }
}

class ForgotPasswordResponseDto {
  ForgotPasswordResponseDto({
    required this.emailSent,
    required this.message,
    this.expiresAtUtc,
  });

  final bool emailSent;
  final String message;
  final DateTime? expiresAtUtc;

  factory ForgotPasswordResponseDto.fromJson(Map<String, dynamic> json) {
    return ForgotPasswordResponseDto(
      emailSent: json['emailSent'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      expiresAtUtc: json['expiresAtUtc'] == null
          ? null
          : DateTime.parse(json['expiresAtUtc'] as String),
    );
  }
}

class ResetPasswordPayload {
  ResetPasswordPayload({
    required this.identifier,
    required this.code,
    required this.newPassword,
    required this.confirmPassword,
  });

  final String identifier;
  final String code;
  final String newPassword;
  final String confirmPassword;

  Map<String, dynamic> toJson() {
    return {
      'identifier': identifier,
      'code': code,
      'newPassword': newPassword,
      'confirmPassword': confirmPassword,
    };
  }
}

class MemberSpaceDto {
  MemberSpaceDto({
    required this.recentPrograms,
    required this.socialAidRequests,
    required this.favoriteSongs,
    required this.songSubmissions,
    required this.contributions,
  });

  final List<MemberSpaceProgramDto> recentPrograms;
  final List<MemberSpaceSocialAidDto> socialAidRequests;
  final List<MemberSpaceFavoriteSongDto> favoriteSongs;
  final List<MemberSpaceSongSubmissionDto> songSubmissions;
  final MemberSpaceContributionDto contributions;

  factory MemberSpaceDto.fromJson(Map<String, dynamic> json) {
    return MemberSpaceDto(
      recentPrograms: ((json['recentPrograms'] as List<dynamic>?) ?? [])
          .map(
            (item) => MemberSpaceProgramDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      socialAidRequests: ((json['socialAidRequests'] as List<dynamic>?) ?? [])
          .map(
            (item) => MemberSpaceSocialAidDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      favoriteSongs: ((json['favoriteSongs'] as List<dynamic>?) ?? [])
          .map(
            (item) => MemberSpaceFavoriteSongDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      songSubmissions: ((json['songSubmissions'] as List<dynamic>?) ?? [])
          .map(
            (item) => MemberSpaceSongSubmissionDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      contributions: MemberSpaceContributionDto.fromJson(
        Map<String, dynamic>.from(
          (json['contributions'] as Map<dynamic, dynamic>? ?? const {}),
        ),
      ),
    );
  }
}

class MemberSpaceProgramDto {
  MemberSpaceProgramDto({
    required this.id,
    required this.title,
    required this.status,
    required this.updatedAtUtc,
  });

  final String id;
  final String title;
  final String status;
  final DateTime updatedAtUtc;

  factory MemberSpaceProgramDto.fromJson(Map<String, dynamic> json) {
    return MemberSpaceProgramDto(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
    );
  }
}

class MemberSpaceSocialAidDto {
  MemberSpaceSocialAidDto({
    required this.id,
    required this.subject,
    required this.status,
    required this.updatedAtUtc,
  });

  final String id;
  final String subject;
  final String status;
  final DateTime updatedAtUtc;

  factory MemberSpaceSocialAidDto.fromJson(Map<String, dynamic> json) {
    return MemberSpaceSocialAidDto(
      id: json['id'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      status: json['status'] as String? ?? '',
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
    );
  }
}

class MemberSpaceSongSubmissionDto {
  MemberSpaceSongSubmissionDto({
    required this.id,
    required this.title,
    required this.validationStatus,
    required this.updatedAtUtc,
  });

  final String id;
  final String title;
  final String validationStatus;
  final DateTime updatedAtUtc;

  factory MemberSpaceSongSubmissionDto.fromJson(Map<String, dynamic> json) {
    return MemberSpaceSongSubmissionDto(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      validationStatus: json['validationStatus'] as String? ?? '',
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
    );
  }
}

class MemberSpaceFavoriteSongDto {
  MemberSpaceFavoriteSongDto({
    required this.songId,
    required this.title,
    this.composer = '',
    this.lastUsedAtUtc,
  });

  final String songId;
  final String title;
  final String composer;
  final DateTime? lastUsedAtUtc;

  factory MemberSpaceFavoriteSongDto.fromJson(Map<String, dynamic> json) {
    return MemberSpaceFavoriteSongDto(
      songId: json['songId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      composer: json['composer'] as String? ?? '',
      lastUsedAtUtc: json['lastUsedAtUtc'] == null
          ? null
          : DateTime.parse(json['lastUsedAtUtc'] as String),
    );
  }
}

class MemberSpaceContributionDto {
  MemberSpaceContributionDto({required this.status, required this.message});

  final String status;
  final String message;

  factory MemberSpaceContributionDto.fromJson(Map<String, dynamic> json) {
    return MemberSpaceContributionDto(
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

/// L'API envoie une liste ou un texte séparé par des virgules.
String _listeOuTexte(Object? valeur) =>
    valeur is List ? valeur.join(', ') : valeur as String? ?? '';

class MemberDirectoryDto {
  MemberDirectoryDto({
    required this.userId,
    required this.displayName,
    this.parish = '',
    this.choirName = '',
    this.choirRole = '',
    this.competencies = '',
    this.photoUrl = '',
    this.playsInstrument = false,
    this.instruments = '',
    this.phoneNumber = '',
  });

  final String userId;
  final String displayName;
  final String parish;
  final String choirName;
  final String choirRole;
  final String competencies;
  final String photoUrl;
  final bool playsInstrument;
  final String instruments;
  final String phoneNumber;

  factory MemberDirectoryDto.fromJson(Map<String, dynamic> json) {
    return MemberDirectoryDto(
      userId: json['userId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      parish: json['parish'] as String? ?? '',
      choirName: json['choirName'] as String? ?? '',
      choirRole: json['choirRole'] as String? ?? '',
      competencies: _listeOuTexte(json['competencies']),
      photoUrl: json['photoUrl'] as String? ?? '',
      playsInstrument: json['playsInstrument'] as bool? ?? false,
      instruments: _listeOuTexte(json['instruments']),
      phoneNumber: json['phoneNumber'] as String? ?? '',
    );
  }
}

class UserRolesDto {
  UserRolesDto({
    required this.userId,
    this.email = '',
    this.phoneNumber = '',
    this.displayName = '',
    this.firstName = '',
    this.lastName = '',
    this.parish = '',
    this.choirName = '',
    this.choirRole = '',
    this.competencies = '',
    this.photoUrl = '',
    this.accountStatus = '',
    this.accountStatusLabel = '',
    this.deletionRequestedAtUtc,
    required this.isAccountDisabled,
    required this.assistantAccessEnabled,
    required this.musicLibraryAccessEnabled,
    required this.socialAidAccessEnabled,
    required this.isProfileComplete,
    required this.isInactive,
    this.lockoutEndUtc,
    this.lastLoginAtUtc,
    required this.roles,
  });

  final String userId;
  final String email;
  final String phoneNumber;
  final String displayName;
  final String firstName;
  final String lastName;
  final String parish;
  final String choirName;
  final String choirRole;
  final String competencies;
  final String photoUrl;
  final String accountStatus;
  final String accountStatusLabel;
  final DateTime? deletionRequestedAtUtc;
  final bool isAccountDisabled;
  final bool assistantAccessEnabled;
  final bool musicLibraryAccessEnabled;
  final bool socialAidAccessEnabled;
  final bool isProfileComplete;
  final bool isInactive;
  final DateTime? lockoutEndUtc;
  final DateTime? lastLoginAtUtc;
  final List<String> roles;

  bool get isLocked => lockoutEndUtc?.isAfter(DateTime.now().toUtc()) ?? false;

  String get resolvedName {
    final display = displayName.trim();
    if (display.isNotEmpty) {
      return display;
    }

    final fullName = [
      firstName,
      lastName,
    ].where((part) => part.trim().isNotEmpty).join(' ');
    return fullName.isEmpty ? 'Membre BOMOKO' : fullName;
  }

  factory UserRolesDto.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(String key) {
      final value = json[key] as String?;
      return value == null ? null : DateTime.tryParse(value);
    }

    return UserRolesDto(
      userId: json['userId'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      parish: json['parish'] as String? ?? '',
      choirName: json['choirName'] as String? ?? '',
      choirRole: json['choirRole'] as String? ?? '',
      competencies: json['competencies'] as String? ?? '',
      photoUrl: json['photoUrl'] as String? ?? '',
      accountStatus: json['accountStatus'] as String? ?? '',
      accountStatusLabel: json['accountStatusLabel'] as String? ?? '',
      deletionRequestedAtUtc: parseDate('deletionRequestedAtUtc'),
      isAccountDisabled: json['isAccountDisabled'] as bool? ?? false,
      assistantAccessEnabled: json['assistantAccessEnabled'] as bool? ?? true,
      musicLibraryAccessEnabled:
          json['musicLibraryAccessEnabled'] as bool? ?? true,
      socialAidAccessEnabled: json['socialAidAccessEnabled'] as bool? ?? true,
      isProfileComplete: json['isProfileComplete'] as bool? ?? false,
      isInactive: json['isInactive'] as bool? ?? false,
      lockoutEndUtc: parseDate('lockoutEndUtc'),
      lastLoginAtUtc: parseDate('lastLoginAtUtc'),
      roles: ((json['roles'] as List<dynamic>?) ?? []).cast<String>(),
    );
  }
}

class UserConnectionLogDto {
  UserConnectionLogDto({
    required this.id,
    this.userId = '',
    required this.identifier,
    required this.eventType,
    required this.isSuccess,
    this.ipAddress = '',
    this.userAgent = '',
    this.detail = '',
    required this.occurredAtUtc,
  });

  final String id;
  final String userId;
  final String identifier;
  final String eventType;
  final bool isSuccess;
  final String ipAddress;
  final String userAgent;
  final String detail;
  final DateTime occurredAtUtc;

  factory UserConnectionLogDto.fromJson(Map<String, dynamic> json) {
    return UserConnectionLogDto(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String,
      identifier: json['identifier'] as String? ?? '',
      eventType: json['eventType'] as String? ?? '',
      isSuccess: json['isSuccess'] as bool? ?? false,
      ipAddress: json['ipAddress'] as String,
      userAgent: json['userAgent'] as String,
      detail: json['detail'] as String,
      occurredAtUtc:
          DateTime.tryParse(json['occurredAtUtc'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

class CreateUserAccountPayload {
  CreateUserAccountPayload({
    required this.firstName,
    required this.lastName,
    this.email = '',
    this.phoneNumber = '',
    this.parish = '',
    this.choirName = '',
    this.choirRole = '',
    this.competencies = '',
    required this.password,
    required this.roles,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String parish;
  final String choirName;
  final String choirRole;
  final String competencies;
  final String password;
  final List<String> roles;

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'phoneNumber': phoneNumber,
    'parish': parish,
    'choirName': choirName,
    'choirRole': choirRole,
    'competencies': competencies,
    'password': password,
    'roles': roles,
  };
}

class UpdateUserAccountPayload {
  UpdateUserAccountPayload({
    required this.firstName,
    required this.lastName,
    this.email = '',
    this.phoneNumber = '',
    this.parish = '',
    this.choirName = '',
    this.choirRole = '',
    this.competencies = '',
    required this.isAccountDisabled,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String parish;
  final String choirName;
  final String choirRole;
  final String competencies;
  final bool isAccountDisabled;

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'phoneNumber': phoneNumber,
    'parish': parish,
    'choirName': choirName,
    'choirRole': choirRole,
    'competencies': competencies,
    'isAccountDisabled': isAccountDisabled,
  };
}

class UpdateUserAccessPayload {
  UpdateUserAccessPayload({
    required this.assistantAccessEnabled,
    required this.musicLibraryAccessEnabled,
    required this.socialAidAccessEnabled,
  });

  final bool assistantAccessEnabled;
  final bool musicLibraryAccessEnabled;
  final bool socialAidAccessEnabled;

  Map<String, dynamic> toJson() => {
    'assistantAccessEnabled': assistantAccessEnabled,
    'musicLibraryAccessEnabled': musicLibraryAccessEnabled,
    'socialAidAccessEnabled': socialAidAccessEnabled,
  };
}

class AdminTaxonomyDto {
  AdminTaxonomyDto({
    required this.librarySeasons,
    required this.librarySongTypes,
    required this.libraryLevels,
    required this.socialAidCategories,
    required this.phoneCountryCodes,
    required this.choirRoles,
  });

  final List<String> librarySeasons;
  final List<String> librarySongTypes;
  final List<String> libraryLevels;
  final List<String> socialAidCategories;
  final List<String> phoneCountryCodes;
  final List<String> choirRoles;

  factory AdminTaxonomyDto.fromJson(Map<String, dynamic> json) {
    return AdminTaxonomyDto(
      librarySeasons: ((json['librarySeasons'] as List<dynamic>?) ?? [])
          .cast<String>(),
      librarySongTypes: ((json['librarySongTypes'] as List<dynamic>?) ?? [])
          .cast<String>(),
      libraryLevels: ((json['libraryLevels'] as List<dynamic>?) ?? [])
          .cast<String>(),
      socialAidCategories:
          ((json['socialAidCategories'] as List<dynamic>?) ?? [])
              .cast<String>(),
      phoneCountryCodes: ((json['phoneCountryCodes'] as List<dynamic>?) ?? [])
          .cast<String>(),
      choirRoles: ((json['choirRoles'] as List<dynamic>?) ?? []).cast<String>(),
    );
  }
}

class AdminSettingEntryDto {
  AdminSettingEntryDto({
    required this.key,
    required this.jsonValue,
    required this.updatedAtUtc,
    this.updatedByUserId = '',
  });

  final String key;
  final String jsonValue;
  final DateTime updatedAtUtc;
  final String updatedByUserId;

  factory AdminSettingEntryDto.fromJson(Map<String, dynamic> json) {
    return AdminSettingEntryDto(
      key: json['key'] as String? ?? '',
      jsonValue: json['jsonValue'] as String? ?? '',
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
      updatedByUserId: json['updatedByUserId'] as String,
    );
  }
}

class AdminSettingsExportDto {
  AdminSettingsExportDto({
    required this.exportedAtUtc,
    required this.version,
    required this.settings,
    required this.librarySeasons,
    required this.librarySongTypes,
    required this.libraryLevels,
    required this.socialAidCategories,
  });

  final DateTime exportedAtUtc;
  final String version;
  final List<AdminSettingEntryDto> settings;
  final List<String> librarySeasons;
  final List<String> librarySongTypes;
  final List<String> libraryLevels;
  final List<String> socialAidCategories;

  factory AdminSettingsExportDto.fromJson(Map<String, dynamic> json) {
    return AdminSettingsExportDto(
      exportedAtUtc: DateTime.parse(json['exportedAtUtc'] as String),
      version: json['version'] as String? ?? '1.0',
      settings: ((json['settings'] as List<dynamic>?) ?? [])
          .map(
            (item) => AdminSettingEntryDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      librarySeasons: ((json['librarySeasons'] as List<dynamic>?) ?? [])
          .cast<String>(),
      librarySongTypes: ((json['librarySongTypes'] as List<dynamic>?) ?? [])
          .cast<String>(),
      libraryLevels: ((json['libraryLevels'] as List<dynamic>?) ?? [])
          .cast<String>(),
      socialAidCategories:
          ((json['socialAidCategories'] as List<dynamic>?) ?? [])
              .cast<String>(),
    );
  }
}

class ImportAdminSettingsPayload {
  ImportAdminSettingsPayload({
    required this.version,
    required this.replaceMissingSettings,
    required this.settings,
  });

  final String version;
  final bool replaceMissingSettings;
  final List<AdminSettingEntryImportDto> settings;

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'replaceMissingSettings': replaceMissingSettings,
      'settings': settings.map((item) => item.toJson()).toList(),
    };
  }
}

class AdminSettingEntryImportDto {
  AdminSettingEntryImportDto({required this.key, required this.jsonValue});

  final String key;
  final String jsonValue;

  Map<String, dynamic> toJson() => {'key': key, 'jsonValue': jsonValue};
}

class AdminSettingsImportPreviewDto {
  AdminSettingsImportPreviewDto({
    required this.currentVersion,
    this.importVersion = '',
    required this.isVersionSupported,
    required this.replaceMissingSettings,
    required this.warnings,
    required this.addedCount,
    required this.updatedCount,
    required this.unchangedCount,
    required this.missingFromImportCount,
    required this.removedCount,
    required this.diffs,
  });

  final String currentVersion;
  final String importVersion;
  final bool isVersionSupported;
  final bool replaceMissingSettings;
  final List<String> warnings;
  final int addedCount;
  final int updatedCount;
  final int unchangedCount;
  final int missingFromImportCount;
  final int removedCount;
  final List<AdminSettingDiffDto> diffs;

  factory AdminSettingsImportPreviewDto.fromJson(Map<String, dynamic> json) {
    return AdminSettingsImportPreviewDto(
      currentVersion: json['currentVersion'] as String? ?? '2.0',
      importVersion: json['importVersion'] as String,
      isVersionSupported: json['isVersionSupported'] as bool? ?? false,
      replaceMissingSettings: json['replaceMissingSettings'] as bool? ?? false,
      warnings: ((json['warnings'] as List<dynamic>?) ?? []).cast<String>(),
      addedCount: json['addedCount'] as int? ?? 0,
      updatedCount: json['updatedCount'] as int? ?? 0,
      unchangedCount: json['unchangedCount'] as int? ?? 0,
      missingFromImportCount: json['missingFromImportCount'] as int? ?? 0,
      removedCount: json['removedCount'] as int? ?? 0,
      diffs: ((json['diffs'] as List<dynamic>?) ?? [])
          .map(
            (item) => AdminSettingDiffDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class AdminSettingsImportHistoryDto {
  AdminSettingsImportHistoryDto({
    required this.id,
    required this.importVersion,
    required this.replaceMissingSettings,
    required this.addedCount,
    required this.updatedCount,
    required this.unchangedCount,
    required this.removedCount,
    required this.totalImportedSettings,
    required this.warnings,
    this.importedByUserId = '',
    this.importedByDisplayName = '',
    required this.importedAtUtc,
  });

  final String id;
  final String importVersion;
  final bool replaceMissingSettings;
  final int addedCount;
  final int updatedCount;
  final int unchangedCount;
  final int removedCount;
  final int totalImportedSettings;
  final List<String> warnings;
  final String importedByUserId;
  final String importedByDisplayName;
  final DateTime importedAtUtc;

  factory AdminSettingsImportHistoryDto.fromJson(Map<String, dynamic> json) {
    return AdminSettingsImportHistoryDto(
      id: json['id'] as String? ?? '',
      importVersion: json['importVersion'] as String? ?? '2.0',
      replaceMissingSettings: json['replaceMissingSettings'] as bool? ?? false,
      addedCount: json['addedCount'] as int? ?? 0,
      updatedCount: json['updatedCount'] as int? ?? 0,
      unchangedCount: json['unchangedCount'] as int? ?? 0,
      removedCount: json['removedCount'] as int? ?? 0,
      totalImportedSettings: json['totalImportedSettings'] as int? ?? 0,
      warnings: ((json['warnings'] as List<dynamic>?) ?? []).cast<String>(),
      importedByUserId: json['importedByUserId'] as String,
      importedByDisplayName: json['importedByDisplayName'] as String,
      importedAtUtc: DateTime.parse(json['importedAtUtc'] as String),
    );
  }
}

class AdminSettingDiffDto {
  AdminSettingDiffDto({
    required this.key,
    required this.changeType,
    this.currentJsonValue = '',
    this.incomingJsonValue = '',
  });

  final String key;
  final String changeType;
  final String currentJsonValue;
  final String incomingJsonValue;

  factory AdminSettingDiffDto.fromJson(Map<String, dynamic> json) {
    return AdminSettingDiffDto(
      key: json['key'] as String? ?? '',
      changeType: json['changeType'] as String? ?? '',
      currentJsonValue: json['currentJsonValue'] as String,
      incomingJsonValue: json['incomingJsonValue'] as String,
    );
  }
}

/// Enregistrement d'une voix (soprano, alto, ténor, basse).
class SongVoiceDto {
  const SongVoiceDto({required this.label, required this.audioUrl});

  final String label;
  final String audioUrl;

  factory SongVoiceDto.fromJson(Map<dynamic, dynamic> json) => SongVoiceDto(
    label: json['label'] as String? ?? 'Voix',
    audioUrl: json['audioUrl'] as String? ?? '',
  );
}

class SongDto {
  SongDto({
    required this.id,
    required this.title,
    required this.liturgicalSeason,
    required this.songType,
    required this.level,
    required this.tags,
    required this.contexts,
    required this.liturgicalCompatibilities,
    required this.validationStatus,
    required this.isPublished,
    required this.isFeatured,
    required this.popularityScore,
    required this.usageCount,
    this.author = '',
    this.compatibleLiturgicalSeasons = const [],
    this.validationStatusLabel = '',
    this.createdByDisplayName = '',
    this.validatedByDisplayName = '',
    this.correctionNote = '',
    this.isOwnedByCurrentUser = false,
    this.favoriteCount = 0,
    this.composer = '',
    this.description = '',
    this.lyricsText = '',
    this.audioUrl = '',
    this.sheetUrl = '',
    this.sheetUrls = const [],
    this.lyricsFileUrl = '',
    this.keySignature = '',
    this.voices = const [],
    this.matchedInLyrics = false,
    this.canCorrect = false,
    this.audioSizeBytes = 0,
  });

  final String id;
  final String title;
  final String liturgicalSeason;
  final String songType;
  final String level;
  final List<String> tags;
  final List<String> contexts;
  final List<String> liturgicalCompatibilities;
  final String validationStatus;
  final bool isPublished;
  final bool isFeatured;
  final double popularityScore;
  final int usageCount;
  final String author;
  final List<String> compatibleLiturgicalSeasons;
  final String validationStatusLabel;
  final String createdByDisplayName;
  final String validatedByDisplayName;
  final String correctionNote;
  final bool isOwnedByCurrentUser;
  final int favoriteCount;
  final String composer;
  final String description;
  final String lyricsText;
  final String audioUrl;
  final String sheetUrl;
  final List<String> sheetUrls;
  final String lyricsFileUrl;
  final String keySignature;
  final List<SongVoiceDto> voices;
  final bool matchedInLyrics;
  final bool canCorrect;
  final int audioSizeBytes;

  factory SongDto.fromJson(Map<String, dynamic> json) {
    return SongDto(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      composer: json['composer'] as String? ?? '',
      description: json['description'] as String? ?? '',
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      songType: json['songType'] as String? ?? '',
      level: json['level'] as String? ?? '',
      tags: ((json['tags'] as List<dynamic>?) ?? []).cast<String>(),
      contexts: ((json['contexts'] as List<dynamic>?) ?? []).cast<String>(),
      liturgicalCompatibilities:
          ((json['liturgicalCompatibilities'] as List<dynamic>?) ?? [])
              .cast<String>(),
      compatibleLiturgicalSeasons:
          ((json['compatibleLiturgicalSeasons'] as List<dynamic>?) ?? [])
              .map((item) => item.toString())
              .toList(),
      validationStatus: json['validationStatus'] as String? ?? '',
      validationStatusLabel: json['validationStatusLabel'] as String? ?? '',
      createdByDisplayName: json['createdByDisplayName'] as String? ?? '',
      validatedByDisplayName: json['validatedByDisplayName'] as String? ?? '',
      correctionNote: json['correctionNote'] as String? ?? '',
      isOwnedByCurrentUser: json['isOwnedByCurrentUser'] as bool? ?? false,
      isPublished: json['isPublished'] as bool? ?? true,
      isFeatured: json['isFeatured'] as bool? ?? false,
      popularityScore: ((json['popularityScore'] as num?) ?? 0).toDouble(),
      usageCount: json['usageCount'] as int? ?? 0,
      favoriteCount: json['favoriteCount'] as int? ?? 0,
      lyricsText: json['lyricsText'] as String? ?? '',
      audioUrl: json['audioUrl'] as String? ?? '',
      sheetUrl: json['sheetUrl'] as String? ?? '',
      sheetUrls: ((json['sheetUrls'] as List<dynamic>?) ?? [])
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(),
      lyricsFileUrl: json['lyricsFileUrl'] as String? ?? '',
      voices: ((json['voices'] as List<dynamic>?) ?? [])
          .map((item) => SongVoiceDto.fromJson(item as Map))
          .where((item) => item.audioUrl.isNotEmpty)
          .toList(),
      matchedInLyrics: json['matchedInLyrics'] as bool? ?? false,
      canCorrect: json['canCorrect'] as bool? ?? false,
      audioSizeBytes: (json['audioSizeBytes'] as num?)?.toInt() ?? 0,
      keySignature: json['keySignature'] as String? ?? '',
    );
  }
}

class SongListDto {
  SongListDto({required this.items, required this.total});

  final List<SongDto> items;
  final int total;

  factory SongListDto.fromJson(Map<String, dynamic> json) {
    return SongListDto(
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map(
            (item) => SongDto.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
      total: json['total'] as int? ?? 0,
    );
  }
}

class CreateSongPayload {
  CreateSongPayload({
    required this.title,
    required this.liturgicalSeason,
    required this.songType,
    required this.level,
    this.author = '',
    this.compatibleLiturgicalSeasons = const [],
    this.composer = '',
    this.description = '',
    this.lyricsText = '',
    this.tags = const [],
    this.contexts = const [],
    this.liturgicalCompatibilities = const [],
    this.validationStatus = 'Validé',
    this.isPublished = true,
    this.isFeatured = false,
    this.keySignature = '',
  });

  final String title;
  final String liturgicalSeason;
  final String songType;
  final String level;
  final String author;
  final List<String> compatibleLiturgicalSeasons;
  final String composer;
  final String description;
  final String lyricsText;
  final List<String> tags;
  final List<String> contexts;
  final List<String> liturgicalCompatibilities;
  final String validationStatus;
  final bool isPublished;
  final bool isFeatured;
  final String keySignature;

  Map<String, dynamic> toJson() => {
    'title': title,
    'author': author,
    'composer': composer,
    'description': description,
    'liturgicalSeason': liturgicalSeason,
    'compatibleLiturgicalSeasons': compatibleLiturgicalSeasons,
    'songType': songType,
    'level': level,
    'keySignature': keySignature,
    'tags': tags,
    'contexts': contexts,
    'liturgicalCompatibilities': liturgicalCompatibilities,
    'validationStatus': validationStatus,
    'isPublished': isPublished,
    'isFeatured': isFeatured,
    'lyricsText': lyricsText,
  };
}

class ReviewSongLiturgicalCompatibilityPayload {
  ReviewSongLiturgicalCompatibilityPayload({
    required this.validationStatus,
    required this.liturgicalCompatibilities,
    this.correctionNote = '',
  });

  final String validationStatus;
  final List<String> liturgicalCompatibilities;
  final String correctionNote;

  Map<String, dynamic> toJson() => {
    'validationStatus': validationStatus,
    'liturgicalCompatibilities': liturgicalCompatibilities,
    'correctionNote': correctionNote,
  };
}

class LiturgicalCalendarDayDto {
  LiturgicalCalendarDayDto({
    this.id = '',
    required this.dateKey,
    this.language = 'Français',
    required this.title,
    required this.celebrationType,
    required this.liturgicalSeason,
    required this.liturgicalColor,
    this.firstReadingReference = '',
    this.firstReadingText = '',
    this.psalmReference = '',
    this.psalmText = '',
    this.secondReadingReference = '',
    this.secondReadingText = '',
    this.gospelReference = '',
    this.gospelText = '',
    this.readingsSummary = '',
    this.notes = '',
    required this.isConfiguredByAdmin,
    this.requiredSections = const [],
    this.suggestions = const [],
  });

  final String id;
  final String dateKey;
  final String language;
  final String title;
  final String celebrationType;
  final String liturgicalSeason;
  final String liturgicalColor;
  final String firstReadingReference;
  final String firstReadingText;
  final String psalmReference;
  final String psalmText;
  final String secondReadingReference;
  final String secondReadingText;
  final String gospelReference;
  final String gospelText;
  final String readingsSummary;
  final String notes;
  final bool isConfiguredByAdmin;
  final List<String> requiredSections;
  final List<LiturgicalCalendarDaySuggestionDto> suggestions;

  factory LiturgicalCalendarDayDto.fromJson(Map<String, dynamic> json) {
    return LiturgicalCalendarDayDto(
      id: json['id'] as String? ?? '',
      dateKey: json['dateKey'] as String? ?? '',
      language: json['language'] as String? ?? 'Français',
      title: json['title'] as String? ?? '',
      celebrationType: json['celebrationType'] as String? ?? '',
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      liturgicalColor: json['liturgicalColor'] as String? ?? '',
      firstReadingReference: json['firstReadingReference'] as String? ?? '',
      firstReadingText: json['firstReadingText'] as String? ?? '',
      psalmReference: json['psalmReference'] as String? ?? '',
      psalmText: json['psalmText'] as String? ?? '',
      secondReadingReference: json['secondReadingReference'] as String? ?? '',
      secondReadingText: json['secondReadingText'] as String? ?? '',
      gospelReference: json['gospelReference'] as String? ?? '',
      gospelText: json['gospelText'] as String? ?? '',
      readingsSummary: json['readingsSummary'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      isConfiguredByAdmin: json['isConfiguredByAdmin'] as bool? ?? false,
      requiredSections: ((json['requiredSections'] as List<dynamic>?) ?? [])
          .whereType<String>()
          .toList(),
      suggestions: ((json['suggestions'] as List<dynamic>?) ?? [])
          .map(
            (item) => LiturgicalCalendarDaySuggestionDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class LiturgicalCalendarDaySuggestionDto {
  LiturgicalCalendarDaySuggestionDto({
    required this.songId,
    required this.songTitle,
    this.songComposer = '',
    this.keySignature = '',
    this.selectedSheetUrl = '',
    required this.sectionKey,
    required this.sectionLabel,
    required this.sequence,
    this.note = '',
  });

  final String songId;
  final String songTitle;
  final String songComposer;
  final String keySignature;
  final String selectedSheetUrl;
  final String sectionKey;
  final String sectionLabel;
  final int sequence;
  final String note;

  factory LiturgicalCalendarDaySuggestionDto.fromJson(
    Map<String, dynamic> json,
  ) {
    return LiturgicalCalendarDaySuggestionDto(
      songId: json['songId'] as String? ?? '',
      songTitle: json['songTitle'] as String? ?? '',
      songComposer: json['songComposer'] as String? ?? '',
      keySignature: json['keySignature'] as String? ?? '',
      selectedSheetUrl: json['selectedSheetUrl'] as String? ?? '',
      sectionKey: json['sectionKey'] as String? ?? '',
      sectionLabel: json['sectionLabel'] as String? ?? '',
      sequence: json['sequence'] as int? ?? 0,
      note: json['note'] as String? ?? '',
    );
  }
}

class LiturgicalCalendarSuggestionWriteDto {
  LiturgicalCalendarSuggestionWriteDto({
    required this.songId,
    required this.sectionKey,
    required this.sectionLabel,
    required this.sequence,
    this.note,
  });

  final String songId;
  final String sectionKey;
  final String sectionLabel;
  final int sequence;
  final String? note;

  Map<String, dynamic> toJson() => {
    'songId': songId,
    'sectionKey': sectionKey,
    'sectionLabel': sectionLabel,
    'sequence': sequence,
    'note': note,
  };
}

class UpsertLiturgicalCalendarDayPayload {
  UpsertLiturgicalCalendarDayPayload({
    this.language = 'Français',
    required this.title,
    required this.celebrationType,
    required this.liturgicalSeason,
    required this.liturgicalColor,
    this.firstReadingReference,
    this.firstReadingText,
    this.psalmReference,
    this.psalmText,
    this.secondReadingReference,
    this.secondReadingText,
    this.gospelReference,
    this.gospelText,
    this.readingsSummary,
    this.notes,
    this.requiredSections = const [],
    required this.suggestions,
  });

  final String language;
  final String title;
  final String celebrationType;
  final String liturgicalSeason;
  final String liturgicalColor;
  final String? firstReadingReference;
  final String? firstReadingText;
  final String? psalmReference;
  final String? psalmText;
  final String? secondReadingReference;
  final String? secondReadingText;
  final String? gospelReference;
  final String? gospelText;
  final String? readingsSummary;
  final String? notes;
  final List<String> requiredSections;
  final List<LiturgicalCalendarSuggestionWriteDto> suggestions;

  Map<String, dynamic> toJson() => {
    'language': language,
    'title': title,
    'celebrationType': celebrationType,
    'liturgicalSeason': liturgicalSeason,
    'liturgicalColor': liturgicalColor,
    'firstReadingReference': firstReadingReference,
    'firstReadingText': firstReadingText,
    'psalmReference': psalmReference,
    'psalmText': psalmText,
    'secondReadingReference': secondReadingReference,
    'secondReadingText': secondReadingText,
    'gospelReference': gospelReference,
    'gospelText': gospelText,
    'readingsSummary': readingsSummary,
    'notes': notes,
    'requiredSections': requiredSections,
    'suggestions': suggestions.map((item) => item.toJson()).toList(),
  };
}

class LiturgicalCalendarImportResultDto {
  LiturgicalCalendarImportResultDto({
    required this.createdCount,
    required this.updatedCount,
    required this.warningCount,
    this.warnings = const [],
  });

  final int createdCount;
  final int updatedCount;
  final int warningCount;
  final List<String> warnings;

  factory LiturgicalCalendarImportResultDto.fromJson(
    Map<String, dynamic> json,
  ) {
    return LiturgicalCalendarImportResultDto(
      createdCount: json['createdCount'] as int? ?? 0,
      updatedCount: json['updatedCount'] as int? ?? 0,
      warningCount: json['warningCount'] as int? ?? 0,
      warnings: ((json['warnings'] as List<dynamic>?) ?? []).cast<String>(),
    );
  }
}

class MassProgramItemDto {
  MassProgramItemDto({
    required this.id,
    required this.songId,
    required this.sectionKey,
    required this.sectionLabel,
    required this.sequence,
    required this.orderIndex,
    required this.songTitle,
    this.recommendationScore = 0,
    required this.selectionSource,
    required this.recommendationReasons,
    this.songComposer = '',
    this.keySignature = '',
    this.selectedSheetUrl = '',
  });

  final String id;
  final String songId;
  final String sectionKey;
  final String sectionLabel;
  final int sequence;
  final int orderIndex;
  final String songTitle;
  final String songComposer;
  final String keySignature;
  final String selectedSheetUrl;
  final double recommendationScore;
  final String selectionSource;
  final List<String> recommendationReasons;

  factory MassProgramItemDto.fromJson(Map<String, dynamic> json) {
    return MassProgramItemDto(
      id: json['id'] as String,
      songId: json['songId'] as String,
      sectionKey: json['sectionKey'] as String? ?? '',
      sectionLabel: json['sectionLabel'] as String? ?? '',
      sequence: json['sequence'] as int? ?? 0,
      orderIndex: json['orderIndex'] as int? ?? 0,
      songTitle: json['songTitle'] as String? ?? '',
      songComposer: json['songComposer'] as String? ?? '',
      keySignature: json['keySignature'] as String? ?? '',
      selectedSheetUrl: json['selectedSheetUrl'] as String? ?? '',
      recommendationScore:
          (json['recommendationScore'] as num?)?.toDouble() ?? 0,
      selectionSource: json['selectionSource'] as String? ?? '',
      recommendationReasons:
          ((json['recommendationReasons'] as List<dynamic>?) ?? [])
              .cast<String>(),
    );
  }
}

class MassProgramDto {
  MassProgramDto({
    required this.id,
    required this.title,
    required this.liturgicalSeason,
    required this.contextType,
    required this.primaryType,
    required this.status,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    required this.items,
    String? choirName,
    String? choirLogoUrl,
    String? location,
    String? displayDateLabel,
    String? celebrantName,
    String? themeName,
    this.rite = 'Roman',
    String? maestroNames,
    this.celebrationDateUtc,
    String? notes,
    this.archivedAtUtc,
    String? generatedPdfUrl,
    String? generatedZipUrl,
  }) : choirName = choirName ?? '',
       choirLogoUrl = choirLogoUrl ?? '',
       location = location ?? '',
       displayDateLabel = displayDateLabel ?? '',
       celebrantName = celebrantName ?? '',
       themeName = themeName ?? '',
       maestroNames = maestroNames ?? '',
       notes = notes ?? '',
       generatedPdfUrl = generatedPdfUrl ?? '',
       generatedZipUrl = generatedZipUrl ?? '';

  final String id;
  final String title;
  final String choirName;
  final String choirLogoUrl;
  final String location;
  final String displayDateLabel;
  final String celebrantName;
  final String themeName;
  final String rite;
  final String maestroNames;
  final DateTime? celebrationDateUtc;
  final String liturgicalSeason;
  final String contextType;
  final String primaryType;
  final String status;
  final String notes;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;
  final DateTime? archivedAtUtc;
  final String generatedPdfUrl;
  final String generatedZipUrl;
  final List<MassProgramItemDto> items;

  factory MassProgramDto.fromJson(Map<String, dynamic> json) {
    return MassProgramDto(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      choirName: json['choirName'] as String?,
      choirLogoUrl: json['choirLogoUrl'] as String?,
      location: json['location'] as String?,
      displayDateLabel: json['displayDateLabel'] as String?,
      celebrantName: json['celebrantName'] as String?,
      themeName: json['themeName'] as String?,
      rite: json['rite'] as String? ?? 'Roman',
      maestroNames: json['maestroNames'] as String?,
      celebrationDateUtc: json['celebrationDateUtc'] == null
          ? null
          : DateTime.parse(json['celebrationDateUtc'] as String),
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      contextType: json['contextType'] as String? ?? '',
      primaryType: json['primaryType'] as String? ?? '',
      status: json['status'] as String? ?? '',
      notes: json['notes'] as String?,
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
      archivedAtUtc: json['archivedAtUtc'] == null
          ? null
          : DateTime.parse(json['archivedAtUtc'] as String),
      generatedPdfUrl: json['generatedPdfUrl'] as String?,
      generatedZipUrl: json['generatedZipUrl'] as String?,
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map(
            (item) => MassProgramItemDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class MassProgramListItemDto {
  MassProgramListItemDto({
    required this.id,
    required this.title,
    required this.liturgicalSeason,
    required this.contextType,
    required this.primaryType,
    required this.status,
    required this.itemsCount,
    required this.updatedAtUtc,
    this.rite = 'Roman',
    this.celebrationDateUtc,
  });

  final String id;
  final String title;
  final String liturgicalSeason;
  final String contextType;
  final String primaryType;
  final String rite;
  final String status;
  final int itemsCount;
  final DateTime updatedAtUtc;
  final DateTime? celebrationDateUtc;

  factory MassProgramListItemDto.fromJson(Map<String, dynamic> json) {
    return MassProgramListItemDto(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      contextType: json['contextType'] as String? ?? '',
      primaryType: json['primaryType'] as String? ?? '',
      rite: json['rite'] as String? ?? 'Roman',
      status: json['status'] as String? ?? '',
      itemsCount: json['itemsCount'] as int? ?? 0,
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
      celebrationDateUtc: json['celebrationDateUtc'] == null
          ? null
          : DateTime.parse(json['celebrationDateUtc'] as String),
    );
  }
}

class MassProgramListDto {
  MassProgramListDto({required this.items, required this.total});

  final List<MassProgramListItemDto> items;
  final int total;

  factory MassProgramListDto.fromJson(Map<String, dynamic> json) {
    return MassProgramListDto(
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map(
            (item) => MassProgramListItemDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      total: json['total'] as int? ?? 0,
    );
  }
}

class MassProgramPayload {
  MassProgramPayload({
    this.title = '',
    this.choirName = '',
    this.choirLogoUrl = '',
    this.location = '',
    this.displayDateLabel = '',
    this.celebrantName = '',
    this.themeName = '',
    this.rite = 'Roman',
    this.maestroNames = '',
    this.celebrationDateUtc,
    required this.liturgicalSeason,
    required this.contextType,
    required this.primaryType,
    this.notes = '',
  });

  final String title;
  final String choirName;
  final String choirLogoUrl;
  final String location;
  final String displayDateLabel;
  final String celebrantName;
  final String themeName;
  final String rite;
  final String maestroNames;
  final DateTime? celebrationDateUtc;
  final String liturgicalSeason;
  final String contextType;
  final String primaryType;
  final String notes;

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'choirName': choirName,
      'choirLogoUrl': choirLogoUrl,
      'location': location,
      'displayDateLabel': displayDateLabel,
      'celebrantName': celebrantName,
      'themeName': themeName,
      'rite': rite,
      'maestroNames': maestroNames,
      'celebrationDateUtc': celebrationDateUtc?.toUtc().toIso8601String(),
      'liturgicalSeason': liturgicalSeason,
      'contextType': contextType,
      'primaryType': primaryType,
      'notes': notes,
    };
  }
}

class AddMassProgramItemPayload {
  AddMassProgramItemPayload({
    required this.songId,
    required this.sectionKey,
    required this.sectionLabel,
    this.recommendationScore = 0,
    this.selectionSource = '',
    this.reasons = const [],
    this.replaceExistingSection = false,
    this.keySignature = '',
    this.selectedSheetUrl = '',
  });

  final String songId;
  final String sectionKey;
  final String sectionLabel;
  final double recommendationScore;
  final String selectionSource;
  final List<String> reasons;
  final bool replaceExistingSection;
  final String keySignature;
  final String selectedSheetUrl;

  Map<String, dynamic> toJson() {
    return {
      'songId': songId,
      'sectionKey': sectionKey,
      'sectionLabel': sectionLabel,
      'keySignature': keySignature,
      'selectedSheetUrl': selectedSheetUrl,
      'recommendationScore': recommendationScore,
      'selectionSource': selectionSource,
      'reasons': reasons,
      'replaceExistingSection': replaceExistingSection,
    };
  }
}

class LiturgicalAdviceDto {
  LiturgicalAdviceDto({
    required this.code,
    required this.severity,
    required this.message,
  });

  final String code;
  final String severity;
  final String message;

  factory LiturgicalAdviceDto.fromJson(Map<String, dynamic> json) {
    return LiturgicalAdviceDto(
      code: json['code'] as String? ?? '',
      severity: json['severity'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class LiturgicalStructureDto {
  LiturgicalStructureDto({
    required this.liturgicalSeason,
    required this.contextType,
    required this.celebrationType,
    required this.rite,
    required this.advice,
    required this.sections,
    this.celebrationDateUtc,
  });

  final DateTime? celebrationDateUtc;
  final String liturgicalSeason;
  final String contextType;
  final String celebrationType;
  final String rite;
  final List<LiturgicalAdviceDto> advice;
  final List<LiturgicalStructureSectionDto> sections;

  factory LiturgicalStructureDto.fromJson(Map<String, dynamic> json) {
    return LiturgicalStructureDto(
      celebrationDateUtc: json['celebrationDateUtc'] == null
          ? null
          : DateTime.parse(json['celebrationDateUtc'] as String),
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      contextType: json['contextType'] as String? ?? '',
      celebrationType: json['celebrationType'] as String? ?? '',
      rite: json['rite'] as String? ?? 'Roman',
      advice: ((json['advice'] as List<dynamic>?) ?? [])
          .map(
            (item) => LiturgicalAdviceDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      sections: ((json['sections'] as List<dynamic>?) ?? [])
          .map(
            (item) => LiturgicalStructureSectionDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class LiturgicalStructureSectionDto {
  LiturgicalStructureSectionDto({
    required this.sectionKey,
    required this.sectionLabel,
    required this.isRequired,
    required this.isOptional,
    required this.isHidden,
    required this.isDiscouraged,
  });

  final String sectionKey;
  final String sectionLabel;
  final bool isRequired;
  final bool isOptional;
  final bool isHidden;
  final bool isDiscouraged;

  factory LiturgicalStructureSectionDto.fromJson(Map<String, dynamic> json) {
    return LiturgicalStructureSectionDto(
      sectionKey: json['sectionKey'] as String? ?? '',
      sectionLabel: json['sectionLabel'] as String? ?? '',
      isRequired: json['isRequired'] as bool? ?? false,
      isOptional: json['isOptional'] as bool? ?? false,
      isHidden: json['isHidden'] as bool? ?? false,
      isDiscouraged: json['isDiscouraged'] as bool? ?? false,
    );
  }
}

class SongRecommendationDto {
  SongRecommendationDto({
    required this.songId,
    required this.title,
    required this.liturgicalSeason,
    required this.songType,
    required this.difficultyLevel,
    required this.tags,
    required this.score,
    required this.isStronglyRecommended,
    required this.popularityScore,
    required this.reasons,
    required this.flags,
    this.composer = '',
    this.lyricsText = '',
    this.audioUrl = '',
    this.sheetUrl = '',
    this.sheetUrls = const [],
    this.lyricsFileUrl = '',
    this.keySignature = '',
  });

  final String songId;
  final String title;
  final String liturgicalSeason;
  final String songType;
  final String difficultyLevel;
  final List<String> tags;
  final double score;
  final bool isStronglyRecommended;
  final double popularityScore;
  final List<String> reasons;
  final List<String> flags;
  final String composer;
  final String lyricsText;
  final String audioUrl;
  final String sheetUrl;
  final List<String> sheetUrls;
  final String lyricsFileUrl;
  final String keySignature;

  factory SongRecommendationDto.fromJson(Map<String, dynamic> json) {
    return SongRecommendationDto(
      songId: json['songId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      songType: json['songType'] as String? ?? '',
      difficultyLevel: json['difficultyLevel'] as String? ?? '',
      tags: ((json['tags'] as List<dynamic>?) ?? []).cast<String>(),
      score: (json['score'] as num?)?.toDouble() ?? 0,
      isStronglyRecommended: json['isStronglyRecommended'] as bool? ?? false,
      popularityScore: ((json['popularityScore'] as num?) ?? 0).toDouble(),
      reasons: ((json['reasons'] as List<dynamic>?) ?? []).cast<String>(),
      flags: ((json['flags'] as List<dynamic>?) ?? []).cast<String>(),
      composer: json['composer'] as String? ?? '',
      lyricsText: json['lyricsText'] as String? ?? '',
      audioUrl: json['audioUrl'] as String? ?? '',
      sheetUrl: json['sheetUrl'] as String? ?? '',
      sheetUrls: ((json['sheetUrls'] as List<dynamic>?) ?? [])
          .whereType<String>()
          .where((value) => value.trim().isNotEmpty)
          .toList(growable: false),
      lyricsFileUrl: json['lyricsFileUrl'] as String? ?? '',
      keySignature: json['keySignature'] as String? ?? '',
    );
  }
}

class SongRecommendationListDto {
  SongRecommendationListDto({
    required this.items,
    required this.total,
    required this.advice,
  });

  final List<SongRecommendationDto> items;
  final int total;
  final List<LiturgicalAdviceDto> advice;

  factory SongRecommendationListDto.fromJson(Map<String, dynamic> json) {
    return SongRecommendationListDto(
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map(
            (item) => SongRecommendationDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      total: json['total'] as int? ?? 0,
      advice: ((json['advice'] as List<dynamic>?) ?? [])
          .map(
            (item) => LiturgicalAdviceDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class ProgramValidationIssueDto {
  ProgramValidationIssueDto({
    required this.severity,
    required this.message,
    required this.ruleCode,
  });

  final String severity;
  final String message;
  final String ruleCode;

  factory ProgramValidationIssueDto.fromJson(Map<String, dynamic> json) {
    return ProgramValidationIssueDto(
      severity: json['severity'] as String? ?? '',
      message: json['message'] as String? ?? '',
      ruleCode: json['ruleCode'] as String? ?? '',
    );
  }
}

class ProgramValidationDto {
  ProgramValidationDto({
    required this.isValid,
    required this.warnings,
    required this.errors,
  });

  final bool isValid;
  final List<ProgramValidationIssueDto> warnings;
  final List<ProgramValidationIssueDto> errors;

  factory ProgramValidationDto.fromJson(Map<String, dynamic> json) {
    return ProgramValidationDto(
      isValid: json['isValid'] as bool? ?? false,
      warnings: ((json['warnings'] as List<dynamic>?) ?? [])
          .map(
            (item) => ProgramValidationIssueDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      errors: ((json['errors'] as List<dynamic>?) ?? [])
          .map(
            (item) => ProgramValidationIssueDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class ProgramTemplateDto {
  ProgramTemplateDto({
    required this.id,
    required this.userId,
    required this.name,
    required this.sourceProgrammeId,
    required this.sourceProgrammeTitle,
    required this.liturgicalSeason,
    required this.contextType,
    required this.primaryType,
    required this.createdAtUtc,
    this.choirName = '',
    this.choirLogoUrl = '',
    this.location = '',
    this.displayDateLabel = '',
    this.celebrantName = '',
    this.themeName = '',
    this.celebrationDateUtc,
  });

  final String id;
  final String userId;
  final String name;
  final String sourceProgrammeId;
  final String sourceProgrammeTitle;
  final String liturgicalSeason;
  final String contextType;
  final String primaryType;
  final DateTime createdAtUtc;
  final String choirName;
  final String choirLogoUrl;
  final String location;
  final String displayDateLabel;
  final String celebrantName;
  final String themeName;
  final DateTime? celebrationDateUtc;

  factory ProgramTemplateDto.fromJson(Map<String, dynamic> json) {
    return ProgramTemplateDto(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      sourceProgrammeId: json['sourceProgrammeId'] as String? ?? '',
      sourceProgrammeTitle: json['sourceProgrammeTitle'] as String? ?? '',
      liturgicalSeason: json['liturgicalSeason'] as String? ?? '',
      contextType: json['contextType'] as String? ?? '',
      primaryType: json['primaryType'] as String? ?? '',
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      choirName: json['choirName'] as String,
      choirLogoUrl: json['choirLogoUrl'] as String,
      location: json['location'] as String,
      displayDateLabel: json['displayDateLabel'] as String,
      celebrantName: json['celebrantName'] as String,
      themeName: json['themeName'] as String,
      celebrationDateUtc: json['celebrationDateUtc'] == null
          ? null
          : DateTime.parse(json['celebrationDateUtc'] as String),
    );
  }
}

class ProgramTemplateListDto {
  ProgramTemplateListDto({required this.items, required this.total});

  final List<ProgramTemplateDto> items;
  final int total;

  factory ProgramTemplateListDto.fromJson(Map<String, dynamic> json) {
    return ProgramTemplateListDto(
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map(
            (item) => ProgramTemplateDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      total: json['total'] as int? ?? 0,
    );
  }
}

class SaveProgramTemplatePayload {
  SaveProgramTemplatePayload({required this.name});

  final String name;

  Map<String, dynamic> toJson() => {'name': name};
}

class CreateProgramFromTemplatePayload {
  CreateProgramFromTemplatePayload({
    this.includeSongs = true,
    this.title = '',
    this.choirName = '',
    this.celebrationDateUtc,
  });

  final bool includeSongs;
  final String title;
  final String choirName;
  final DateTime? celebrationDateUtc;

  Map<String, dynamic> toJson() {
    return {
      'includeSongs': includeSongs,
      'title': title,
      'choirName': choirName,
      'celebrationDateUtc': celebrationDateUtc?.toUtc().toIso8601String(),
    };
  }
}

class DuplicateProgramSectionsPayload {
  DuplicateProgramSectionsPayload({
    required this.sectionKeys,
    this.title = '',
    this.choirName = '',
    this.celebrationDateUtc,
  });

  final List<String> sectionKeys;
  final String title;
  final String choirName;
  final DateTime? celebrationDateUtc;

  Map<String, dynamic> toJson() {
    return {
      'sectionKeys': sectionKeys,
      'title': title,
      'choirName': choirName,
      'celebrationDateUtc': celebrationDateUtc?.toUtc().toIso8601String(),
    };
  }
}

class CreateProgramShareLinkPayload {
  CreateProgramShareLinkPayload({this.assetType = 'pdf', this.expiresInDays});

  final String assetType;
  final int? expiresInDays;

  Map<String, dynamic> toJson() {
    return {'assetType': assetType, 'expiresInDays': expiresInDays};
  }
}

class ProgramShareLinkDto {
  ProgramShareLinkDto({
    required this.id,
    required this.programId,
    required this.assetType,
    required this.publicUrl,
    required this.createdAtUtc,
    required this.expiresAtUtc,
  });

  final String id;
  final String programId;
  final String assetType;
  final String publicUrl;
  final DateTime createdAtUtc;
  final DateTime? expiresAtUtc;

  factory ProgramShareLinkDto.fromJson(Map<String, dynamic> json) {
    return ProgramShareLinkDto(
      id: json['id'] as String? ?? '',
      programId: json['programId'] as String? ?? '',
      assetType: json['assetType'] as String? ?? 'pdf',
      publicUrl: json['publicUrl'] as String? ?? '',
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'] as String),
    );
  }
}

class SocialAidRequestListDto {
  SocialAidRequestListDto({required this.items, required this.total});

  final List<SocialAidRequestListItemDto> items;
  final int total;

  factory SocialAidRequestListDto.fromJson(Map<String, dynamic> json) {
    return SocialAidRequestListDto(
      items: ((json['items'] as List<dynamic>?) ?? [])
          .map(
            (item) => SocialAidRequestListItemDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      total: json['total'] as int? ?? 0,
    );
  }
}

class SocialAidRequestListItemDto {
  SocialAidRequestListItemDto({
    required this.id,
    required this.category,
    required this.subject,
    this.requestedAmount,
    this.currency = 'CDF',
    this.urgency = 'Normale',
    required this.status,
    required this.createdByUserId,
    required this.requesterDisplayName,
    this.requesterEmail = '',
    required this.attachmentsCount,
    this.exceptionalContributionPeriodId,
    required this.submittedAtUtc,
    required this.updatedAtUtc,
  });

  final String id;
  final String category;
  final String subject;
  final num? requestedAmount;
  final String currency;
  final String urgency;
  final String status;
  final String createdByUserId;
  final String requesterDisplayName;
  final String requesterEmail;
  final int attachmentsCount;
  final String? exceptionalContributionPeriodId;
  final DateTime submittedAtUtc;
  final DateTime updatedAtUtc;

  factory SocialAidRequestListItemDto.fromJson(Map<String, dynamic> json) {
    return SocialAidRequestListItemDto(
      id: json['id'] as String,
      category: json['category'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      requestedAmount: json['requestedAmount'] as num,
      currency: json['currency'] as String? ?? 'CDF',
      urgency: json['urgency'] as String? ?? 'Normale',
      status: json['status'] as String? ?? '',
      createdByUserId: json['createdByUserId'] as String? ?? '',
      requesterDisplayName: json['requesterDisplayName'] as String? ?? '',
      requesterEmail: json['requesterEmail'] as String? ?? '',
      attachmentsCount: json['attachmentsCount'] as int? ?? 0,
      exceptionalContributionPeriodId:
          json['exceptionalContributionPeriodId'] as String?,
      submittedAtUtc: DateTime.parse(json['submittedAtUtc'] as String),
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
    );
  }
}

class SocialAidRequestDto {
  SocialAidRequestDto({
    required this.id,
    required this.category,
    required this.subject,
    required this.description,
    this.requestedAmount,
    this.currency = 'CDF',
    this.urgency = 'Normale',
    this.eventDateUtc,
    this.eventLocation = '',
    this.supportingDocumentSummary = '',
    this.decision,
    this.decisionAuthority,
    this.recommendedAmount,
    this.approvedAmount,
    this.collectedAmount,
    this.remittedAmount,
    this.exceptionalContributionPeriodId,
    required this.status,
    this.committeeNote = '',
    required this.createdByUserId,
    required this.requesterDisplayName,
    this.requesterEmail = '',
    required this.submittedAtUtc,
    this.reviewedAtUtc,
    this.closedAtUtc,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    required this.canManage,
    required this.canUploadAttachments,
    required this.canChangeStatus,
    required this.attachments,
    required this.auditEntries,
  });

  final String id;
  final String category;
  final String subject;
  final String description;
  final num? requestedAmount;
  final String currency;
  final String urgency;
  final DateTime? eventDateUtc;
  final String eventLocation;
  final String supportingDocumentSummary;
  final String? decision;
  final String? decisionAuthority;
  final num? recommendedAmount;
  final num? approvedAmount;
  final num? collectedAmount;
  final num? remittedAmount;
  final String? exceptionalContributionPeriodId;
  final String status;
  final String? committeeNote;
  final String createdByUserId;
  final String requesterDisplayName;
  final String requesterEmail;
  final DateTime submittedAtUtc;
  final DateTime? reviewedAtUtc;
  final DateTime? closedAtUtc;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;
  final bool canManage;
  final bool canUploadAttachments;
  final bool canChangeStatus;
  final List<SocialAidAttachmentDto> attachments;
  final List<SocialAidAuditEntryDto> auditEntries;

  factory SocialAidRequestDto.fromJson(Map<String, dynamic> json) {
    return SocialAidRequestDto(
      id: json['id'] as String,
      category: json['category'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      description: json['description'] as String? ?? '',
      requestedAmount: json['requestedAmount'] as num,
      currency: json['currency'] as String? ?? 'CDF',
      urgency: json['urgency'] as String? ?? 'Normale',
      eventDateUtc: json['eventDateUtc'] == null
          ? null
          : DateTime.tryParse(json['eventDateUtc'] as String),
      eventLocation: json['eventLocation'] as String? ?? '',
      supportingDocumentSummary:
          json['supportingDocumentSummary'] as String? ?? '',
      decision: json['decision'] as String?,
      decisionAuthority: json['decisionAuthority'] as String?,
      recommendedAmount: json['recommendedAmount'] as num?,
      approvedAmount: json['approvedAmount'] as num?,
      collectedAmount: json['collectedAmount'] as num?,
      remittedAmount: json['remittedAmount'] as num?,
      exceptionalContributionPeriodId:
          json['exceptionalContributionPeriodId'] as String?,
      status: json['status'] as String? ?? '',
      committeeNote: json['committeeNote'] as String? ?? '',
      createdByUserId: json['createdByUserId'] as String? ?? '',
      requesterDisplayName: json['requesterDisplayName'] as String? ?? '',
      requesterEmail: json['requesterEmail'] as String? ?? '',
      submittedAtUtc: DateTime.parse(json['submittedAtUtc'] as String),
      reviewedAtUtc: json['reviewedAtUtc'] == null
          ? null
          : DateTime.parse(json['reviewedAtUtc'] as String),
      closedAtUtc: json['closedAtUtc'] == null
          ? null
          : DateTime.parse(json['closedAtUtc'] as String),
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
      canManage: json['canManage'] as bool? ?? false,
      canUploadAttachments: json['canUploadAttachments'] as bool? ?? false,
      canChangeStatus: json['canChangeStatus'] as bool? ?? false,
      attachments: ((json['attachments'] as List<dynamic>?) ?? [])
          .map(
            (item) => SocialAidAttachmentDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      auditEntries: ((json['auditEntries'] as List<dynamic>?) ?? [])
          .map(
            (item) => SocialAidAuditEntryDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class SocialAidAttachmentDto {
  SocialAidAttachmentDto({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.contentType,
    required this.sizeBytes,
    required this.uploadedByUserId,
    required this.uploadedByDisplayName,
    required this.createdAtUtc,
  });

  final String id;
  final String fileName;
  final String fileUrl;
  final String contentType;
  final int sizeBytes;
  final String uploadedByUserId;
  final String uploadedByDisplayName;
  final DateTime createdAtUtc;

  factory SocialAidAttachmentDto.fromJson(Map<String, dynamic> json) {
    return SocialAidAttachmentDto(
      id: json['id'] as String,
      fileName: json['fileName'] as String? ?? '',
      fileUrl: json['fileUrl'] as String? ?? '',
      contentType: json['contentType'] as String? ?? '',
      sizeBytes: json['sizeBytes'] as int? ?? 0,
      uploadedByUserId: json['uploadedByUserId'] as String? ?? '',
      uploadedByDisplayName: json['uploadedByDisplayName'] as String? ?? '',
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
    );
  }
}

class SocialAidAuditEntryDto {
  SocialAidAuditEntryDto({
    required this.id,
    required this.action,
    this.fromStatus = '',
    this.toStatus = '',
    this.note = '',
    this.actorUserId = '',
    required this.actorDisplayName,
    required this.createdAtUtc,
  });

  final String id;
  final String action;
  final String fromStatus;
  final String toStatus;
  final String? note;
  final String actorUserId;
  final String actorDisplayName;
  final DateTime createdAtUtc;

  factory SocialAidAuditEntryDto.fromJson(Map<String, dynamic> json) {
    return SocialAidAuditEntryDto(
      id: json['id'] as String,
      action: json['action'] as String? ?? '',
      fromStatus: json['fromStatus'] as String? ?? '',
      toStatus: json['toStatus'] as String? ?? '',
      note: json['note'] as String? ?? '',
      actorUserId: json['actorUserId'] as String? ?? '',
      actorDisplayName: json['actorDisplayName'] as String? ?? '',
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
    );
  }
}

class CreateSocialAidRequestPayload {
  CreateSocialAidRequestPayload({
    required this.category,
    required this.subject,
    required this.description,
    this.requestedAmount,
    this.currency = 'CDF',
    this.urgency = 'Normale',
    this.eventDateUtc,
    this.eventLocation = '',
    this.supportingDocumentSummary = '',
  });

  final String category;
  final String subject;
  final String description;
  final num? requestedAmount;
  final String currency;
  final String urgency;
  final DateTime? eventDateUtc;
  final String eventLocation;
  final String supportingDocumentSummary;

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'subject': subject,
      'description': description,
      'requestedAmount': requestedAmount,
      'currency': currency,
      'urgency': urgency,
      'eventDateUtc': eventDateUtc?.toUtc().toIso8601String(),
      'eventLocation': eventLocation,
      'supportingDocumentSummary': supportingDocumentSummary,
    };
  }
}

class UpdateSocialAidStatusPayload {
  UpdateSocialAidStatusPayload({
    required this.status,
    this.committeeNote,
    this.decision,
    this.decisionAuthority,
    this.recommendedAmount,
    this.approvedAmount,
  });

  final String status;
  final String? committeeNote;
  final String? decision;
  final String? decisionAuthority;
  final num? recommendedAmount;
  final num? approvedAmount;

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'committeeNote': committeeNote,
      'decision': decision,
      'decisionAuthority': decisionAuthority,
      'recommendedAmount': recommendedAmount,
      'approvedAmount': approvedAmount,
    };
  }
}

class OpenExceptionalContributionPayload {
  OpenExceptionalContributionPayload({
    this.minimumContributionPerMember,
    this.currency = 'CDF',
    this.startsOn,
    this.endsOn,
    this.decisionAuthority = 'Comité Exécutif',
    this.note = '',
  });

  final num? minimumContributionPerMember;
  final String currency;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final String decisionAuthority;
  final String note;

  Map<String, dynamic> toJson() => {
    'minimumContributionPerMember': minimumContributionPerMember,
    'currency': currency,
    'startsOn': startsOn == null
        ? null
        : '${startsOn!.year.toString().padLeft(4, '0')}-${startsOn!.month.toString().padLeft(2, '0')}-${startsOn!.day.toString().padLeft(2, '0')}',
    'endsOn': endsOn == null
        ? null
        : '${endsOn!.year.toString().padLeft(4, '0')}-${endsOn!.month.toString().padLeft(2, '0')}-${endsOn!.day.toString().padLeft(2, '0')}',
    'decisionAuthority': decisionAuthority,
    'note': note,
  };
}

class CommunityOverviewDto {
  CommunityOverviewDto({
    required this.trainings,
    required this.activeContributionPeriods,
    required this.pendingContributionPayments,
    required this.announcements,
    required this.documents,
    required this.galleryAlbums,
    required this.openPolls,
    required this.studioProjects,
    required this.socialAidMessages,
    required this.publishedSongs,
    required this.draftPrograms,
    this.activeMembers = 0,
    this.pendingAccounts = 0,
    this.pendingSongs = 0,
    this.openSocialAidRequests = 0,
    this.recentMedia = 0,
    this.newMembers = 0,
  });

  final int trainings;
  final int activeContributionPeriods;
  final int pendingContributionPayments;
  final int announcements;
  final int documents;
  final int galleryAlbums;
  final int openPolls;
  final int studioProjects;
  final int socialAidMessages;
  final int publishedSongs;
  final int draftPrograms;
  final int activeMembers;
  final int pendingAccounts;
  final int pendingSongs;
  final int openSocialAidRequests;
  final int recentMedia;
  final int newMembers;

  factory CommunityOverviewDto.fromJson(Map<String, dynamic> json) {
    return CommunityOverviewDto(
      trainings: json['trainings'] as int? ?? 0,
      activeContributionPeriods: json['activeContributionPeriods'] as int? ?? 0,
      pendingContributionPayments:
          json['pendingContributionPayments'] as int? ?? 0,
      announcements: json['announcements'] as int? ?? 0,
      documents: json['documents'] as int? ?? 0,
      galleryAlbums: json['galleryAlbums'] as int? ?? 0,
      openPolls: json['openPolls'] as int? ?? 0,
      studioProjects: json['studioProjects'] as int? ?? 0,
      socialAidMessages: json['socialAidMessages'] as int? ?? 0,
      publishedSongs: json['publishedSongs'] as int? ?? 0,
      draftPrograms: json['draftPrograms'] as int? ?? 0,
      activeMembers: json['activeMembers'] as int? ?? 0,
      pendingAccounts: json['pendingAccounts'] as int? ?? 0,
      pendingSongs: json['pendingSongs'] as int? ?? 0,
      openSocialAidRequests: json['openSocialAidRequests'] as int? ?? 0,
      recentMedia: json['recentMedia'] as int? ?? 0,
      newMembers: json['newMembers'] as int? ?? 0,
    );
  }
}

class AdminPlatformOverviewDto {
  AdminPlatformOverviewDto({
    required this.overallStatus,
    required this.massProgramsCount,
    required this.pendingMigrationsCount,
    required this.recentPrograms,
    required this.recentAdministrativeActions,
  });

  final String overallStatus;
  final int massProgramsCount;
  final int pendingMigrationsCount;
  final List<AdminRecentProgramDto> recentPrograms;
  final List<AdminRecentActionDto> recentAdministrativeActions;

  factory AdminPlatformOverviewDto.fromJson(Map<String, dynamic> json) {
    return AdminPlatformOverviewDto(
      overallStatus: json['overallStatus'] as String? ?? 'Disponible',
      massProgramsCount: json['massProgramsCount'] as int? ?? 0,
      pendingMigrationsCount: json['pendingMigrationsCount'] as int? ?? 0,
      recentPrograms: ((json['recentPrograms'] as List<dynamic>?) ?? const [])
          .map(
            (item) => AdminRecentProgramDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      recentAdministrativeActions:
          ((json['recentAdministrativeActions'] as List<dynamic>?) ?? const [])
              .map(
                (item) => AdminRecentActionDto.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
    );
  }
}

class AdminRecentProgramDto {
  AdminRecentProgramDto({
    required this.title,
    required this.status,
    required this.createdByDisplayName,
    required this.updatedAtUtc,
  });

  final String title;
  final String status;
  final String createdByDisplayName;
  final DateTime updatedAtUtc;

  factory AdminRecentProgramDto.fromJson(Map<String, dynamic> json) {
    return AdminRecentProgramDto(
      title: json['title'] as String? ?? 'Programme liturgique',
      status: json['status'] as String? ?? 'Programme',
      createdByDisplayName:
          json['createdByDisplayName'] as String? ?? 'Membre Bomoko',
      updatedAtUtc:
          DateTime.tryParse(json['updatedAtUtc'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class AdminRecentActionDto {
  AdminRecentActionDto({
    required this.summary,
    required this.actorDisplayName,
    required this.occurredAtUtc,
  });

  final String summary;
  final String actorDisplayName;
  final DateTime occurredAtUtc;

  factory AdminRecentActionDto.fromJson(Map<String, dynamic> json) {
    return AdminRecentActionDto(
      summary: json['summary'] as String? ?? 'Action administrative',
      actorDisplayName:
          json['actorDisplayName'] as String? ?? 'Administration Bomoko',
      occurredAtUtc:
          DateTime.tryParse(json['occurredAtUtc'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class CommunityItemDto {
  CommunityItemDto({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.status,
    required this.category,
    required this.url,
    required this.createdAtUtc,
    this.count = 0,
    this.amount = 0,
    this.expiresAtUtc,
    this.comments = const [],
    this.year,
    this.version = '',
    this.accessRole = '',
    this.isPublished = true,
    this.isArchived = false,
    this.currency = 'CDF',
    this.remainingAmount = 0,
    this.paidAmount = 0,
    this.paymentMethod = '',
    this.reference = '',
    this.isOverdue = false,
    this.alert = '',
    this.liturgicalDecision = '',
    this.plannedAtUtc,
    this.contractFileUrl = '',
    this.publishedUrl = '',
    this.updatedAtUtc,
    this.audience = '',
    this.isPinned = false,
  });

  final String audience;
  final bool isPinned;
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String status;
  final String category;
  final String url;
  final DateTime createdAtUtc;
  final int count;
  final num amount;
  final DateTime? expiresAtUtc;
  final List<AnnouncementCommentDto> comments;
  final int? year;
  final String version;
  final String accessRole;
  final bool isPublished;
  final bool isArchived;
  final String currency;
  final num remainingAmount;
  final num paidAmount;
  final String paymentMethod;
  final String reference;
  final bool isOverdue;
  final String alert;
  final String liturgicalDecision;
  final DateTime? plannedAtUtc;
  final String contractFileUrl;
  final String publishedUrl;
  final DateTime? updatedAtUtc;

  factory CommunityItemDto.fromJson(Map<String, dynamic> json) {
    return CommunityItemDto(
      id: json['id'] as String? ?? '',
      audience: json['audience'] as String? ?? '',
      isPinned: json['isPinned'] as bool? ?? false,
      title: json['title'] as String? ?? json['label'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      description:
          json['description'] as String? ?? json['body'] as String? ?? '',
      status: json['status'] as String? ?? '',
      category:
          json['category'] as String? ??
          json['contributionType'] as String? ??
          '',
      url:
          json['url'] as String? ??
          json['fileUrl'] as String? ??
          json['proofUrl'] as String? ??
          '',
      createdAtUtc:
          DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      count: json['count'] as int? ?? 0,
      amount: json['amount'] as num? ?? 0,
      expiresAtUtc: DateTime.tryParse(
        (json['expiresAtUtc'] ?? json['dueDateUtc'] ?? json['endsOn'] ?? '')
            .toString(),
      ),
      comments: ((json['comments'] as List<dynamic>?) ?? const [])
          .map(
            (item) => AnnouncementCommentDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      year: json['year'] as int?,
      version: json['version'] as String? ?? '',
      accessRole: json['accessRole'] as String? ?? '',
      isPublished: json['isPublished'] as bool? ?? true,
      isArchived: json['isArchived'] as bool? ?? false,
      currency: json['currency'] as String? ?? 'CDF',
      remainingAmount: json['remainingAmount'] as num? ?? 0,
      paidAmount: json['paidAmount'] as num? ?? 0,
      paymentMethod: json['paymentMethod'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
      isOverdue: json['isOverdue'] as bool? ?? false,
      alert: json['alert'] as String? ?? '',
      liturgicalDecision: json['liturgicalDecision'] as String? ?? '',
      plannedAtUtc: DateTime.tryParse((json['plannedAtUtc'] ?? '').toString()),
      contractFileUrl: json['contractFileUrl'] as String? ?? '',
      publishedUrl: json['publishedUrl'] as String? ?? '',
      updatedAtUtc: DateTime.tryParse((json['updatedAtUtc'] ?? '').toString()),
    );
  }
}

class AnnouncementCommentDto {
  AnnouncementCommentDto({
    required this.id,
    required this.displayName,
    required this.body,
    required this.isHidden,
    required this.createdAtUtc,
  });

  final String id;
  final String displayName;
  final String body;
  final bool isHidden;
  final DateTime createdAtUtc;

  factory AnnouncementCommentDto.fromJson(Map<String, dynamic> json) =>
      AnnouncementCommentDto(
        id: json['id'] as String? ?? '',
        displayName: json['displayName'] as String? ?? 'Membre BOMOKO',
        body: json['body'] as String? ?? '',
        isHidden: json['isHidden'] as bool? ?? false,
        createdAtUtc:
            DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
}

class ContributionModuleDto {
  ContributionModuleDto({
    required this.periods,
    required this.payments,
    required this.paymentMethods,
    this.totalDue = 0,
    this.totalPaid = 0,
    this.totalOutstanding = 0,
    this.overdueCount = 0,
    this.pendingCount = 0,
    this.statusLabel = 'À consulter',
    this.currency = 'CDF',
  });

  final List<CommunityItemDto> periods;
  final List<CommunityItemDto> payments;
  final List<ContributionPaymentMethodDto> paymentMethods;
  final num totalDue;
  final num totalPaid;
  final num totalOutstanding;
  final int overdueCount;
  final int pendingCount;
  final String statusLabel;
  final String currency;

  factory ContributionModuleDto.fromJson(Map<String, dynamic> json) {
    return ContributionModuleDto(
      periods: ((json['periods'] as List<dynamic>?) ?? [])
          .map(
            (item) => CommunityItemDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      payments:
          ((json['memberPayments'] as List<dynamic>?) ??
                  (json['payments'] as List<dynamic>?) ??
                  [])
              .map(
                (item) => CommunityItemDto.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
      totalDue: json['totalDue'] as num? ?? 0,
      totalPaid: json['totalPaid'] as num? ?? 0,
      totalOutstanding: json['totalOutstanding'] as num? ?? 0,
      overdueCount: json['overdueCount'] as int? ?? 0,
      pendingCount: json['pendingCount'] as int? ?? 0,
      statusLabel: json['statusLabel'] as String? ?? 'À consulter',
      currency: json['currency'] as String? ?? 'CDF',
      paymentMethods: ((json['paymentMethods'] as List<dynamic>?) ?? [])
          .map(
            (item) => ContributionPaymentMethodDto.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class ContributionPaymentMethodDto {
  ContributionPaymentMethodDto({
    required this.id,
    required this.displayName,
    required this.providerName,
    required this.channel,
    required this.currency,
    required this.instructions,
    required this.isEnabled,
    required this.apiConfigured,
    this.checkoutBaseUrl = '',
    this.publicKey = '',
    this.callbackUrl = '',
    this.isTestMode = true,
  });

  final String id;
  final String displayName;
  final String providerName;
  final String channel;
  final String currency;
  final String instructions;
  final bool isEnabled;
  final bool apiConfigured;
  final String checkoutBaseUrl;
  final String publicKey;
  final String callbackUrl;
  final bool isTestMode;

  factory ContributionPaymentMethodDto.fromJson(Map<String, dynamic> json) {
    return ContributionPaymentMethodDto(
      id: json['id'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      providerName: json['providerName'] as String? ?? '',
      channel: json['channel'] as String? ?? '',
      currency: json['currency'] as String? ?? 'CDF',
      instructions: json['instructions'] as String? ?? '',
      isEnabled: json['isEnabled'] as bool? ?? true,
      apiConfigured: json['apiConfigured'] as bool? ?? false,
      checkoutBaseUrl: json['checkoutBaseUrl'] as String? ?? '',
      publicKey: json['publicKey'] as String? ?? '',
      callbackUrl: json['callbackUrl'] as String? ?? '',
      isTestMode: json['isTestMode'] as bool? ?? true,
    );
  }
}

class InitiateContributionPaymentPayload {
  InitiateContributionPaymentPayload({
    required this.periodId,
    required this.amount,
    required this.method,
    required this.returnUrl,
  });

  final String periodId;
  final num amount;
  final String method;
  final String returnUrl;

  Map<String, dynamic> toJson() => {
    'periodId': periodId,
    'amount': amount,
    'method': method,
    'returnUrl': returnUrl,
  };
}

class InitiateContributionPaymentResponseDto {
  InitiateContributionPaymentResponseDto({
    required this.paymentId,
    required this.providerName,
    required this.status,
    required this.checkoutUrl,
    required this.message,
  });

  final String paymentId;
  final String providerName;
  final String status;
  final String checkoutUrl;
  final String message;

  factory InitiateContributionPaymentResponseDto.fromJson(
    Map<String, dynamic> json,
  ) {
    return InitiateContributionPaymentResponseDto(
      paymentId: json['paymentId'] as String? ?? '',
      providerName: json['providerName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      checkoutUrl: json['checkoutUrl'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class UpsertContributionPaymentMethodPayload {
  UpsertContributionPaymentMethodPayload({
    required this.id,
    required this.displayName,
    required this.providerName,
    required this.channel,
    required this.currency,
    required this.checkoutBaseUrl,
    required this.publicKey,
    required this.apiKey,
    required this.isEnabled,
    required this.instructions,
    this.webhookSecret = '',
    this.callbackUrl = '',
    this.isTestMode = true,
  });

  final String id;
  final String displayName;
  final String providerName;
  final String channel;
  final String currency;
  final String checkoutBaseUrl;
  final String publicKey;
  final String apiKey;
  final bool isEnabled;
  final String instructions;
  final String webhookSecret;
  final String callbackUrl;
  final bool isTestMode;

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'providerName': providerName,
    'channel': channel,
    'currency': currency,
    'checkoutBaseUrl': checkoutBaseUrl,
    'publicKey': publicKey,
    'apiKey': apiKey,
    'isEnabled': isEnabled,
    'instructions': instructions,
    'webhookSecret': webhookSecret,
    'callbackUrl': callbackUrl,
    'isTestMode': isTestMode,
  };
}

class SubmitContributionPaymentPayload {
  SubmitContributionPaymentPayload({
    required this.periodId,
    required this.amount,
    required this.proofUrl,
    required this.paymentMethod,
  });

  final String periodId;
  final num amount;
  final String proofUrl;
  final String paymentMethod;

  Map<String, dynamic> toJson() => {
    'periodId': periodId,
    'amount': amount,
    'proofUrl': proofUrl,
    'paymentMethod': paymentMethod,
  };
}

class UpsertAnnouncementPayload {
  UpsertAnnouncementPayload({
    required this.title,
    required this.body,
    required this.category,
    required this.audience,
    required this.isPinned,
    required this.isPublished,
    required this.durationDays,
  });

  final String title;
  final String body;
  final String category;
  final String audience;
  final bool isPinned;
  final bool isPublished;
  final int durationDays;

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'category': category,
    'audience': audience,
    'isPinned': isPinned,
    'isPublished': isPublished,
    'durationDays': durationDays,
  };
}

class PollDto {
  PollDto({
    required this.id,
    required this.question,
    required this.audience,
    required this.isOpen,
    required this.isArchived,
    required this.allowMultipleVotes,
    required this.resultsVisible,
    required this.createdAtUtc,
    this.closesAtUtc,
    required this.options,
    this.hasVoted = false,
    this.questions = const [],
  });

  final String id;
  final String question;
  final String audience;
  final bool isOpen;
  final bool isArchived;
  final bool allowMultipleVotes;
  final bool resultsVisible;
  final DateTime createdAtUtc;
  final DateTime? closesAtUtc;
  final List<PollOptionDto> options;
  final bool hasVoted;
  final List<PollQuestionDto> questions;

  factory PollDto.fromJson(Map<String, dynamic> json) => PollDto(
    id: json['id'] as String? ?? '',
    question: json['question'] as String? ?? '',
    audience: json['audience'] as String? ?? '',
    isOpen: json['isOpen'] as bool? ?? false,
    isArchived: json['isArchived'] as bool? ?? false,
    allowMultipleVotes: json['allowMultipleVotes'] as bool? ?? false,
    resultsVisible: json['resultsVisible'] as bool? ?? false,
    createdAtUtc:
        DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    closesAtUtc: DateTime.tryParse(json['closesAtUtc'] as String? ?? ''),
    options: ((json['options'] as List<dynamic>?) ?? [])
        .map(
          (item) =>
              PollOptionDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    hasVoted: json['hasVoted'] as bool? ?? false,
    questions: ((json['questions'] as List<dynamic>?) ?? const [])
        .map(
          (item) =>
              PollQuestionDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
  );
}

class PollQuestionDto {
  const PollQuestionDto({
    required this.id,
    required this.text,
    required this.allowMultipleSelections,
    required this.displayOrder,
    required this.options,
    required this.selectedOptionIds,
  });

  final String id;
  final String text;
  final bool allowMultipleSelections;
  final int displayOrder;
  final List<PollOptionDto> options;
  final List<String> selectedOptionIds;

  factory PollQuestionDto.fromJson(
    Map<String, dynamic> json,
  ) => PollQuestionDto(
    id: json['id'] as String? ?? '',
    text: json['text'] as String? ?? '',
    allowMultipleSelections: json['allowMultipleSelections'] as bool? ?? false,
    displayOrder: json['displayOrder'] as int? ?? 0,
    options: ((json['options'] as List<dynamic>?) ?? const [])
        .map(
          (item) =>
              PollOptionDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    selectedOptionIds:
        ((json['selectedOptionIds'] as List<dynamic>?) ?? const [])
            .map((item) => item.toString())
            .toList(),
  );
}

class PollOptionDto {
  PollOptionDto({required this.id, required this.label, required this.votes});

  final String id;
  final String? label;
  final int votes;

  factory PollOptionDto.fromJson(Map<String, dynamic> json) => PollOptionDto(
    id: json['id'] as String? ?? '',
    label: json['label'] as String? ?? '',
    votes: json['votes'] as int? ?? 0,
  );
}

class UpsertTrainingPayload {
  UpsertTrainingPayload({
    required this.title,
    required this.level,
    required this.summary,
    required this.contentUrl,
    required this.contentType,
    required this.quizQuestion,
    required this.quizAnswer,
    required this.attestationEnabled,
    required this.isPublished,
    this.sessionDateUtc,
    this.isPaid = false,
    this.price = 0,
    this.currency = 'CDF',
  });

  final String title;
  final String level;
  final String summary;
  final String contentUrl;
  final String contentType;
  final String quizQuestion;
  final String quizAnswer;
  final bool attestationEnabled;
  final bool isPublished;
  final DateTime? sessionDateUtc;
  final bool isPaid;
  final double price;
  final String currency;

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': summary,
    'objective': summary,
    'difficultyLevel': level,
    'category': contentType,
    'theme': '',
    'estimatedDurationMinutes': 60,
    'coverImageUrl': contentUrl,
    'trainer': '',
    'prerequisites': '',
    'targetSkills': '',
    'status': isPublished ? 'Publiée' : 'Brouillon',
    'attestationEnabled': attestationEnabled,
    'isPaid': isPaid,
    'price': price,
    'currency': currency,
  };
}

class TrainingPathDto {
  const TrainingPathDto({
    required this.id,
    required this.title,
    required this.description,
    required this.difficultyLevel,
    required this.category,
    required this.progressPercentage,
    required this.memberStatus,
    required this.partCount,
    required this.chapterCount,
    this.isPaid = false,
    this.price = 0,
    this.currency = 'CDF',
    this.paymentStatus = 'Non requis',
    this.coverImageUrl = '',
    this.minutes = 0,
    this.trainer = '',
  });

  final String id;
  final String title;
  final String description;
  final String difficultyLevel;
  final String category;
  final int progressPercentage;
  final String memberStatus;
  final int partCount;
  final int chapterCount;
  final bool isPaid;
  final double price;
  final String currency;
  final String paymentStatus;
  final int minutes;
  final String trainer;
  final String coverImageUrl;

  factory TrainingPathDto.fromJson(Map<String, dynamic> json) =>
      TrainingPathDto(
        id: json['id'] as String? ?? '',
        minutes: (json['estimatedDurationMinutes'] as num?)?.round() ?? 0,
        trainer: json['trainer'] as String? ?? '',
        title: json['title'] as String? ?? 'Formation',
        description: json['description'] as String? ?? '',
        difficultyLevel: json['difficultyLevel'] as String? ?? 'Non renseigné',
        category: json['category'] as String? ?? 'Formation',
        progressPercentage: (json['progressPercentage'] as num?)?.round() ?? 0,
        memberStatus: json['memberStatus'] as String? ?? 'Non commencée',
        partCount: (json['partCount'] as num?)?.round() ?? 0,
        chapterCount: (json['chapterCount'] as num?)?.round() ?? 0,
        isPaid: json['isPaid'] as bool? ?? false,
        price: (json['price'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'CDF',
        paymentStatus: json['paymentStatus'] as String? ?? 'Non requis',
        coverImageUrl: json['coverImageUrl'] as String? ?? '',
      );
}

class UpdateTrainingPublicationPayload {
  UpdateTrainingPublicationPayload({
    required this.isPublished,
    required this.isArchived,
    this.sessionDateUtc,
  });

  final bool isPublished;
  final bool isArchived;
  final DateTime? sessionDateUtc;

  Map<String, dynamic> toJson() => {
    'isPublished': isPublished,
    'isArchived': isArchived,
    'sessionDateUtc': sessionDateUtc?.toUtc().toIso8601String(),
  };
}

class UpsertContributionPeriodPayload {
  UpsertContributionPeriodPayload({
    required this.label,
    required this.amountDue,
    required this.startsOn,
    required this.endsOn,
    required this.isActive,
    this.contributionType = 'Cotisation mensuelle',
    this.frequency = 'Mensuelle',
    this.currency = 'CDF',
    this.status = 'Ouverte',
    this.description = '',
    this.socialAidRequestId,
    this.decisionAuthority = '',
    this.minimumContributionPerMember,
  });

  final String? label;
  final num amountDue;
  final DateTime startsOn;
  final DateTime endsOn;
  final bool isActive;
  final String contributionType;
  final String frequency;
  final String currency;
  final String status;
  final String description;
  final String? socialAidRequestId;
  final String decisionAuthority;
  final num? minimumContributionPerMember;

  Map<String, dynamic> toJson() => {
    'label': label,
    'amountDue': amountDue,
    'startsOn': _dateOnly(startsOn),
    'endsOn': _dateOnly(endsOn),
    'isActive': isActive,
    'contributionType': contributionType,
    'frequency': frequency,
    'currency': currency,
    'status': status,
    'description': description,
    'socialAidRequestId': socialAidRequestId,
    'decisionAuthority': decisionAuthority,
    'minimumContributionPerMember': minimumContributionPerMember,
  };

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

class UpdateContributionPaymentStatusPayload {
  UpdateContributionPaymentStatusPayload({required this.status, this.note});

  final String status;
  final String? note;

  Map<String, dynamic> toJson() => {'status': status, 'treasurerNote': note};
}

class FinancialOperationDto {
  FinancialOperationDto({
    required this.id,
    required this.direction,
    required this.category,
    required this.description,
    required this.amount,
    required this.currency,
    required this.occurredAtUtc,
    required this.status,
    this.beneficiary = '',
    this.paymentMethod = '',
    this.reference = '',
    this.proofUrl = '',
    this.comment = '',
    this.socialAidRequestId,
    this.contributionPeriodId,
    this.treasurerValidated = false,
    this.presidentValidated = false,
  });

  final String id;
  final String direction;
  final String category;
  final String description;
  final num amount;
  final String currency;
  final DateTime occurredAtUtc;
  final String status;
  final String beneficiary;
  final String paymentMethod;
  final String reference;
  final String proofUrl;
  final String comment;
  final String? socialAidRequestId;
  final String? contributionPeriodId;
  final bool treasurerValidated;
  final bool presidentValidated;

  factory FinancialOperationDto.fromJson(Map<String, dynamic> json) =>
      FinancialOperationDto(
        id: json['id'] as String? ?? '',
        direction: json['direction'] as String? ?? 'Expense',
        category: json['category'] as String? ?? '',
        description: json['description'] as String? ?? '',
        amount: json['amount'] as num? ?? 0,
        currency: json['currency'] as String? ?? 'CDF',
        occurredAtUtc:
            DateTime.tryParse(json['occurredAtUtc'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        status: json['status'] as String? ?? '',
        beneficiary: json['beneficiary'] as String? ?? '',
        paymentMethod: json['paymentMethod'] as String? ?? '',
        reference: json['reference'] as String? ?? '',
        proofUrl: json['proofUrl'] as String? ?? '',
        comment: json['comment'] as String? ?? '',
        socialAidRequestId: json['socialAidRequestId'] as String?,
        contributionPeriodId: json['contributionPeriodId'] as String?,
        treasurerValidated: json['treasurerValidated'] as bool? ?? false,
        presidentValidated: json['presidentValidated'] as bool? ?? false,
      );
}

class FinanceDashboardDto {
  FinanceDashboardDto({
    required this.contributionsExpected,
    required this.contributionsCollected,
    required this.socialCollectionsCollected,
    required this.expensesValidated,
    required this.pendingPaymentProofs,
    required this.pendingExpenses,
    required this.membersAtRisk,
    required this.recentOperations,
  });

  final num contributionsExpected;
  final num contributionsCollected;
  final num socialCollectionsCollected;
  final num expensesValidated;
  final int pendingPaymentProofs;
  final int pendingExpenses;
  final int membersAtRisk;
  final List<FinancialOperationDto> recentOperations;

  factory FinanceDashboardDto.fromJson(Map<String, dynamic> json) =>
      FinanceDashboardDto(
        contributionsExpected: json['contributionsExpected'] as num? ?? 0,
        contributionsCollected: json['contributionsCollected'] as num? ?? 0,
        socialCollectionsCollected:
            json['socialCollectionsCollected'] as num? ?? 0,
        expensesValidated: json['expensesValidated'] as num? ?? 0,
        pendingPaymentProofs: json['pendingPaymentProofs'] as int? ?? 0,
        pendingExpenses: json['pendingExpenses'] as int? ?? 0,
        membersAtRisk: json['membersAtRisk'] as int? ?? 0,
        recentOperations: ((json['recentOperations'] as List<dynamic>?) ?? [])
            .map(
              (item) => FinancialOperationDto.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(),
      );
}

class CreateFinancialOperationPayload {
  CreateFinancialOperationPayload({
    required this.direction,
    required this.category,
    required this.description,
    required this.amount,
    this.currency = 'CDF',
    this.occurredAtUtc,
    this.beneficiary = '',
    this.paymentMethod = 'Mobile money',
    this.reference = '',
    this.proofUrl = '',
    this.comment = '',
    this.socialAidRequestId,
    this.contributionPeriodId,
  });

  final String direction;
  final String category;
  final String description;
  final num amount;
  final String currency;
  final DateTime? occurredAtUtc;
  final String beneficiary;
  final String paymentMethod;
  final String reference;
  final String proofUrl;
  final String comment;
  final String? socialAidRequestId;
  final String? contributionPeriodId;

  Map<String, dynamic> toJson() => {
    'direction': direction,
    'category': category,
    'description': description,
    'amount': amount,
    'currency': currency,
    'occurredAtUtc': occurredAtUtc?.toUtc().toIso8601String(),
    'beneficiary': beneficiary,
    'paymentMethod': paymentMethod,
    'reference': reference,
    'proofUrl': proofUrl,
    'comment': comment,
    'socialAidRequestId': socialAidRequestId,
    'contributionPeriodId': contributionPeriodId,
  };
}

class UpdateFinancialOperationStatusPayload {
  UpdateFinancialOperationStatusPayload({
    required this.status,
    this.comment = '',
  });

  final String status;
  final String comment;

  Map<String, dynamic> toJson() => {'status': status, 'comment': comment};
}

class UpsertDocumentPayload {
  UpsertDocumentPayload({
    required this.title,
    required this.category,
    required this.year,
    required this.version,
    required this.fileUrl,
    required this.accessRole,
    required this.isArchived,
    required this.isPublished,
  });

  final String title;
  final String category;
  final int year;
  final String version;
  final String fileUrl;
  final String accessRole;
  final bool isArchived;
  final bool isPublished;

  Map<String, dynamic> toJson() => {
    'title': title,
    'category': category,
    'year': year,
    'version': version,
    'fileUrl': fileUrl,
    'accessRole': accessRole,
    'isArchived': isArchived,
    'isPublished': isPublished,
  };
}

class UpsertGalleryAlbumPayload {
  UpsertGalleryAlbumPayload({
    required this.title,
    required this.eventName,
    required this.coverUrl,
    required this.isFeatured,
    this.isArchived = false,
    this.sortOrder = 0,
    this.eventDateUtc,
    this.description = '',
    this.location = '',
    this.category = 'Autre',
    this.visibility = 'Public',
    this.status = 'Publié',
  });

  final String title;
  final String eventName;
  final String coverUrl;
  final bool isFeatured;
  final bool isArchived;
  final int sortOrder;
  final DateTime? eventDateUtc;
  final String description;
  final String location;
  final String category;
  final String visibility;
  final String status;

  Map<String, dynamic> toJson() => {
    'title': title,
    'eventName': eventName,
    'coverUrl': coverUrl,
    'isFeatured': isFeatured,
    'isArchived': isArchived,
    'sortOrder': sortOrder,
    'eventDateUtc': eventDateUtc?.toUtc().toIso8601String(),
    'description': description,
    'location': location,
    'category': category,
    'visibility': visibility,
    'status': status,
  };
}

class UpsertGalleryMediaPayload {
  UpsertGalleryMediaPayload({
    required this.albumId,
    required this.title,
    required this.mediaType,
    required this.mediaUrl,
    required this.sortOrder,
    this.isHidden = false,
    this.description = '',
    this.thumbnailUrl = '',
    this.eventName = '',
    this.credit = '',
    this.eventDateUtc,
    this.visibility = 'Public',
    this.status = 'Publié',
    this.isFeatured = false,
    this.allowDownload = true,
    this.allowLike = true,
    this.allowShare = true,
  });

  final String albumId;
  final String title;
  final String mediaType;
  final String mediaUrl;
  final int sortOrder;
  final bool isHidden;
  final String description;
  final String thumbnailUrl;
  final String eventName;
  final String credit;
  final DateTime? eventDateUtc;
  final String visibility;
  final String status;
  final bool isFeatured;
  final bool allowDownload;
  final bool allowLike;
  final bool allowShare;

  Map<String, dynamic> toJson() => {
    'albumId': albumId,
    'title': title,
    'mediaType': mediaType,
    'mediaUrl': mediaUrl,
    'sortOrder': sortOrder,
    'isHidden': isHidden,
    'description': description,
    'thumbnailUrl': thumbnailUrl,
    'eventName': eventName,
    'credit': credit,
    'eventDateUtc': eventDateUtc?.toUtc().toIso8601String(),
    'visibility': visibility,
    'status': status,
    'isFeatured': isFeatured,
    'allowDownload': allowDownload,
    'allowLike': allowLike,
    'allowShare': allowShare,
  };
}

class GalleryMediaDto {
  GalleryMediaDto({
    required this.id,
    required this.albumId,
    required this.albumTitle,
    required this.title,
    required this.description,
    required this.mediaType,
    required this.mediaUrl,
    required this.thumbnailUrl,
    required this.eventName,
    required this.allowDownload,
    required this.allowLike,
    required this.allowShare,
    required this.viewCount,
    required this.likeCount,
    required this.downloadCount,
    required this.createdAtUtc,
    this.eventDateUtc,
    this.visibility = 'Public',
    this.status = 'Publié',
    this.credit = '',
    this.isFeatured = false,
    this.sortOrder = 0,
  });

  final String id;
  final String albumId;
  final String albumTitle;
  final String title;
  final String description;
  final String mediaType;
  final String mediaUrl;
  final String thumbnailUrl;
  final String eventName;
  final bool allowDownload;
  final bool allowLike;
  final bool allowShare;
  final int viewCount;
  final int likeCount;
  final int downloadCount;
  final DateTime createdAtUtc;
  final DateTime? eventDateUtc;
  final String visibility;
  final String status;
  final String credit;
  final bool isFeatured;
  final int sortOrder;

  factory GalleryMediaDto.fromJson(Map<String, dynamic> json) =>
      GalleryMediaDto(
        id: json['id'] as String? ?? '',
        albumId: json['albumId'] as String? ?? '',
        albumTitle: json['albumTitle'] as String? ?? 'Album Bomoko',
        title: json['title'] as String? ?? 'Média Bomoko',
        description: json['description'] as String? ?? '',
        mediaType: json['mediaType'] as String? ?? 'Image',
        mediaUrl: json['mediaUrl'] as String? ?? '',
        thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
        eventName: json['eventName'] as String? ?? '',
        allowDownload: json['allowDownload'] as bool? ?? true,
        allowLike: json['allowLike'] as bool? ?? true,
        allowShare: json['allowShare'] as bool? ?? true,
        viewCount: json['viewCount'] as int? ?? 0,
        likeCount: json['likeCount'] as int? ?? 0,
        downloadCount: json['downloadCount'] as int? ?? 0,
        createdAtUtc:
            DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ??
            DateTime.now(),
        eventDateUtc: json['eventDateUtc'] == null
            ? null
            : DateTime.tryParse(json['eventDateUtc'] as String),
        visibility: json['visibility'] as String? ?? 'Public',
        status: json['status'] as String? ?? 'Publié',
        credit: json['credit'] as String? ?? '',
        isFeatured: json['isFeatured'] as bool? ?? false,
        sortOrder: json['sortOrder'] as int? ?? 0,
      );
}

class GalleryMediaPageDto {
  GalleryMediaPageDto({
    required this.items,
    required this.page,
    required this.totalCount,
    required this.totalPages,
  });

  final List<GalleryMediaDto> items;
  final int page;
  final int totalCount;
  final int totalPages;

  factory GalleryMediaPageDto.fromJson(
    Map<String, dynamic> json,
  ) => GalleryMediaPageDto(
    items: ((json['items'] as List<dynamic>?) ?? const [])
        .map(
          (item) =>
              GalleryMediaDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    page: json['page'] as int? ?? 1,
    totalCount: json['totalCount'] as int? ?? 0,
    totalPages: json['totalPages'] as int? ?? 1,
  );
}

class CreatePollPayload {
  CreatePollPayload({
    required this.question,
    required this.audience,
    required this.resultsVisible,
    required this.options,
    this.allowMultipleVotes = false,
    this.closesAtUtc,
    this.questions = const [],
  });

  final String question;
  final String audience;
  final bool resultsVisible;
  final List<String> options;
  final bool allowMultipleVotes;
  final DateTime? closesAtUtc;
  final List<UpsertPollQuestionPayload> questions;

  Map<String, dynamic> toJson() => {
    'question': question,
    'audience': audience,
    'resultsVisible': resultsVisible,
    'allowMultipleVotes': allowMultipleVotes,
    'options': options,
    'closesAtUtc': closesAtUtc?.toUtc().toIso8601String(),
    'questions': questions.map((item) => item.toJson()).toList(),
  };
}

class UpsertPollQuestionPayload {
  const UpsertPollQuestionPayload({
    required this.text,
    required this.allowMultipleSelections,
    required this.options,
  });

  final String text;
  final bool allowMultipleSelections;
  final List<String> options;

  Map<String, dynamic> toJson() => {
    'text': text,
    'allowMultipleSelections': allowMultipleSelections,
    'options': options,
  };
}

class UpdatePollPayload {
  UpdatePollPayload({
    required this.question,
    required this.audience,
    required this.isOpen,
    required this.isArchived,
    required this.allowMultipleVotes,
    required this.resultsVisible,
    required this.options,
    this.closesAtUtc,
    this.questions = const [],
  });

  final String question;
  final String audience;
  final bool isOpen;
  final bool isArchived;
  final bool allowMultipleVotes;
  final bool resultsVisible;
  final List<String> options;
  final DateTime? closesAtUtc;
  final List<UpsertPollQuestionPayload> questions;

  Map<String, dynamic> toJson() => {
    'question': question,
    'audience': audience,
    'isOpen': isOpen,
    'isArchived': isArchived,
    'allowMultipleVotes': allowMultipleVotes,
    'resultsVisible': resultsVisible,
    'options': options,
    'closesAtUtc': closesAtUtc?.toUtc().toIso8601String(),
    'questions': questions.map((item) => item.toJson()).toList(),
  };
}

class UpdatePollStatusPayload {
  UpdatePollStatusPayload({required this.isOpen, required this.isArchived});

  final bool isOpen;
  final bool isArchived;

  Map<String, dynamic> toJson() => {'isOpen': isOpen, 'isArchived': isArchived};
}

class UpsertStudioProjectPayload {
  UpsertStudioProjectPayload({
    required this.title,
    required this.choirName,
    required this.description,
    required this.projectFileUrl,
  });

  final String title;
  final String choirName;
  final String description;
  final String projectFileUrl;

  Map<String, dynamic> toJson() => {
    'title': title,
    'choirName': choirName,
    'description': description,
    'projectFileUrl': projectFileUrl,
  };
}

class UpdateStudioProjectStatusPayload {
  UpdateStudioProjectStatusPayload({
    required this.status,
    required this.liturgicalDecision,
    required this.contractFileUrl,
    this.publishedUrl = '',
    this.contractSignedAtUtc,
    this.publishedAtUtc,
    this.archivedAtUtc,
    this.plannedAtUtc,
  });

  final String status;
  final String liturgicalDecision;
  final String contractFileUrl;
  final String publishedUrl;
  final DateTime? contractSignedAtUtc;
  final DateTime? publishedAtUtc;
  final DateTime? archivedAtUtc;
  final DateTime? plannedAtUtc;

  Map<String, dynamic> toJson() => {
    'status': status,
    'liturgicalDecision': liturgicalDecision,
    'contractFileUrl': contractFileUrl,
    'publishedUrl': publishedUrl,
    'contractSignedAtUtc': contractSignedAtUtc?.toUtc().toIso8601String(),
    'publishedAtUtc': publishedAtUtc?.toUtc().toIso8601String(),
    'archivedAtUtc': archivedAtUtc?.toUtc().toIso8601String(),
    'plannedAtUtc': plannedAtUtc?.toUtc().toIso8601String(),
  };
}

class SongBookSummaryDto {
  const SongBookSummaryDto({
    required this.id,
    required this.title,
    required this.edition,
    required this.publisher,
    required this.description,
    required this.fileUrl,
    required this.fileName,
    required this.mimeType,
    required this.status,
    required this.extractionMethod,
    required this.extractionWarnings,
    required this.pageCount,
    required this.progressPercent,
    required this.progressStage,
    required this.importError,
    required this.entryCount,
    required this.validatedEntryCount,
    required this.createdByDisplayName,
    required this.createdAtUtc,
  });

  final String id;
  final String title;
  final String edition;
  final String publisher;
  final String description;
  final String fileUrl;
  final String fileName;
  final String mimeType;
  final String status;
  final String extractionMethod;
  final List<String> extractionWarnings;
  final int pageCount;
  final int progressPercent;
  final String progressStage;
  final String importError;
  final int entryCount;
  final int validatedEntryCount;
  final String createdByDisplayName;
  final DateTime createdAtUtc;

  factory SongBookSummaryDto.fromJson(
    Map<String, dynamic> json,
  ) => SongBookSummaryDto(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    edition: json['edition'] as String? ?? '',
    publisher: json['publisher'] as String? ?? '',
    description: json['description'] as String? ?? '',
    fileUrl: json['fileUrl'] as String? ?? '',
    fileName: json['fileName'] as String? ?? '',
    mimeType: json['mimeType'] as String? ?? '',
    status: json['status'] as String? ?? '',
    extractionMethod: json['extractionMethod'] as String? ?? '',
    extractionWarnings: ((json['extractionWarnings'] as List<dynamic>?) ?? [])
        .whereType<String>()
        .toList(),
    pageCount: (json['pageCount'] as num?)?.toInt() ?? 0,
    progressPercent: (json['progressPercent'] as num?)?.toInt() ?? 100,
    progressStage: json['progressStage'] as String? ?? '',
    importError: json['importError'] as String? ?? '',
    entryCount: (json['entryCount'] as num?)?.toInt() ?? 0,
    validatedEntryCount: (json['validatedEntryCount'] as num?)?.toInt() ?? 0,
    createdByDisplayName: json['createdByDisplayName'] as String? ?? '',
    createdAtUtc:
        DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );
}

class SongBookCandidateDto {
  const SongBookCandidateDto({
    required this.songId,
    required this.title,
    required this.composer,
    required this.score,
  });

  final String songId;
  final String title;
  final String composer;
  final double score;

  factory SongBookCandidateDto.fromJson(Map<String, dynamic> json) =>
      SongBookCandidateDto(
        songId: json['songId'] as String? ?? '',
        title: json['title'] as String? ?? '',
        composer: json['composer'] as String? ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0,
      );
}

class SongBookEntryDto {
  const SongBookEntryDto({
    required this.id,
    required this.extractedTitle,
    required this.composer,
    required this.firstLine,
    required this.language,
    required this.lyricsText,
    required this.structuredLyricsText,
    required this.startPage,
    required this.endPage,
    required this.status,
    required this.matchedSongId,
    required this.candidates,
  });

  final String id;
  final String extractedTitle;
  final String composer;
  final String firstLine;
  final String language;
  final String lyricsText;
  final String structuredLyricsText;
  final int startPage;
  final int endPage;
  final String status;
  final String matchedSongId;
  final List<SongBookCandidateDto> candidates;

  factory SongBookEntryDto.fromJson(Map<String, dynamic> json) =>
      SongBookEntryDto(
        id: json['id'] as String? ?? '',
        extractedTitle: json['extractedTitle'] as String? ?? '',
        composer: json['composer'] as String? ?? '',
        firstLine: json['firstLine'] as String? ?? '',
        language: json['language'] as String? ?? '',
        lyricsText: json['lyricsText'] as String? ?? '',
        structuredLyricsText: json['structuredLyricsText'] as String? ?? '',
        startPage: (json['startPage'] as num?)?.toInt() ?? 1,
        endPage: (json['endPage'] as num?)?.toInt() ?? 1,
        status: json['status'] as String? ?? '',
        matchedSongId: json['matchedSongId'] as String? ?? '',
        candidates: ((json['candidates'] as List<dynamic>?) ?? [])
            .map(
              (item) => SongBookCandidateDto.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(),
      );
}

class SongBookDetailDto {
  const SongBookDetailDto({required this.book, required this.entries});

  final SongBookSummaryDto book;
  final List<SongBookEntryDto> entries;

  factory SongBookDetailDto.fromJson(
    Map<String, dynamic> json,
  ) => SongBookDetailDto(
    book: SongBookSummaryDto.fromJson(
      Map<String, dynamic>.from(json['book'] as Map? ?? const {}),
    ),
    entries: ((json['entries'] as List<dynamic>?) ?? [])
        .map(
          (item) =>
              SongBookEntryDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
  );
}
