import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_shadows.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';

class AppBottomNavigationItem {
  final String label;
  final String icon;
  final int badgeCount;

  const AppBottomNavigationItem({required this.label, required this.icon, this.badgeCount = 0});
}

/// Floating bottom navigation bar: white surface, active destination in
/// orange (icon + label on a soft orange pill), inactive ones in neutral grey.
class AppBottomNavigation extends StatelessWidget {
  final List<AppBottomNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNavigation({super.key, required this.items, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: AppRadius.cardRadius,
        border: isDark ? Border.all(color: theme.dividerColor) : null,
        boxShadow: isDark ? AppShadows.none : AppShadows.floating,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(children: [
        for (int i = 0; i < items.length; i++)
          Expanded(child: _Item(item: items[i], selected: i == currentIndex, onTap: () => onTap(i))),
      ]),
    );
  }
}

class _Item extends StatelessWidget {
  final AppBottomNavigationItem item;
  final bool selected;
  final VoidCallback onTap;

  const _Item({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = selected ? AppColors.primary : theme.hintColor;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: selected
                  ? (theme.brightness == Brightness.dark ? AppColors.darkPrimarySoft : AppColors.primarySoft)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Badge(
              isLabelVisible: item.badgeCount > 0,
              backgroundColor: AppColors.error,
              label: Text(item.badgeCount > 99 ? '99+' : '${item.badgeCount}'),
              child: AppIcon(item.icon, color: color, dimension: 22),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: color,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ]),
      ),
    );
  }
}
