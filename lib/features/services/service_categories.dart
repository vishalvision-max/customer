import 'package:flutter/material.dart';
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/constants.dart';

class ServiceCategory {
  final String id;
  final String titleKey;
  final String subtitleKey;
  final IconData icon;
  final Color color;

  const ServiceCategory({
    required this.id,
    required this.titleKey,
    required this.subtitleKey,
    required this.icon,
    required this.color,
  });
}

const List<ServiceCategory> kServiceCategories = [
  ServiceCategory(
    id: 'ac',
    titleKey: 'categoryAc',
    subtitleKey: 'categoryAcSubtitle',
    icon: Icons.ac_unit,
    color: AppColors.primary,
  ),
  ServiceCategory(
    id: 'plumbing',
    titleKey: 'categoryPlumbing',
    subtitleKey: 'categoryPlumbingSubtitle',
    icon: Icons.plumbing,
    color: AppColors.secondary,
  ),
  ServiceCategory(
    id: 'electrician',
    titleKey: 'categoryElectrician',
    subtitleKey: 'categoryElectricianSubtitle',
    icon: Icons.electrical_services,
    color: AppColors.accent,
  ),
  ServiceCategory(
    id: 'cleaning',
    titleKey: 'categoryCleaning',
    subtitleKey: 'categoryCleaningSubtitle',
    icon: Icons.cleaning_services,
    color: AppColors.success,
  ),
  ServiceCategory(
    id: 'appliance',
    titleKey: 'categoryAppliance',
    subtitleKey: 'categoryApplianceSubtitle',
    icon: Icons.kitchen,
    color: AppColors.primary,
  ),
  ServiceCategory(
    id: 'painting',
    titleKey: 'categoryPainting',
    subtitleKey: 'categoryPaintingSubtitle',
    icon: Icons.format_paint,
    color: AppColors.secondary,
  ),
  ServiceCategory(
    id: 'carpentry',
    titleKey: 'categoryCarpentry',
    subtitleKey: 'categoryCarpentrySubtitle',
    icon: Icons.handyman_outlined,
    color: AppColors.accent,
  ),
  ServiceCategory(
    id: 'pest',
    titleKey: 'categoryPest',
    subtitleKey: 'categoryPestSubtitle',
    icon: Icons.bug_report_outlined,
    color: AppColors.danger,
  ),
];

class ServiceCategoryCard extends StatelessWidget {
  final ServiceCategory category;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  const ServiceCategoryCard({
    super.key,
    required this.category,
    required this.title,
    required this.subtitle,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? category.color
        : AppThemeColors.divider(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor.withOpacity(0.6)),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 33,
                width: 38,
                decoration: BoxDecoration(
                  color: category.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(category.icon, color: category.color, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppThemeColors.textSecondary(context),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ServiceCategoryGrid extends StatelessWidget {
  final List<ServiceCategory> categories;
  final Translator t;
  final ServiceCategory? selected;
  final ValueChanged<ServiceCategory> onSelected;
  final bool showSubtitle;

  const ServiceCategoryGrid({
    super.key,
    required this.categories,
    required this.t,
    required this.onSelected,
    this.selected,
    this.showSubtitle = true,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const crossAxisCount = 2;
        const spacing = 12.0;
        final width = constraints.maxWidth;
        final itemWidth =
            (width - spacing * (crossAxisCount - 1)) / crossAxisCount;
        final textScale = MediaQuery.textScaleFactorOf(context);
        final baseHeight = itemWidth * (showSubtitle ? 1.3 : 1.05);
        final itemHeight = (baseHeight * textScale) + 12;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            mainAxisExtent: itemHeight,
          ),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final category = categories[index];
            return ServiceCategoryCard(
              category: category,
              title: t(category.titleKey),
              subtitle: showSubtitle ? t(category.subtitleKey) : '',
              selected: selected?.id == category.id,
              onTap: () => onSelected(category),
            );
          },
        );
      },
    );
  }
}
