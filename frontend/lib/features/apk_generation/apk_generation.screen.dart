import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_component/shared_component.dart';
import '../../app/app_controller.dart';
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
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Git Branch (Optional)',
                          hintText: 'e.g. main, develop',
                          onChanged: (v) => controller.gitBranch.value = v,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Checkbox(
                        value: controller.gitPull.value,
                        onChanged: (v) => controller.gitPull.value = v ?? false,
                      ),
                      const Text('Git Pull before build'),
                      const SizedBox(width: AppSpacing.md),
                      Checkbox(
                        value: controller.autoIncrementBuildNumber.value,
                        onChanged: (v) => controller.autoIncrementBuildNumber.value = v ?? false,
                      ),
                      const Text('Auto-Increment Build #'),
                    ],
                  ),
                  if (controller.presets.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: controller.presets
                          .map(
                            (p) => ActionChip(
                              label: Text('${p.name} (${p.buildMode})'),
                              onPressed: () => controller.applyPreset(p),
                            ),
                          )
                          .toList(),
                    ),
                  ],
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
                      const SizedBox(width: AppSpacing.sm),
                      AppButton(
                        label: 'Save Preset',
                        icon: Icons.bookmark_add_outlined,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => _showSavePresetDialog(context, controller),
                      ),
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
                          const SizedBox(width: AppSpacing.sm),
                          AppButton(
                            label: 'Wi-Fi / QR',
                            variant: AppButtonVariant.ghost,
                            onPressed: () async {
                              final url = await controller.getShareUrl(build.id);
                              if (url != null && context.mounted) {
                                _showQrDialog(context, url);
                              }
                            },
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
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          AppButton(
                            label: 'Try Again',
                            icon: Icons.refresh,
                            onPressed: isRunning ? null : controller.startBuild,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Build Console (${controller.logs.length} lines)',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        AppButton(
                          label: 'Copy Logs',
                          variant: AppButtonVariant.ghost,
                          onPressed: () {
                            final all = controller.logs.map((l) => l.logMessage).join('\n');
                            controller.copyApkPath(all);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 280,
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
                          final msg = log.logMessage;
                          Color color = const Color(0xFFE2E8F0);
                          if (log.logType == 'error' || msg.contains('Exception') || msg.contains('FAILED')) {
                            color = const Color(0xFFF87171);
                          } else if (msg.contains('WARNING') || msg.contains('Warning')) {
                            color = const Color(0xFFFBBF24);
                          } else if (log.logType == 'info' || msg.startsWith('✓') || msg.startsWith('Running:')) {
                            color = const Color(0xFF34D399);
                          }
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: SelectableText(
                              msg,
                              style: TextStyle(
                                color: color,
                                fontFamily: 'Menlo',
                                fontSize: 12,
                                height: 1.35,
                              ),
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

  void _showSavePresetDialog(BuildContext context, ApkGenerationController controller) {
    final nameCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AppDialog(
        title: 'Save Build Preset',
        content: SizedBox(
          width: 360,
          child: AppTextField(
            controller: nameCtrl,
            label: 'Preset Name',
            hintText: 'e.g. QA Debug, Prod Release',
          ),
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: 'Save',
            onPressed: () async {
              Navigator.of(ctx).pop();
              await controller.savePreset(nameCtrl.text);
            },
          ),
        ],
      ),
    );
  }

  void _showQrDialog(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AppDialog(
        title: 'Scan QR to Install APK',
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 220,
                height: 220,
                child: QrImageView(data: url, size: 220),
              ),
              const SizedBox(height: AppSpacing.md),
              SelectableText(
                url,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        actions: [
          AppButton(
            label: 'Close',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }
}
