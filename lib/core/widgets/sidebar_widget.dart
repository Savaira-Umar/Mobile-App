import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../constants/asset_paths.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

class SidebarWidget extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final bool isUser2Locked;

  const SidebarWidget({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.isUser2Locked = true,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      right: false,
      child: Container(
        width: 68,
        margin: const EdgeInsets.only(top: 6, bottom: 6),
        decoration: BoxDecoration(
          color: AppColors.cardWhite.withValues(alpha: 0.96),
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryBlue.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(4, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 14),

            // Top: "Ourday" Logo Section
            SvgPicture.asset(
              AssetPaths.logoFlower,
              width: 20,
              height: 16,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Ourday',
                  style: AppTypography.logoScript.copyWith(
                    fontSize: 19,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 9,
                  height: 1,
                  color: AppColors.primaryBlue.withValues(alpha: 0.35),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3),
                  child: Icon(
                    Icons.favorite,
                    size: 8,
                    color: AppColors.primaryBlue,
                  ),
                ),
                Container(
                  width: 9,
                  height: 1,
                  color: AppColors.primaryBlue.withValues(alpha: 0.35),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // 5 Navigation Items
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    _buildNavItem(
                      index: 0,
                      label: 'Today',
                      icon: Icons.home_rounded,
                      activeColor: AppColors.primaryBlue,
                      inactiveColor: AppColors.primaryBlue,
                    ),
                    const SizedBox(height: 14),
                    _buildNavItem(
                      index: 1,
                      label: 'Goals',
                      icon: Icons.track_changes_rounded,
                      activeColor: AppColors.primaryBlue,
                      inactiveColor: AppColors.doneGreen,
                    ),
                    const SizedBox(height: 14),
                    _buildNavItem(
                      index: 2,
                      label: 'Namaz',
                      icon: Icons.mosque_rounded,
                      activeColor: AppColors.primaryBlue,
                      inactiveColor: AppColors.primaryBlueDark,
                    ),
                    const SizedBox(height: 14),
                    // 4th tab ALWAYS says "User 2" and never reveals real name
                    _buildNavItem(
                      index: 3,
                      label: 'User 2',
                      icon: Icons.people_alt_rounded,
                      activeColor: AppColors.primaryBlue,
                      inactiveColor: AppColors.user2Pink,
                      hasLock: isUser2Locked,
                    ),
                    const SizedBox(height: 14),
                    _buildNavItem(
                      index: 4,
                      label: 'Email',
                      icon: Icons.mark_email_unread_rounded,
                      activeColor: AppColors.primaryBlue,
                      inactiveColor: const Color(0xFF3F51B5),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required Color activeColor,
    required Color inactiveColor,
    bool hasLock = false,
  }) {
    final bool isSelected = selectedIndex == index;

    return GestureDetector(
      onTap: () => onItemSelected(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: AppTheme.pillBorderRadius,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 21,
              color: isSelected ? Colors.white : inactiveColor,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.fontUi,
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.textNavy,
                    ),
                  ),
                ),
                if (hasLock && !isSelected) ...[
                  const SizedBox(width: 1.5),
                  const Icon(
                    Icons.lock_rounded,
                    size: 8.5,
                    color: AppColors.textLight,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
