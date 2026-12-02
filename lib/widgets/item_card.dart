import 'package:flutter/material.dart';
import '../models/items.dart';
import 'item_photo.dart';

class ItemCard extends StatelessWidget {
  final Item item;
  final VoidCallback onTap;

  const ItemCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  Widget _buildTitlePhoto(BuildContext context) {
    const double size = 44;
    final isLost = item.status.toLowerCase() == 'lost';
    final raw = item.imageUrl?.trim() ?? '';

    if (raw.startsWith('data:image') ||
        raw.startsWith('http://') ||
        raw.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ItemPhoto(
          imageUrl: raw,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: item.isClaimed
            ? Colors.green.shade50
            : (isLost ? Colors.orange.shade50 : Colors.blue.shade50),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        item.isClaimed
            ? Icons.check_circle
            : (isLost ? Icons.search : Icons.inventory_2_outlined),
        size: 20,
        color: item.isClaimed
            ? Colors.green.shade700
            : (isLost ? Colors.orange.shade800 : Colors.blue.shade800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLost = item.status.toLowerCase() == 'lost';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: item.isClaimed ? Colors.green.shade50.withValues(alpha: 0.45) : null,
      shape: item.isClaimed
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.green.shade300),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildTitlePhoto(context),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: item.isClaimed
                                      ? Colors.green.shade900
                                      : null,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: item.isClaimed
                                ? Colors.green.shade100
                                : (isLost
                                    ? Colors.orange.shade50
                                    : Colors.blue.shade50),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: item.isClaimed
                                  ? Colors.green.shade400
                                  : (isLost
                                      ? Colors.orange.shade200
                                      : Colors.blue.shade200),
                            ),
                          ),
                          child: Text(
                            item.isClaimed ? 'Found / Claimed' : item.status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: item.isClaimed
                                  ? Colors.green.shade900
                                  : (isLost
                                      ? Colors.orange.shade900
                                      : Colors.blue.shade900),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.category} • ${item.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Contact: ${item.contact}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                color: item.isClaimed
                    ? Colors.green.shade700
                    : scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}