import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../app/app_controller.dart';
import '../../models/build_model.dart';
import '../../services/build_service.dart';

class BuildHistoryController extends GetxController {
  late final BuildService _buildService;
  late final AppController _appController;

  final RxList<BuildHistoryModel> builds = <BuildHistoryModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString statusFilter = 'All'.obs;
  final RxString modeFilter = 'All'.obs;
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    _appController = Get.find<AppController>();
    _buildService = BuildService(_appController.apiService);
    ever(_appController.isBackendConnected, (bool connected) {
      if (connected) {
        loadBuilds();
      }
    });
    if (_appController.isBackendConnected.value) {
      loadBuilds();
    }
  }

  Future<void> loadBuilds() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _buildService.listBuilds(
        buildStatus: statusFilter.value,
        buildMode: modeFilter.value,
      );
      builds.assignAll(result);
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<BuildLogModel>> fetchLogs(int buildId) async {
    final res = await _buildService.getBuildStatus(buildId);
    return res.logs;
  }

  Future<void> deleteRecord(int buildId) async {
    await _buildService.deleteBuildRecord(buildId);
    await loadBuilds();
  }

  Future<void> deleteApkFile(String path) async {
    final response = await http.post(
      Uri.parse('${_appController.apiService.baseUrl}/api/files/delete-apk'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'path': path}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to delete APK file');
    }
  }

  Future<void> revealApk(String path) async {
    if (File(path).existsSync()) {
      await Process.run('open', ['-R', path]);
    }
  }

  Future<void> copyPath(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
  }

  Future<String?> copyWifiLink(int buildId) async {
    final base = _buildService.apiService.baseUrl;
    final res = await http.get(Uri.parse('$base/api/files/apk/$buildId/share-info'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final url = data['download_url'] as String?;
      if (url != null) {
        await Clipboard.setData(ClipboardData(text: url));
        return url;
      }
    }
    throw Exception('Share info failed (${res.statusCode}): ${res.body}');
  }
}
