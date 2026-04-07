import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/helpers.dart';
import '../models/trusted_contact_model.dart';

class ContactCard extends StatelessWidget {
  final TrustedContactModel contact;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  final int? batteryLevel;

  const ContactCard({
    super.key,
    required this.contact,
    this.onDelete,
    this.onTap,
    this.batteryLevel,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = contact.isApproved
        ? AppTheme.success
        : contact.isPending
            ? AppTheme.warning
            : AppTheme.error;

    final statusLabel = contact.isApproved
        ? 'Verified'
        : contact.isPending
            ? 'Pending'
            : 'Revoked';

    final showBattery = contact.isApproved && batteryLevel != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withAlpha(12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                AppHelpers.getInitials(contact.contactName),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          title: Text(
            contact.contactName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Text(
                contact.relationship,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  // Status badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // Battery badge — only for approved contacts with data
                  if (showBattery) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _batteryColor(batteryLevel!)
                            .withAlpha(30),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _batteryIcon(batteryLevel!),
                            size: 11,
                            color: _batteryColor(batteryLevel!),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${batteryLevel!}%',
                            style: TextStyle(
                              color: _batteryColor(batteryLevel!),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          trailing: onDelete != null
              ? IconButton(
                  icon: Icon(Icons.delete_outline,
                      color: AppTheme.error.withAlpha(180)),
                  onPressed: onDelete,
                  tooltip: 'Remove contact',
                )
              : null,
        ),
      ),
    );
  }

  /// Red when battery ≤ 20%, green when above 20%.
  Color _batteryColor(int level) =>
      level <= 20 ? const Color(0xFFF44336) : const Color(0xFF4CAF50);

  IconData _batteryIcon(int level) => AppHelpers.batteryIcon(level);
}
