import 'dart:io';
import 'package:get/get.dart';
import '../../app/app_controller.dart';
import '../../models/client_model.dart';
import '../../services/client_service.dart';

class ClientController extends GetxController {
  late final ClientService _clientService;

  final RxList<ClientModel> clients = <ClientModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString searchQuery = ''.obs;
  final RxString statusFilter = 'All'.obs;
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    final appController = Get.find<AppController>();
    _clientService = ClientService(appController.apiService);
    ever(appController.isBackendConnected, (bool connected) {
      if (connected) {
        loadClients();
      }
    });
    if (appController.isBackendConnected.value) {
      loadClients();
    }
  }

  Future<void> loadClients() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _clientService.fetchClients(search: searchQuery.value);
      clients.assignAll(result);
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<RepositoryValidationModel> validateRepository(String path) {
    return _clientService.validateRepository(path);
  }

  Future<RepositoryValidationModel> cloneRepository({
    required String gitUrl,
    required String targetPath,
  }) {
    return _clientService.cloneRepository(gitUrl: gitUrl, targetPath: targetPath);
  }

  Future<void> createClient({
    required String clientName,
    required String homeRepositoryPath,
    bool allowUnverified = false,
  }) async {
    await _clientService.createClient(
      clientName: clientName,
      homeRepositoryPath: homeRepositoryPath,
      allowUnverified: allowUnverified,
    );
    await loadClients();
  }

  Future<void> updateClient({
    required int clientId,
    required String clientName,
    required String homeRepositoryPath,
    bool allowUnverified = false,
  }) async {
    await _clientService.updateClient(
      clientId: clientId,
      clientName: clientName,
      homeRepositoryPath: homeRepositoryPath,
      allowUnverified: allowUnverified,
    );
    await loadClients();
  }

  Future<void> deleteClient(int clientId) async {
    await _clientService.deleteClient(clientId);
    await loadClients();
  }

  Future<String?> pickFolder() async {
    try {
      if (Platform.isMacOS) {
        final result = await Process.run('osascript', [
          '-e',
          'POSIX path of (choose folder with prompt "Select Flutter Home Repository")',
        ]);
        if (result.exitCode == 0) {
          final path = (result.stdout as String).trim();
          return path.isNotEmpty ? path : null;
        }
      } else if (Platform.isWindows) {
        final result = await Process.run('powershell', [
          '-NoProfile',
          '-Command',
          'Add-Type -AssemblyName System.Windows.Forms; '
              '\$d = New-Object System.Windows.Forms.FolderBrowserDialog; '
              '\$d.Description = "Select Flutter Home Repository"; '
              'if (\$d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { Write-Output \$d.SelectedPath }',
        ]);
        if (result.exitCode == 0) {
          final path = (result.stdout as String).trim();
          return path.isNotEmpty ? path : null;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> openFolderInFinder(String path) async {
    if (!Directory(path).existsSync()) return;
    if (Platform.isWindows) {
      await Process.run('explorer', [path]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [path]);
    }
  }
}
