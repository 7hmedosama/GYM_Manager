import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../providers/members_provider.dart';

class MemberFilterTabs extends StatelessWidget {
  const MemberFilterTabs({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MembersProvider>(
      builder: (context, provider, _) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.paddingL,
          ),
          child: Row(
            children: [
              _FilterChip(
                label: 'الكل',
                filter: MemberFilter.all,
                current: provider.currentFilter,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'نشط',
                filter: MemberFilter.active,
                current: provider.currentFilter,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'غير نشط',
                filter: MemberFilter.inactive,
                current: provider.currentFilter,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final MemberFilter filter;
  final MemberFilter current;

  const _FilterChip({
    required this.label,
    required this.filter,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = filter == current;
    return GestureDetector(
      onTap: () => context.read<MembersProvider>().setFilter(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.paddingL,
          vertical: AppDimensions.paddingS,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontS,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
