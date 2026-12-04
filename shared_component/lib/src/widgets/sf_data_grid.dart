import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SfDataGridColumn {
  final String label;
  final int flex;

  const SfDataGridColumn({required this.label, this.flex = 1});
}

class SfDataGrid extends StatelessWidget {
  final List<SfDataGridColumn> columns;
  final List<List<Widget>> rows;
  final String emptyMessage;

  const SfDataGrid({
    super.key,
    required this.columns,
    required this.rows,
    this.emptyMessage = 'No records found.',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: columns
                  .map(
                    (col) => Expanded(
                      flex: col.flex,
                      child: Text(
                        col.label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                emptyMessage,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) {
                final cells = rows[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: List.generate(
                      columns.length,
                      (colIdx) => Expanded(
                        flex: columns[colIdx].flex,
                        child: colIdx < cells.length ? cells[colIdx] : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
