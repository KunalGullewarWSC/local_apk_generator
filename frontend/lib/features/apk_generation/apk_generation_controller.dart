import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../app/app_controller.dart';
import '../../models/build_model.dart';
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
    if (Directory(parent).existsSync()) {
      await Process.run('open', [parent]);
    }
  }

  Future<void> copyApkPath(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    super.onClose();
  }
}
