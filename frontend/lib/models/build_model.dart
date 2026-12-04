class BuildHistoryModel {
  final int id;
  final int clientId;
  final String? buildVersion;
  final String? buildNumber;
  final String buildMode;
  final String? buildFlavour;
  final String entryPoint;
  final String buildStatus;
  final String currentStage;
  final String? apkFileName;
  final String? apkFilePath;
  final int? apkFileSize;
  final String? buildStartTime;
  final String? buildEndTime;
  final double? buildDuration;
  final String? errorMessage;

  BuildHistoryModel({
    required this.id,
    required this.clientId,
    this.buildVersion,
    this.buildNumber,
    required this.buildMode,
    this.buildFlavour,
    required this.entryPoint,
    required this.buildStatus,
    required this.currentStage,
    this.apkFileName,
    this.apkFilePath,
    this.apkFileSize,
    this.buildStartTime,
    this.buildEndTime,
    this.buildDuration,
    this.errorMessage,
  });

  factory BuildHistoryModel.fromJson(Map<String, dynamic> json) {
    return BuildHistoryModel(
      id: json['id'] as int,
      clientId: json['client_id'] as int,
      buildVersion: json['build_version'] as String?,
      buildNumber: json['build_number'] as String?,
      buildMode: json['build_mode'] as String? ?? 'release',
      buildFlavour: json['build_flavour'] as String?,
      entryPoint: json['entry_point'] as String? ?? 'lib/main.dart',
      buildStatus: json['build_status'] as String? ?? 'pending',
      currentStage: json['current_stage'] as String? ?? '',
      apkFileName: json['apk_file_name'] as String?,
      apkFilePath: json['apk_file_path'] as String?,
      apkFileSize: json['apk_file_size'] as int?,
      buildStartTime: json['build_start_time'] as String?,
      buildEndTime: json['build_end_time'] as String?,
      buildDuration: (json['build_duration'] as num?)?.toDouble(),
      errorMessage: json['error_message'] as String?,
    );
  }
}

class BuildLogModel {
  final int id;
  final int buildId;
  final String logType;
  final String logMessage;

  BuildLogModel({
    required this.id,
    required this.buildId,
    required this.logType,
    required this.logMessage,
  });

  factory BuildLogModel.fromJson(Map<String, dynamic> json) {
    return BuildLogModel(
      id: json['id'] as int,
      buildId: json['build_id'] as int,
      logType: json['log_type'] as String? ?? 'info',
      logMessage: json['log_message'] as String? ?? '',
    );
  }
}
