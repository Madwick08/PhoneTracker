import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/helpers.dart';

class BatteryIndicatorWidget extends StatefulWidget {
  final int level;
  final bool showLabel;
  final bool isLarge;
  final Color? colorOverride;

  const BatteryIndicatorWidget({
    super.key,
    required this.level,
    this.showLabel = true,
    this.isLarge = false,
    this.colorOverride,
  });

  @override
  State<BatteryIndicatorWidget> createState() =>
      _BatteryIndicatorWidgetState();
}

class _BatteryIndicatorWidgetState extends State<BatteryIndicatorWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.level <= 20) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.colorOverride ?? AppHelpers.batteryColor(widget.level);
    final icon = AppHelpers.batteryIcon(widget.level);
    final isLow = widget.level <= 20;
    final iconSize = widget.isLarge ? 36.0 : 24.0;
    final fontSize = widget.isLarge ? 20.0 : 14.0;

    return ScaleTransition(
      scale: isLow ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: iconSize),
          if (widget.showLabel) ...[
            const SizedBox(width: 6),
            Text(
              '${widget.level}%',
              style: TextStyle(
                color: color,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BatteryCard extends StatelessWidget {
  final int level;

  const BatteryCard({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final color = level <= 20 ? AppTheme.error : AppTheme.success;
    final isLow = level <= 20;
    final statusText =
        isLow ? 'Needs charging soon' : level <= 50 ? 'Moderate battery' : 'Battery is healthy';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLow ? AppTheme.error.withAlpha(12) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLow
              ? AppTheme.error.withAlpha(50)
              : AppTheme.primary.withAlpha(35),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(18),
              shape: BoxShape.circle,
            ),
            child: BatteryIndicatorWidget(
              level: level,
              showLabel: false,
              colorOverride: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Battery Status',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textLight,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$level%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isLow ? AppTheme.error : AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: level / 100,
                    minHeight: 6,
                    backgroundColor: AppTheme.primary.withAlpha(14),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
