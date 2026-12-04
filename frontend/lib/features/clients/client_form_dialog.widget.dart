import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_component/shared_component.dart';
import '../../models/client_model.dart';
import 'client_controller.dart';

class ClientFormDialog extends StatefulWidget {
  final ClientModel? existingClient;

  const ClientFormDialog({super.key, this.existingClient});

  @override
  State<ClientFormDialog> createState() => _ClientFormDialogState();
}

class _ClientFormDialogState extends State<ClientFormDialog> {
  final ClientController _controller = Get.find<ClientController>();
  late final TextEditingController _nameController;
  late final TextEditingController _pathController;
  late final TextEditingController _gitUrlController;

  RepositoryValidationModel? _validation;
  bool _isValidating = false;
  bool _isCloning = false;
  bool _isSaving = false;
  bool _allowUnverified = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingClient?.clientName ?? '',
    );
    _pathController = TextEditingController(
      text: widget.existingClient?.homeRepositoryPath ?? '',
    );
    _gitUrlController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pathController.dispose();
    _gitUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickFolder() async {
    final selected = await _controller.pickFolderMacOS();
    if (selected != null) {
      _pathController.text = selected;
      await _validateRepo();
    }
  }

  Future<void> _validateRepo() async {
    final path = _pathController.text.trim();
    if (path.isEmpty) {
      setState(() => _errorText = 'Please enter or select a repository path.');
      return;
    }
    setState(() {
      _isValidating = true;
      _errorText = null;
    });
    try {
      final result = await _controller.validateRepository(path);
      setState(() => _validation = result);
    } catch (e) {
      setState(() => _errorText = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => _isValidating = false);
    }
  }

  Future<void> _cloneRepo() async {
    final gitUrl = _gitUrlController.text.trim();
    final path = _pathController.text.trim();
    if (gitUrl.isEmpty || path.isEmpty) {
      setState(() => _errorText = 'Please enter both Git URL and Home Repository Path.');
      return;
    }
    setState(() {
      _isCloning = true;
      _errorText = null;
    });
    try {
      final result = await _controller.cloneRepository(
        gitUrl: gitUrl,
        targetPath: path,
      );
      setState(() => _validation = result);
    } catch (e) {
      setState(() => _errorText = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => _isCloning = false);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final path = _pathController.text.trim();
    if (name.isEmpty || path.isEmpty) {
      setState(() => _errorText = 'Client Name and Home Repository Path are required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      if (widget.existingClient == null) {
        await _controller.createClient(
          clientName: name,
          homeRepositoryPath: path,
          allowUnverified: _allowUnverified,
        );
      } else {
        await _controller.updateClient(
          clientId: widget.existingClient!.id,
          clientName: name,
          homeRepositoryPath: path,
          allowUnverified: _allowUnverified,
        );
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _errorText = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingClient != null;
    return AppDialog(
      title: isEdit ? 'Edit Client' : 'Add Client',
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              controller: _nameController,
              label: 'Client Name *',
              hintText: 'e.g. Acme Mobile',
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _pathController,
                    label: 'Home Repository Path *',
                    hintText: '/Users/.../flutter_project',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppButton(
                  label: 'Browse',
                  icon: Icons.folder_open,
                  variant: AppButtonVariant.secondary,
                  onPressed: _pickFolder,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _gitUrlController,
              label: 'Git Repository URL (Optional — to clone into folder)',
              hintText: 'http://.../project.git',
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                AppButton(
                  label: 'Validate Repository',
                  icon: Icons.verified_outlined,
                  variant: AppButtonVariant.secondary,
                  isLoading: _isValidating,
                  onPressed: _validateRepo,
                ),
                const SizedBox(width: AppSpacing.sm),
                AppButton(
                  label: 'Clone & Validate',
                  icon: Icons.download_outlined,
                  variant: AppButtonVariant.secondary,
                  isLoading: _isCloning,
                  onPressed: _cloneRepo,
                ),
              ],
            ),
            if (_validation != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: _validation!.isValid
                      ? AppColors.success.withValues(alpha: 0.08)
                      : AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _validation!.isValid ? AppColors.success : AppColors.error,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _validation!.status,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _validation!.isValid ? AppColors.success : AppColors.error,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _validation!.message,
                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                    ),
                    if (_validation!.projectName != null)
                      Text(
                        'Project: ${_validation!.projectName} (${_validation!.version ?? 'N/A'})',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
              if (!_validation!.isValid) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Checkbox(
                      value: _allowUnverified,
                      onChanged: (v) => setState(() => _allowUnverified = v ?? false),
                    ),
                    const Text(
                      'Save as unverified draft',
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ],
            ],
            if (_errorText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorText!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: isEdit ? 'Save Changes' : 'Add Client',
          isLoading: _isSaving,
          onPressed: _save,
        ),
      ],
    );
  }
}
