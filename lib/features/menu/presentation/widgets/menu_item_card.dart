import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/menu_entities.dart';
import '../menu_access.dart';

class MenuItemCard extends StatelessWidget {
  const MenuItemCard({
    super.key,
    required this.item,
    required this.currency,
    required this.onTap,
    this.canEdit = false,
    this.updating = false,
    this.onToggle,
  });

  final MenuItem item;
  final String currency;
  final VoidCallback onTap;
  final bool canEdit;
  final bool updating;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final price = item.fromPrice;
    final multi = item.variants.length > 1;
    return InkWell(
      borderRadius: AppRadius.lgAll,
      onTap: onTap,
      child: NeuContainer(
        depth: NeuDepth.raisedSm,
        radius: AppRadius.lg,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            _Thumb(url: item.imageUrl),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.categoryName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        price == null
                            ? 'No price'
                            : '${multi ? 'from ' : ''}${moneyText(price, currency)}',
                        style: const TextStyle(
                          color: AppColors.brandStrong,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!item.isActive)
                        const StatusPill('Hidden', tone: PillTone.neutral)
                      else if (!item.isAvailable)
                        const StatusPill('Sold out', tone: PillTone.danger),
                      if (item.isFeatured)
                        const Icon(
                          LucideIcons.star,
                          size: 14,
                          color: AppColors.warning,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (canEdit)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: item.isAvailable,
                    onChanged: updating ? null : (_) => onToggle?.call(),
                  ),
                  Text(
                    item.isAvailable ? 'Available' : 'Sold out',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: 64,
      height: 64,
      color: AppColors.brandSoft,
      child: const Icon(LucideIcons.utensils, color: AppColors.brand),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: 64,
        height: 64,
        child: url == null
            ? placeholder
            : Image.network(
                url!,
                fit: BoxFit.cover,
                cacheWidth: 192,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
