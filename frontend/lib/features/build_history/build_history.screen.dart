import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_component/shared_component.dart';
import '../../models/build_model.dart';
import 'build_history_controller.dart';

class BuildHistoryScreen extends GetView<BuildHistoryController> {
  const BuildHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilters(),
            const SizedBox(height: AppSpacing.md),
            if (controller.isLoading.value)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: AppLoader(message: 'Loading build history...'),
              )
            else if (controller.errorMessage.value != null)
              AppCard(
                child: Text(
                  controller.errorMessage.value!,
                  style: const TextStyle(color: AppColors.error),
                ),
              )
            else
              _buildTable(context),
          ],
        ),
      );
    });
  }

  Widget _buildFilters() {
    return Row(
      children: [
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<String>(
            initialValue: controller.statusFilter.value,
            decoration: const InputDecoration(
              labelText: 'Status',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All')),
              DropdownMenuItem(value: 'success', child: Text('Success')),
              DropdownMenuItem(value: 'failed', child: Text('Failed')),
              DropdownMenuItem(value: 'running', child: Text('Running')),
              DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
            ],
            onChanged: (val) {
              controller.statusFilter.value = val ?? 'All';
              controller.loadBuilds();
            },
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<String>(
            initialValue: controller.modeFilter.value,
            decoration: const InputDecoration(
              labelText: 'Mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'All', child: Text('All')),
              DropdownMenuItem(value: 'release', child: Text('Release')),
              DropdownMenuItem(value: 'debug', child: Text('Debug')),
              DropdownMenuItem(value: 'profile', child: Text('Profile')),
            ],
            onChanged: (val) {
              controller.modeFilter.value = val ?? 'All';
              controller.loadBuilds();
            },
          ),
        ),
        const Spacer(),
        AppButton(
          label: 'Refresh',
          icon: Icons.refresh,
          variant: AppButtonVariant.secondary,
          onPressed: controller.loadBuilds,
        ),
      ],
    );
  }

  Widget _buildTable(BuildContext context) {
    return SfDataGrid(
      emptyMessage: 'No builds recorded yet.',
      columns: const [
        SfDataGridColumn(label: 'Build ID', flex: 1),
        SfDataGridColumn(label: 'Mode', flex: 1),
        SfDataGridColumn(label: 'Version', flex: 1),
        SfDataGridColumn(label: 'Status', flex: 1),
        SfDataGridColumn(label: 'APK Path', flex: 3),
        SfDataGridColumn(label: 'Actions', flex: 3),
      ],
      rows: controller.builds.map((b) {
        return [
          Text('#${b.id}'),
          Text(b.buildMode.toUpperCase()),
          Text(b.buildVersion ?? '—'),
          Text(b.buildStatus.toUpperCase()),
          Text(
            b.apkFilePath ?? '—',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              AppButton(
                label: 'Logs',
                variant: AppButtonVariant.secondary,
                onPressed: () => _showLogsDialog(context, b),
              ),
              if (b.apkFilePath != null) ...[
                AppButton(
                  label: 'Reveal',
                  variant: AppButtonVariant.ghost,
                  onPressed: () => controller.revealApk(b.apkFilePath!),
                ),
                AppButton(
                  label: 'Copy',
                  variant: AppButtonVariant.ghost,
                  onPressed: () => controller.copyPath(b.apkFilePath!),
                ),
                AppButton(
                  label: 'Wi-Fi / QR',
                  variant: AppButtonVariant.ghost,
                  onPressed: () async {
                    try {
                      final url = await controller.copyWifiLink(b.id);
                      if (url != null && context.mounted) {
                        _showQrDialog(context, url);
                      }
                    } catch (e) {
                      if (context.mounted) {
                        showDialog<void>(
                          context: context,
                          builder: (ctx) => AppDialog(
                            title: 'Wi-Fi / QR Error',
                            content: Text(e.toString().replaceFirst('Exception: ', '')),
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
                  },
                ),
              ],
              AppButton(
                label: 'Delete',
                variant: AppButtonVariant.danger,
                onPressed: () => controller.deleteRecord(b.id),
              ),
            ],
          ),
        ];
      }).toList(),
    );
  }

  Future<void> _showLogsDialog(BuildContext context, BuildHistoryModel build) async {
    final logs = await controller.fetchLogs(build.id);
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AppDialog(
        title: 'Build #${build.id} Logs',
        content: SizedBox(
          width: 640,
          height: 360,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListView.builder(
              itemCount: logs.length,
              itemBuilder: (_, i) => Text(
                logs[i].logMessage,
                style: const TextStyle(
                  color: Color(0xFFE2E8F0),
                  fontFamily: 'Menlo',
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
        actions: [
          AppButton(
            label: 'Close',
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.of(ctx).pop(),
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
