import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';

class MapPreviewWidget extends StatelessWidget {
  final double? latitude;
  final double? longitude;
  final double height;
  final VoidCallback? onTap;

  const MapPreviewWidget({
    super.key,
    this.latitude,
    this.longitude,
    this.height = 180,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (latitude == null || longitude == null) {
      return _NoLocationWidget(height: height, onTap: onTap);
    }

    final center = LatLng(latitude!, longitude!);

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: height,
          child: AbsorbPointer(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: AppConstants.defaultZoom,
              ),
              children: [
                TileLayer(
                  urlTemplate: AppConstants.osmTileUrl,
                  userAgentPackageName: 'com.phonetracker.app',
                  maxZoom: AppConstants.maxZoom,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: center,
                      width: 50,
                      height: 50,
                      child: const AnimatedLocationPin(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoLocationWidget extends StatelessWidget {
  final double height;
  final VoidCallback? onTap;

  const _NoLocationWidget({required this.height, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppTheme.accentLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off_outlined,
              size: 40,
              color: AppTheme.primaryLight,
            ),
            const SizedBox(height: 8),
            Text(
              'No location data yet',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap to refresh',
              style: TextStyle(
                color: AppTheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pulsing animated location pin marker
class AnimatedLocationPin extends StatefulWidget {
  final Color color;

  const AnimatedLocationPin({
    super.key,
    this.color = AppTheme.primary,
  });

  @override
  State<AnimatedLocationPin> createState() => _AnimatedLocationPinState();
}

class _AnimatedLocationPinState extends State<AnimatedLocationPin>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.8, end: 1.2).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Pulse ring
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (_, __) => Transform.scale(
            scale: _pulseAnimation.value,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: widget.color.withAlpha(40),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        // Center dot
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: widget.color.withAlpha(100),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        // Pin drop shadow
        Positioned(
          bottom: 4,
          child: Container(
            width: 8,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(30),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ],
    );
  }
}
