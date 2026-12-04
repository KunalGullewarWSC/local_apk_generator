import 'package:get/get.dart';
import '../services/api_service.dart';
import '../services/backend_process_service.dart';

enum AppNavItem { dashboard, clients, buildHistory, settings }

class AppController extends GetxController {
  final BackendProcessService backendProcessService = BackendProcessService();
  final ApiService apiService = ApiService();

  final Rx<AppNavItem> currentNav = AppNavItem.dashboard.obs;
  final RxBool isBackendConnected = false.obs;
  final RxBool isInitializing = true.obs;
  final RxString backendStatusMessage = 'Connecting to local backend...'.obs;

  @override
  void onInit() {
    super.onInit();
    initializeBackend();
  }

  Future<void> initializeBackend() async {
    isInitializing.value = true;
    backendStatusMessage.value = 'Starting local FastAPI backend...';

    final ready = await backendProcessService.ensureBackendRunning();
    if (ready) {
      apiService.baseUrl = backendProcessService.baseUrl;
      isBackendConnected.value = true;
      backendStatusMessage.value = 'Connected (${backendProcessService.baseUrl})';
    } else {
      isBackendConnected.value = false;
      backendStatusMessage.value = 'Backend unavailable';
    }
    isInitializing.value = false;
  }

  void selectNav(AppNavItem item) {
    currentNav.value = item;
  }

  @override
  void onClose() {
    backendProcessService.stop();
    super.onClose();
  }
}
