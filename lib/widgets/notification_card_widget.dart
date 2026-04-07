import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/helpers.dart';
import '../models/notification_model.dart';
import '../core/constants/app_constants.dart';

class NotificationCard extends StatefulWidget {
  final NotificationModel notification;
  final VoidCallback? onRead;

  const NotificationCard({
    super.key,
    required this.notification,
    this.onRead,
  });

  @override
  State<NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<NotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppConstants.animationMedium,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData get _typeIcon {
    switch (widget.notification.type) {
      case AppConstants.notifTypeBatteryAlert:
        return Icons.battery_alert;
      case AppConstants.notifTypeLostMode:
        return Icons.location_searching;
      case AppConstants.notifTypeOffline:
        return Icons.signal_wifi_off;
      default:
        return Icons.location_on;
    }
  }

  Color get _typeColor {
    switch (widget.notification.type) {
      case AppConstants.notifTypeBatteryAlert:
        return AppTheme.error;
      case AppConstants.notifTypeLostMode:
        return AppTheme.warning;
      case AppConstants.notifTypeOffline:
        return AppTheme.textSecondary;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notif = widget.notification;

    return SlideTransition(
      position: _slideAnimation,
      child: GestureDetector(
        onTap: () {
          setState(() => _isExpanded = !_isExpanded);
          if (!notif.isRead) widget.onRead?.call();
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: notif.isRead
                ? AppTheme.cardColor
                : AppTheme.accentLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: notif.isRead
                  ? Colors.transparent
                  : _typeColor.withAlpha(60),
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withAlpha(10),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _typeColor.withAlpha(25),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_typeIcon, color: _typeColor, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notif.title,
                            style:
                                Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppHelpers.formatTimestamp(notif.timestamp),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (!notif.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _typeColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    Icon(
                      _isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: AppTheme.textLight,
                    ),
                  ],
                ),
                if (_isExpanded) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Text(
                    notif.message,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (notif.hasLocation) ...[
                    const SizedBox(height: 12),
                    Text(
                      '📍 ${AppHelpers.formatCoordinates(notif.latitude!, notif.longitude!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final url = AppHelpers.getGoogleMapsLink(
                            notif.latitude!, notif.longitude!);
                        final uri = Uri.parse(url);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withAlpha(15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.map_outlined,
                                color: AppTheme.primary, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Open in Maps',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
