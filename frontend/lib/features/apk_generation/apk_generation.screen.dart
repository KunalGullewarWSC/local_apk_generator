import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_component/shared_component.dart';
import 'apk_generation_controller.dart';

class ApkGenerationScreen extends GetView<ApkGenerationController> {
  const ApkGenerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Obx(() {
          final client = controller.selectedClient.value;
          if (client == null) {
            return const AppCard(
              child: Center(
                child: Text('Select a client from the Dashboard to generate an APK.'),
              ),
            );
          }

          final build = controller.activeBuild.value;
          final isRunning = build?.buildStatus == 'running';

          return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client.clientName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        client.homeRepositoryPath,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  AppButton(
                    label: 'Back to Dashboard',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Build Configuration',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: controller.buildMode.value,
                          decoration: const InputDecoration(
                            labelText: 'Build Mode',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'release', child: Text('Release')),
                            DropdownMenuItem(value: 'debug', child: Text('Debug')),
                            DropdownMenuItem(value: 'profile', child: Text('Profile')),
                          ],
                          onChanged: isRunning
                              ? null
                              : (val) => controller.buildMode.value = val ?? 'release',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppTextField(
                          label: 'Build Flavour (Optional)',
                          hintText: 'e.g. prod, dev',
                          onChanged: (v) => controller.buildFlavour.value = v,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppTextField(
                          label: 'Entry Point',
                          hintText: 'lib/main.dart',
                          onChanged: (v) => controller.entryPoint.value = v,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Build Name (Optional)',
                          hintText: 'e.g. 1.0.0',
                          onChanged: (v) => controller.buildName.value = v,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppTextField(
                          label: 'Build Number (Optional)',
                          hintText: 'e.g. 100',
                          onChanged: (v) => controller.buildNumber.value = v,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (controller.errorMessage.value != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        controller.errorMessage.value!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  Row(
                    children: [
                      AppButton(
                        label: isRunning ? 'Building...' : 'Start APK Build',
                        icon: Icons.play_arrow,
                        isLoading: controller.isStarting.value || isRunning,
                        onPressed: isRunning ? null : controller.startBuild,
                      ),
                      if (isRunning) ...[
                        const SizedBox(width: AppSpacing.sm),
                        AppButton(
                          label: 'Cancel Build',
                          variant: AppButtonVariant.danger,
                          onPressed: controller.cancelBuild,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (build != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Stage: ${build.currentStage}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text('Status: ${build.buildStatus.toUpperCase()}'),
                      ],
                    ),
                    if (isRunning) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const LinearProgressIndicator(),
                    ],
                    if (build.buildStatus == 'success' && build.apkFilePath != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text('APK: ${build.apkFilePath}'),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          AppButton(
                            label: 'Open APK Folder',
                            variant: AppButtonVariant.secondary,
                            onPressed: () => controller.openApkFolder(build.apkFilePath!),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppButton(
                            label: 'Reveal in Finder',
                            variant: AppButtonVariant.secondary,
                            onPressed: () => controller.revealInFinder(build.apkFilePath!),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppButton(
                            label: 'Copy Path',
                            variant: AppButtonVariant.ghost,
                            onPressed: () => controller.copyApkPath(build.apkFilePath!),
                          ),
                        ],
                      ),
                    ],
                    if (build.buildStatus == 'failed' && build.errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        build.errorMessage!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      height: 240,
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        itemCount: controller.logs.length,
                        itemBuilder: (_, idx) {
                          final log = controller.logs[idx];
                          return Text(
                            log.logMessage,
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontFamily: 'Menlo',
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }),
      ),
    );
  }
}
