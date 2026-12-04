import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_component/shared_component.dart';
import '../../app/app_controller.dart';
import '../build_history/build_history.screen.dart';
import '../dashboard/dashboard.screen.dart';
import '../settings/settings.screen.dart';

class MainShellScreen extends GetView<AppController> {
  const MainShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AppScaffold(
        sidebar: _buildSidebar(),
        appBar: _buildTopBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: controller.isInitializing.value
              ? AppLoader(message: controller.backendStatusMessage.value)
              : _buildBody(),
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 240,
      color: AppColors.sidebar,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              'Local APK\nGenerator',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _navTile(AppNavItem.dashboard, Icons.dashboard_outlined, 'Dashboard'),
          _navTile(AppNavItem.clients, Icons.folder_copy_outlined, 'Clients'),
          _navTile(AppNavItem.buildHistory, Icons.history_outlined, 'Build History'),
          _navTile(AppNavItem.settings, Icons.settings_outlined, 'Settings'),
        ],
      ),
    );
  }

  Widget _navTile(AppNavItem item, IconData icon, String label) {
    final isSelected = controller.currentNav.value == item;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: InkWell(
        onTap: () => controller.selectNav(item),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.sidebarActive : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : AppColors.sidebarText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppColors.sidebarText,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final connected = controller.isBackendConnected.value;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _titleForNav(controller.currentNav.value),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: connected ? AppColors.success : AppColors.error,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    controller.backendStatusMessage.value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                if (!connected && !controller.isInitializing.value) ...[
                  const SizedBox(width: 12),
                  AppButton(
                    label: 'Retry',
                    variant: AppButtonVariant.secondary,
                    onPressed: controller.initializeBackend,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return switch (controller.currentNav.value) {
      AppNavItem.dashboard => const DashboardScreen(showSummaryCards: true),
      AppNavItem.clients => const DashboardScreen(showSummaryCards: false),
      AppNavItem.buildHistory => const BuildHistoryScreen(),
      AppNavItem.settings => const SettingsScreen(),
    };
  }

  String _titleForNav(AppNavItem item) {
    return switch (item) {
      AppNavItem.dashboard => 'Dashboard',
      AppNavItem.clients => 'Clients',
      AppNavItem.buildHistory => 'Build History',
      AppNavItem.settings => 'Settings',
    };
  }
}
