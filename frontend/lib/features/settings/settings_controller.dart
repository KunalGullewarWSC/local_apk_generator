import 'package:get/get.dart';
import '../../app/app_controller.dart';
import '../../services/environment_service.dart';

class SettingsController extends GetxController {
  late final EnvironmentService _environmentService;

  final RxBool isCheckingEnv = false.obs;
  final Rxn<Map<String, dynamic>> environmentStatus = Rxn<Map<String, dynamic>>();
  final RxnString errorMessage = RxnString();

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
}
