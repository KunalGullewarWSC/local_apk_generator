import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/build_model.dart';
import 'api_service.dart';

class BuildService {
  final ApiService apiService;

  BuildService(this.apiService);

  Future<BuildHistoryModel> startBuild({
    required int clientId,
    required String buildMode,
    String? buildFlavour,
    String entryPoint = 'lib/main.dart',
    String? buildNumber,
    String? buildName,
    bool splitPerAbi = false,
    String? gitBranch,
    bool gitPull = false,
    bool autoIncrementBuildNumber = false,
  }) async {
    final response = await http.post(
      Uri.parse('${apiService.baseUrl}/api/builds/start'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'client_id': clientId,
        'build_mode': buildMode,
        if (buildFlavour != null && buildFlavour.trim().isNotEmpty)
          'build_flavour': buildFlavour.trim(),
        'entry_point': entryPoint.trim().isEmpty ? 'lib/main.dart' : entryPoint.trim(),
        if (buildNumber != null && buildNumber.trim().isNotEmpty)
          'build_number': buildNumber.trim(),
        if (buildName != null && buildName.trim().isNotEmpty)
          'build_name': buildName.trim(),
        'split_per_abi': splitPerAbi,
        if (gitBranch != null && gitBranch.trim().isNotEmpty)
          'git_branch': gitBranch.trim(),
        'git_pull': gitPull,
        'auto_increment_build_number': autoIncrementBuildNumber,
      }),
    );
    if (response.statusCode == 202) {
      return BuildHistoryModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    throw Exception(decoded['detail'] ?? 'Failed to start build (${response.statusCode})');
  }

  Future<({BuildHistoryModel build, List<BuildLogModel> logs})> getBuildStatus(int buildId) async {
    final response = await http.get(
      Uri.parse('${apiService.baseUrl}/api/builds/$buildId/status'),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final build = BuildHistoryModel.fromJson(data['build'] as Map<String, dynamic>);
      final logs = (data['logs'] as List<dynamic>)
          .map((e) => BuildLogModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return (build: build, logs: logs);
    }
    throw Exception('Failed to fetch build status (${response.statusCode})');
  }

  Future<void> cancelBuild(int buildId) async {
    final response = await http.post(
      Uri.parse('${apiService.baseUrl}/api/builds/$buildId/cancel'),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to cancel build (${response.statusCode})');
    }
  }

  Future<List<BuildHistoryModel>> listBuilds({
    int? clientId,
    String? buildStatus,
    String? buildMode,
  }) async {
    final params = <String, String>{};
    if (clientId != null) params['client_id'] = '$clientId';
    if (buildStatus != null && buildStatus != 'All') params['build_status'] = buildStatus;
    if (buildMode != null && buildMode != 'All') params['build_mode'] = buildMode;

    final uri = Uri.parse('${apiService.baseUrl}/api/builds').replace(
      queryParameters: params.isEmpty ? null : params,
    );
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => BuildHistoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to load build history (${response.statusCode})');
  }

  Future<void> deleteBuildRecord(int buildId) async {
    final response = await http.delete(
      Uri.parse('${apiService.baseUrl}/api/builds/$buildId'),
    );
    if (response.statusCode != 204) {
      throw Exception('Failed to delete build record (${response.statusCode})');
    }
  }
}
