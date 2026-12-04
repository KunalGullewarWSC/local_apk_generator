import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../app/app_controller.dart';
import '../../models/build_model.dart';
import '../../models/build_preset_model.dart';
import '../../models/client_model.dart';
import '../../services/build_service.dart';

class ApkGenerationController extends GetxController {
  late final BuildService _buildService;
  Timer? _pollTimer;

  final Rxn<ClientModel> selectedClient = Rxn<ClientModel>();
  final RxString buildMode = 'release'.obs;
  final RxString buildFlavour = ''.obs;
  final RxString entryPoint = 'lib/main.dart'.obs;
  final RxString buildNumber = ''.obs;
  final RxString buildName = ''.obs;
  final RxBool splitPerAbi = false.obs;
  final RxString gitBranch = ''.obs;
  final RxBool gitPull = false.obs;
  final RxBool autoIncrementBuildNumber = false.obs;
  final RxList<BuildPresetModel> presets = <BuildPresetModel>[].obs;

  final Rxn<BuildHistoryModel> activeBuild = Rxn<BuildHistoryModel>();
  final RxList<BuildLogModel> logs = <BuildLogModel>[].obs;
  final RxBool isStarting = false.obs;
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    _buildService = BuildService(Get.find<AppController>().apiService);
  }

  void selectClient(ClientModel client) {
    selectedClient.value = client;
    buildMode.value = 'release';
    buildFlavour.value = '';
    entryPoint.value = 'lib/main.dart';
    buildNumber.value = '';
    buildName.value = '';
    splitPerAbi.value = false;
    activeBuild.value = null;
    logs.clear();
    errorMessage.value = null;
  }

  Future<void> startBuild() async {
    final client = selectedClient.value;
    if (client == null) return;

    isStarting.value = true;
    errorMessage.value = null;
    logs.clear();

    try {
      final build = await _buildService.startBuild(
        clientId: client.id,
        buildMode: buildMode.value,
        buildFlavour: buildFlavour.value,
        entryPoint: entryPoint.value,
        buildNumber: buildNumber.value,
        buildName: buildName.value,
        splitPerAbi: splitPerAbi.value,
        gitBranch: gitBranch.value,
        gitPull: gitPull.value,
        autoIncrementBuildNumber: autoIncrementBuildNumber.value,
      );
      activeBuild.value = build;
      _startPolling(build.id);
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isStarting.value = false;
    }
  }

  void _startPolling(int buildId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      try {
        final result = await _buildService.getBuildStatus(buildId);
        activeBuild.value = result.build;
        logs.assignAll(result.logs);
        if (result.build.buildStatus != 'running') {
          _pollTimer?.cancel();
        }
      } catch (_) {}
    });
  }

  Future<void> cancelBuild() async {
    final build = activeBuild.value;
    if (build == null) return;
    try {
      await _buildService.cancelBuild(build.id);
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> revealInFinder(String path) async {
    if (File(path).existsSync()) {
      await Process.run('open', ['-R', path]);
    }
  }

  Future<void> openApkFolder(String path) async {
    final parent = File(path).parent.path;
    if (!Directory(parent).existsSync()) return;
    if (Platform.isWindows) {
      await Process.run('explorer', [parent]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [parent]);
    }
  }

  Future<void> copyApkPath(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
  }

  Future<String?> getShareUrl(int buildId) async {
    try {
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
    } catch (_) {}
    return null;
  }

  Future<void> loadPresets(int clientId) async {
    try {
      final base = _buildService.apiService.baseUrl;
      final res = await http.get(Uri.parse('$base/api/presets?client_id=$clientId'));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        presets.value = list.map((e) => BuildPresetModel.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
  }

  void applyPreset(BuildPresetModel preset) {
    buildMode.value = preset.buildMode;
    buildFlavour.value = preset.buildFlavour ?? '';
    entryPoint.value = preset.entryPoint ?? 'lib/main.dart';
    buildName.value = preset.buildName ?? '';
    buildNumber.value = preset.buildNumber ?? '';
    splitPerAbi.value = preset.splitPerAbi;
  }

  Future<void> savePreset(String name) async {
    final client = selectedClient.value;
    if (client == null || name.trim().isEmpty) return;
    try {
      final base = _buildService.apiService.baseUrl;
      final res = await http.post(
        Uri.parse('$base/api/presets'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'client_id': client.id,
          'name': name.trim(),
          'build_mode': buildMode.value,
          if (buildFlavour.value.trim().isNotEmpty) 'build_flavour': buildFlavour.value.trim(),
          'entry_point': entryPoint.value.trim().isEmpty ? 'lib/main.dart' : entryPoint.value.trim(),
          if (buildName.value.trim().isNotEmpty) 'build_name': buildName.value.trim(),
          if (buildNumber.value.trim().isNotEmpty) 'build_number': buildNumber.value.trim(),
          'split_per_abi': splitPerAbi.value,
        }),
      );
      if (res.statusCode == 201) {
        await loadPresets(client.id);
      }
    } catch (_) {}
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    super.onClose();
  }
}
