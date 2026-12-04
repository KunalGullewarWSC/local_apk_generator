import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_component/shared_component.dart';
import '../features/apk_generation/apk_generation_controller.dart';
import '../features/build_history/build_history_controller.dart';
import '../features/clients/client_controller.dart';
import '../features/settings/settings_controller.dart';
import '../features/shell/main_shell.screen.dart';
import 'app_controller.dart';

class LocalApkGeneratorApp extends StatelessWidget {
  const LocalApkGeneratorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Local APK Generator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialBinding: BindingsBuilder(() {
        Get.put(AppController());
        Get.put(ClientController());
        Get.put(SettingsController());
        Get.put(ApkGenerationController());
        Get.put(BuildHistoryController());
      }),
      home: const MainShellScreen(),
    );
  }
}
