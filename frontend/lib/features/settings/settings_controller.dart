import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../app/app_controller.dart';
import '../../services/environment_service.dart';

class SettingsController extends GetxController {
  late final EnvironmentService _environmentService;

  final RxBool isCheckingEnv = false.obs;
  final RxBool isClearingStorage = false.obs;
  final Rxn<Map<String, dynamic>> environmentStatus = Rxn<Map<String, dynamic>>();
  final RxnString errorMessage = RxnString();
  final RxnString statusMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    final appController = Get.find<AppController>();
    _environmentService = EnvironmentService(appController.apiService);
    ever(appController.isBackendConnected, (bool connected) {
      if (connected) {
        checkEnvironment();
      }
    });
    if (appController.isBackendConnected.value) {
      checkEnvironment();
    }
  }

  Future<void> checkEnvironment() async {
    isCheckingEnv.value = true;
    errorMessage.value = null;
    try {
      final res = await _environmentService.validateEnvironment();
      environmentStatus.value = res;
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isCheckingEnv.value = false;
    }
  }

  Future<void> clearStorageAndHistory() async {
    isClearingStorage.value = true;
    errorMessage.value = null;
    statusMessage.value = null;
    try {
      final api = Get.find<AppController>().apiService;
      final response = await http.post(Uri.parse('${api.baseUrl}/api/settings/clear-storage'));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to clear storage (${response.statusCode})');
      }
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      final deleted = res['deleted_apks'] ?? 0;
      final cleared = res['cleared_history'] ?? 0;
      statusMessage.value = 'Cleared $deleted APK(s) and $cleared build history record(s).';
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isClearingStorage.value = false;
    }
  }

  Future<void> exportTeamConfig() async {
    errorMessage.value = null;
    statusMessage.value = null;
    try {
      final api = Get.find<AppController>().apiService;
      final response = await http.get(Uri.parse('${api.baseUrl}/api/settings/export-config'));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to export config (${response.statusCode})');
      }
      final formatted = const JsonEncoder.withIndent('  ').convert(jsonDecode(response.body));
      await Clipboard.setData(ClipboardData(text: formatted));
      statusMessage.value = 'Team config JSON copied to clipboard.';
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> importTeamConfig(String rawJson) async {
    errorMessage.value = null;
    statusMessage.value = null;
    try {
      final decoded = jsonDecode(rawJson);
      final api = Get.find<AppController>().apiService;
      final response = await http.post(
        Uri.parse('${api.baseUrl}/api/settings/import-config'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(decoded),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to import config (${response.statusCode})');
      }
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      statusMessage.value =
          'Imported ${res['imported_clients'] ?? 0} client(s) and ${res['imported_presets'] ?? 0} preset(s).';
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    }
  }
}
