class RepositoryValidationModel {
  final bool isValid;
  final String status;
  final String message;
  final String resolvedPath;
  final String? projectName;
  final String? version;
  final bool flutterSdkFound;
  final bool androidConfigFound;

  RepositoryValidationModel({
    required this.isValid,
    required this.status,
    required this.message,
    required this.resolvedPath,
    this.projectName,
    this.version,
    this.flutterSdkFound = false,
    this.androidConfigFound = false,
  });

  factory RepositoryValidationModel.fromJson(Map<String, dynamic> json) {
    return RepositoryValidationModel(
      isValid: json['is_valid'] as bool? ?? false,
      status: json['status'] as String? ?? 'Unknown',
      message: json['message'] as String? ?? '',
      resolvedPath: json['resolved_path'] as String? ?? '',
      projectName: json['project_name'] as String?,
      version: json['version'] as String?,
      flutterSdkFound: json['flutter_sdk_found'] as bool? ?? false,
      androidConfigFound: json['android_config_found'] as bool? ?? false,
    );
  }
}

class ClientModel {
  final int id;
  final String clientName;
  final String homeRepositoryPath;
  final bool isVerified;
  final bool isActive;
  final String? lastBuildVersion;
  final String? lastBuildStatus;
  final String? lastBuildDate;

  ClientModel({
    required this.id,
    required this.clientName,
    required this.homeRepositoryPath,
    required this.isVerified,
    required this.isActive,
    this.lastBuildVersion,
    this.lastBuildStatus,
    this.lastBuildDate,
  });

  factory ClientModel.fromJson(Map<String, dynamic> json) {
    return ClientModel(
      id: json['id'] as int,
      clientName: json['client_name'] as String,
      homeRepositoryPath: json['home_repository_path'] as String,
      isVerified: json['is_verified'] as bool? ?? true,
      isActive: json['is_active'] as bool? ?? true,
      lastBuildVersion: json['last_build_version'] as String?,
      lastBuildStatus: json['last_build_status'] as String?,
      lastBuildDate: json['last_build_date'] as String?,
    );
  }
}
