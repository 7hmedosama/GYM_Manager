import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../models/member_model.dart';

class MemberCard extends StatelessWidget {
  final MemberModel member;
  final VoidCallback? onTap;

  const MemberCard({super.key, required this.member, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.paddingL),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            _buildAvatar(),
            const SizedBox(width: AppDimensions.paddingM),
            Expanded(child: _buildInfo()),
            _buildStatusBadge(),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    final initials = member.name.isNotEmpty ? member.name[0] : '?';
    final color = member.gender == MemberGender.female
        ? AppColors.info
        : AppColors.accent;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontXL,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          member.name,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontL,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        if (member.phone.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.phone_outlined,
                color: AppColors.textHint,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                member.phone,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontS,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
        if (member.gender != MemberGender.notSpecified) ...[
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(
                member.gender == MemberGender.female
                    ? Icons.female_rounded
                    : Icons.male_rounded,
                size: 14,
                color: member.gender == MemberGender.female
                    ? AppColors.info
                    : AppColors.accent,
              ),
              const SizedBox(width: 4),
              Text(
                MemberModel.genderToArabic(member.gender),
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontXS,
                  fontWeight: FontWeight.w600,
                  color: member.gender == MemberGender.female
                      ? AppColors.info
                      : AppColors.accent,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStatusBadge() {
    final isActive = member.isActive;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (isActive ? AppColors.success : AppColors.textHint).withValues(
          alpha: 0.15,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
      ),
      child: Text(
        isActive ? 'نشط' : 'غير نشط',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: AppDimensions.fontXS,
          fontWeight: FontWeight.w600,
          color: isActive ? AppColors.success : AppColors.textHint,
        ),
      ),
    );
  }
}
