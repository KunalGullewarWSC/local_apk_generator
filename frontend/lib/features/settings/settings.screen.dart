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
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Storage & Maintenance',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Delete all generated APK files and clear build history records to free up disk space.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Clear Storage & History',
                    icon: Icons.delete_sweep_outlined,
                    variant: AppButtonVariant.danger,
                    isLoading: controller.isClearingStorage.value,
                    onPressed: controller.clearStorageAndHistory,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      AppButton(
                        label: 'Export Team Config',
                        icon: Icons.upload_file_outlined,
                        variant: AppButtonVariant.secondary,
                        onPressed: controller.exportTeamConfig,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppButton(
                        label: 'Import Team Config',
                        icon: Icons.download_outlined,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => _showImportDialog(context, controller),
                      ),
                    ],
                  ),
                  if (controller.statusMessage.value != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      controller.statusMessage.value!,
                      style: const TextStyle(color: AppColors.success),
                    ),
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

  void _showImportDialog(BuildContext context, SettingsController controller) {
    final textCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AppDialog(
        title: 'Import Team Config (JSON)',
        content: SizedBox(
          width: 480,
          child: AppTextField(
            controller: textCtrl,
            label: 'Paste exported JSON',
            hintText: '{"version": 1, "clients": [...]}',
          ),
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: 'Import',
            onPressed: () async {
              Navigator.of(ctx).pop();
              await controller.importTeamConfig(textCtrl.text);
            },
          ),
        ],
      ),
    );
  }
}
