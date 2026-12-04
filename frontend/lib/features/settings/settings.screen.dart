import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_component/shared_component.dart';
import 'settings_controller.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final env = controller.environmentStatus.value;
      final flutter = (env?['flutter'] as Map<String, dynamic>?) ?? {};
      final android = (env?['android'] as Map<String, dynamic>?) ?? {};
      final java = (env?['java'] as Map<String, dynamic>?) ?? {};
      final isValid = env?['is_valid'] as bool? ?? false;

      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Flutter & Android Environment',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      AppButton(
                        label: 'Check Environment',
                        icon: Icons.refresh,
                        isLoading: controller.isCheckingEnv.value,
                        onPressed: controller.checkEnvironment,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (controller.errorMessage.value != null)
                    Text(
                      controller.errorMessage.value!,
                      style: const TextStyle(color: AppColors.error),
                    )
                  else if (env == null)
                    const AppLoader(message: 'Checking environment...')
                  else ...[
                    _envRow('Overall Status', isValid ? 'Ready' : 'Issues Detected'),
                    _envRow('Flutter SDK Path', '${flutter['flutter_path'] ?? 'Not Found'}'),
                    _envRow('Flutter Version', '${flutter['flutter_version'] ?? 'Unknown'}'),
                    _envRow('Dart Version', '${flutter['dart_version'] ?? 'Unknown'}'),
                    _envRow('Android SDK Path', '${android['android_sdk_path'] ?? 'Not Found'}'),
                    _envRow('Java/JDK Path', '${java['java_path'] ?? 'Not Found'}'),
                    _envRow('Java Version', '${java['java_version'] ?? 'Unknown'}'),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _envRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 180,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
