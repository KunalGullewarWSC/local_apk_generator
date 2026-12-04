import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_component/shared_component.dart';
import '../../models/client_model.dart';
import '../apk_generation/apk_generation.screen.dart';
import '../apk_generation/apk_generation_controller.dart';
import '../clients/client_controller.dart';
import '../clients/client_form_dialog.widget.dart';

class DashboardScreen extends GetView<ClientController> {
  final bool showSummaryCards;

  const DashboardScreen({super.key, this.showSummaryCards = true});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final clients = controller.clients;
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showSummaryCards) ...[
              _buildSummaryCards(clients.length),
              const SizedBox(height: AppSpacing.lg),
            ],
            _buildToolbar(context),
            const SizedBox(height: AppSpacing.md),
            if (controller.isLoading.value)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: AppLoader(message: 'Loading clients...'),
              )
            else if (controller.errorMessage.value != null)
              AppCard(
                child: Text(
                  controller.errorMessage.value!,
                  style: const TextStyle(color: AppColors.error),
                ),
              )
            else
              _buildClientTable(context, clients),
          ],
        ),
      );
    });
  }

  Widget _buildSummaryCards(int totalClients) {
    return Row(
      children: [
        Expanded(child: _summaryCard('Total Clients', '$totalClients', Icons.people_outline)),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: _summaryCard('Total APK Builds', '0', Icons.android_outlined)),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: _summaryCard('Successful Builds', '0', Icons.check_circle_outline)),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: _summaryCard('Failed Builds', '0', Icons.error_outline)),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: _summaryCard('Latest Build Date', '—', Icons.calendar_today_outlined)),
      ],
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              Icon(icon, size: 16, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppTextField(
            hintText: 'Search by client name or repository path...',
            prefixIcon: Icons.search,
            onChanged: (val) {
              controller.searchQuery.value = val;
              controller.loadClients();
            },
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        AppButton(
          label: 'Add Client',
          icon: Icons.add,
          onPressed: () {
            showDialog(
              context: context,
              builder: (_) => const ClientFormDialog(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildClientTable(BuildContext context, List<ClientModel> clients) {
    return SfDataGrid(
      emptyMessage: 'No clients registered yet. Click "Add Client" to get started.',
      columns: const [
        SfDataGridColumn(label: 'Client Name', flex: 2),
        SfDataGridColumn(label: 'Home Repository', flex: 3),
        SfDataGridColumn(label: 'Last Build Version', flex: 1),
        SfDataGridColumn(label: 'Last Build Status', flex: 1),
        SfDataGridColumn(label: 'Actions', flex: 3),
      ],
      rows: clients.map((client) {
        return [
          Text(
            client.clientName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            client.homeRepositoryPath,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          Text(client.lastBuildVersion ?? '—'),
          Text(client.lastBuildStatus ?? (client.isVerified ? 'Ready' : 'Unverified')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              AppButton(
                label: 'Generate APK',
                icon: Icons.build_outlined,
                onPressed: () {
                  Get.find<ApkGenerationController>().selectClient(client);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ApkGenerationScreen()),
                  );
                },
              ),
              AppButton(
                label: 'Edit',
                variant: AppButtonVariant.secondary,
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => ClientFormDialog(existingClient: client),
                  );
                },
              ),
              AppButton(
                label: 'Folder',
                variant: AppButtonVariant.ghost,
                onPressed: () => controller.openFolderInFinder(client.homeRepositoryPath),
              ),
              AppButton(
                label: 'Delete',
                variant: AppButtonVariant.danger,
                onPressed: () => _confirmDelete(context, client),
              ),
            ],
          ),
        ];
      }).toList(),
    );
  }

  void _confirmDelete(BuildContext context, ClientModel client) {
    showDialog(
      context: context,
      builder: (ctx) => AppDialog(
        title: 'Delete Client',
        content: Text(
          'Are you sure you want to delete "${client.clientName}"?\n\n'
          'This will NOT delete the repository folder or any previously generated APKs.',
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: 'Delete',
            variant: AppButtonVariant.danger,
            onPressed: () async {
              Navigator.of(ctx).pop();
              await controller.deleteClient(client.id);
            },
          ),
        ],
      ),
    );
  }
}
