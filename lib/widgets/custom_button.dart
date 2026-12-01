import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

enum ButtonType { primary, secondary, outline, warning, danger, success }

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ButtonType type;
  final bool isLoading;
  final bool isFullWidth;
  final double? height;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.type = ButtonType.primary,
    this.isLoading = false,
    this.isFullWidth = true,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color fgColor;
    BorderSide? border;

    switch (type) {
      case ButtonType.primary:
        bgColor = AppColors.primary;
        fgColor = Colors.white;
        break;
      case ButtonType.secondary:
        bgColor = const Color(0xFFF1F5F9);
        fgColor = AppColors.textPrimary;
        break;
      case ButtonType.outline:
        bgColor = Colors.white;
        fgColor = AppColors.primaryText;
        border = const BorderSide(color: AppColors.border, width: 1.1);
        break;
      case ButtonType.warning:
        // Amber lembut yang harmonis dengan tema hijau botanical
        bgColor = AppColors.statusMenungguBg;
        fgColor = AppColors.statusMenungguText;
        border = const BorderSide(color: AppColors.statusMenungguBorder, width: 1.0);
        break;
      case ButtonType.danger:
        // Merah lembut (soft rose tint) agar nyaman dipandang tanpa menyilaukan
        bgColor = AppColors.statusRevisiBg;
        fgColor = AppColors.statusRevisiText;
        border = const BorderSide(color: Color(0xFFFECACA), width: 1.0);
        break;
      case ButtonType.success:
        // Hijau botanical elegan dengan kontras teks putih yang nyaman
        bgColor = AppColors.primary;
        fgColor = Colors.white;
        break;
    }

    final bool isDisabled = onPressed == null;
    final Color effectiveFg = isDisabled ? AppColors.textSecondary : fgColor;

    final child = isLoading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(effectiveFg),
            ),
          )
        : Row(
            mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: effectiveFg),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: effectiveFg,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ],
          );

    return SizedBox(
      width: isFullWidth ? double.infinity : null,
      height: height,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDisabled ? const Color(0xFFE2E8F0) : bgColor,
          foregroundColor: effectiveFg,
          disabledBackgroundColor: const Color(0xFFE2E8F0),
          disabledForegroundColor: AppColors.textSecondary,
          elevation: 0,
          shadowColor: Colors.transparent,
          side: isDisabled ? null : border,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        onPressed: (isLoading || isDisabled) ? null : onPressed,
        child: child,
      ),
    );
  }
}
