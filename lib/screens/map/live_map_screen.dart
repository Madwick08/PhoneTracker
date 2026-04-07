import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/location_provider.dart';
import '../../providers/contact_provider.dart';
import '../../widgets/map_preview_widget.dart';

class LiveMapScreen extends StatefulWidget {
  final String? trackedUserId;
  final String? trackedContactName;

  const LiveMapScreen({
    super.key,
    this.trackedUserId,
    this.trackedContactName,
  });

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startTracking());
  }

  void _startTracking() {
    final authUserId = context.read<AuthProvider>().userId;
    final targetUserId = widget.trackedUserId ?? authUserId;
    if (targetUserId == null) return;

    final locationProvider = context.read<LocationProvider>();
    locationProvider.startLiveTracking(targetUserId);
    locationProvider.loadLocationHistory(targetUserId);
  }

  @override
  void dispose() {
    context.read<LocationProvider>().stopLiveTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = context.watch<LocationProvider>();
    final latestLocation = locationProvider.latestLocation;
    final currentPos = locationProvider.currentPosition;
    final isTrustedContactView = widget.trackedUserId != null;
    final trackingLabel = widget.trackedContactName == null
        ? 'Live Tracking'
        : '${widget.trackedContactName}\'s Location';

    final auth = context.watch<AuthProvider>();
    int? displayBattery;
    if (isTrustedContactView && widget.trackedUserId != null) {
      final contactProvider = context.watch<ContactProvider>();
      try {
        final contact = contactProvider.contacts.firstWhere((c) => c.linkedUserId == widget.trackedUserId);
        displayBattery = contactProvider.getBatteryForContact(contact);
      } catch (_) {}
    } else {
      displayBattery = auth.user?.batteryLevel;
    }
    displayBattery ??= latestLocation?.batteryLevel ?? 0;

    final center = latestLocation != null
        ? LatLng(latestLocation.latitude, latestLocation.longitude)
        : currentPos != null
            ? LatLng(currentPos.latitude, currentPos.longitude)
            : const LatLng(14.5995, 120.9842); // Default: Manila

    // Build path points from history
    final pathPoints = locationProvider.locationHistory
        .map((l) => LatLng(l.latitude, l.longitude))
        .toList();

    return Scaffold(
      body: Stack(
        children: [
          // Full-screen map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: AppConstants.defaultZoom,
              minZoom: AppConstants.minZoom,
              maxZoom: AppConstants.maxZoom,
              onPositionChanged: (_, __) {},
            ),
            children: [
              // OpenStreetMap tile layer
              TileLayer(
                urlTemplate: AppConstants.osmTileUrl,
                userAgentPackageName: 'com.phonetracker.app',
                maxZoom: AppConstants.maxZoom,
              ),



              // Trusted contact location marker — GREEN
              // Own phone self-tracking marker — VIOLET
              if (latestLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(
                          latestLocation.latitude, latestLocation.longitude),
                      width: 60,
                      height: 60,
                      child: AnimatedLocationPin(
                        // Green when showing a contact, violet when showing our own device
                        color: isTrustedContactView
                            ? AppTheme.success
                            : AppTheme.primary,
                      ),
                    ),
                  ],
                ),

              // Your own phone location marker — always VIOLET
              if (currentPos != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point:
                          LatLng(currentPos.latitude, currentPos.longitude),
                      width: 40,
                      height: 40,
                      child: const AnimatedLocationPin(
                        color: AppTheme.primary, // Violet
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Top Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    // Back button
                    _MapButton(
                      icon: Icons.arrow_back,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    // Status pill
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(20),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: locationProvider.isTracking
                                    ? AppTheme.success
                                    : AppTheme.textLight,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                locationProvider.isTracking
                                    ? trackingLabel
                                    : 'Not tracking',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                            ),
                            if (latestLocation != null)
                              Flexible(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    AppHelpers.formatTimestamp(
                                        latestLocation.timestamp),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: AppTheme.textLight, fontSize: 12),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Info Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(25),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.accentLight,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (latestLocation != null) ...[
                    if (isTrustedContactView &&
                        widget.trackedContactName != null) ...[
                      Row(
                        children: [
                          // Green dot = contact icon
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: AppTheme.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.trackedContactName!,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            color: isTrustedContactView
                                ? AppTheme.success
                                : AppTheme.primary,
                            size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppHelpers.formatCoordinates(latestLocation.latitude,
                                latestLocation.longitude),
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.battery_std,
                            size: 16,
                            color: AppHelpers.batteryColor(displayBattery)),
                        const SizedBox(width: 6),
                        Text(
                          'Battery: $displayBattery%',
                          style: TextStyle(
                            color: AppHelpers.batteryColor(displayBattery),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Accuracy: ±${latestLocation.accuracy.toStringAsFixed(0)}m',
                          style: TextStyle(
                              color: AppTheme.textLight, fontSize: 12),
                        ),
                      ],
                    ),

                    // Map legend when tracking a contact
                    if (isTrustedContactView && currentPos != null) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _LegendDot(color: AppTheme.success),
                          const SizedBox(width: 6),
                          Text(
                            widget.trackedContactName ?? 'Contact',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(width: 16),
                          _LegendDot(color: AppTheme.primary),
                          const SizedBox(width: 6),
                          const Text(
                            'You',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ] else
                    Text(
                      'No location data available',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),

                  const SizedBox(height: 16),

                  // Locate button
                  _LocateButton(
                    label: isTrustedContactView
                        ? 'Locate Contact Device'
                        : 'Locate Phone',
                    onPressed: () {
                      if (latestLocation != null) {
                        _mapController.move(
                          LatLng(latestLocation.latitude,
                              latestLocation.longitude),
                          AppConstants.defaultZoom,
                        );
                      }
                    },
                  ),

                  // Lost Mode Alert — only shown when tracking a contact
                  if (isTrustedContactView) ...[
                    const SizedBox(height: 10),
                    _LostModeAlertMapButton(
                      userId: context.read<AuthProvider>().userId ?? '',
                      contactName: widget.trackedContactName ?? 'Contact',
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Zoom controls
          Positioned(
            right: 16,
            bottom: 280,
            child: Column(
              children: [
                _MapButton(
                  icon: Icons.add,
                  onPressed: () =>
                      _mapController.move(_mapController.camera.center,
                          _mapController.camera.zoom + 1),
                ),
                const SizedBox(height: 8),
                _MapButton(
                  icon: Icons.remove,
                  onPressed: () =>
                      _mapController.move(_mapController.camera.center,
                          _mapController.camera.zoom - 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  const _LegendDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _MapButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 8,
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, color: AppTheme.primary),
        onPressed: onPressed,
        splashRadius: 24,
      ),
    );
  }
}

class _LocateButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;
  const _LocateButton({required this.onPressed, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withAlpha(40),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.my_location, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Lost Mode Alert Button for Live Map ──
class _LostModeAlertMapButton extends StatefulWidget {
  final String userId;
  final String contactName;
  const _LostModeAlertMapButton({
    required this.userId,
    required this.contactName,
  });

  @override
  State<_LostModeAlertMapButton> createState() => _LostModeAlertMapButtonState();
}

class _LostModeAlertMapButtonState extends State<_LostModeAlertMapButton> {
  bool _isSending = false;

  Future<void> _sendAlert() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppTheme.error.withAlpha(20),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.warning_amber_rounded,
              color: AppTheme.error, size: 32),
        ),
        title: const Text('Send Lost Mode Alert?'),
        content: const Text(
          '"Phone Lost, Please surrender it to the nearest Police Station. Thank You!"\n\n'
          'This will be sent as a push notification to all your trusted contacts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isSending = true);

    try {
      final firestore = FirebaseFirestore.instance;
      
      // 1. Fetch current user's trusted contacts
      final snapshot = await firestore
          .collection(AppConstants.trustedContactsCollection)
          .where('userId', isEqualTo: widget.userId)
          .where('permissionStatus', isEqualTo: 'approved')
          .get();
          
      if (snapshot.docs.isEmpty) {
        throw Exception('No approved trusted contacts found to notify.');
      }
      
      // 2. Write a push notification request manually for each contact
      final batch = firestore.batch();
      
      for (var doc in snapshot.docs) {
        final contactData = doc.data();
        final linkedUserId = contactData['linkedUserId'] as String?;
        
        if (linkedUserId != null && linkedUserId.isNotEmpty) {
          final notifRef = firestore.collection(AppConstants.notificationsCollection).doc();
          batch.set(notifRef, {
            'userId': linkedUserId, // Target contact
            'title': '🚨 Phone Lost - ${widget.contactName}',
            'message': 'Phone Lost, Please surrender it to the nearest Police Station. Thank You!',
            'type': AppConstants.notifTypeLostMode,
            'isRead': false,
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
      }
      
      await batch.commit();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Lost Mode alert sent to all trusted contacts!',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Failed to send alert: $e',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.error.withAlpha(10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.error.withAlpha(80), width: 1.5),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _isSending ? null : _sendAlert,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isSending)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppTheme.error,
                      ),
                    )
                  else
                    Icon(Icons.campaign_rounded,
                        color: AppTheme.error, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _isSending ? 'Sending Alert...' : '🚨 Lost Mode Alert',
                    style: TextStyle(
                      color: AppTheme.error,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
