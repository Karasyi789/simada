import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool isLarge;

  const StatusBadge({
    super.key,
    required this.status,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color textColor;
    IconData icon;

    switch (status) {
      case AppConstants.statusMenunggu:
        bg = AppColors.statusMenungguBg;
        textColor = AppColors.statusMenungguText;
        icon = Icons.hourglass_empty_rounded;
        break;
      case AppConstants.statusSedangDiperiksa:
        bg = AppColors.statusProsesBg;
        textColor = AppColors.statusProsesText;
        icon = Icons.sync_rounded;
        break;
      case AppConstants.statusRevisi:
        bg = AppColors.statusRevisiBg;
        textColor = AppColors.statusRevisiText;
        icon = Icons.info_outline_rounded;
        break;
      case AppConstants.statusSelesai:
        bg = AppColors.statusSelesaiBg;
        textColor = AppColors.statusSelesaiText;
        icon = Icons.check_circle_outline_rounded;
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        textColor = AppColors.textSecondary;
        icon = Icons.help_outline_rounded;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isLarge ? 12 : 9,
        vertical: isLarge ? 5 : 3.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: textColor.withValues(alpha: 0.15),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isLarge ? 15 : 12, color: textColor),
          const SizedBox(width: 4.5),
          Text(
            status,
            style: TextStyle(
              color: textColor,
              fontSize: isLarge ? 12.5 : 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
