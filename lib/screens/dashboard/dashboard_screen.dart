import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/contact_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/lost_mode_provider.dart';
import '../../widgets/map_preview_widget.dart';
import '../../widgets/contact_card_widget.dart';
import '../../widgets/loading_skeleton.dart';
import '../map/live_map_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.userId;
    if (userId == null) return;

    context.read<ContactProvider>().subscribeToContacts(userId);
    context.read<NotificationProvider>().subscribeToNotifications(userId);
    await context
        .read<LocationProvider>()
        .fetchAndUploadCurrentLocation(userId);

    if (authProvider.user != null) {
      context
          .read<LostModeProvider>()
          .setInitialState(authProvider.user!.isLostMode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final locationProvider = context.watch<LocationProvider>();
    final contactProvider = context.watch<ContactProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final lostMode = context.watch<LostModeProvider>();

    final user = auth.user;
    final lat = locationProvider.latestLocation?.latitude;
    final lng = locationProvider.latestLocation?.longitude;
    // Always read OWN battery from the user document — never from
    // locationProvider.latestLocation which can be a contact's location.
    final batteryLevel = user?.batteryLevel ?? 100;
    final firstName = user?.name.split(' ').first ?? 'User';
    final isProtected = !lostMode.isLostMode;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: RefreshIndicator(
          color: AppTheme.primary,
          displacement: 80,
          onRefresh: () async {
            if (auth.userId != null) {
              await context
                  .read<LocationProvider>()
                  .fetchAndUploadCurrentLocation(auth.userId!);
              await auth.refreshUser();
            }
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              // ─── Premium App Bar ───────────────────────────────────────
              SliverAppBar(
                expandedHeight: 200,
                floating: false,
                pinned: true,
                elevation: 0,
                backgroundColor: AppTheme.primary,
                systemOverlayStyle: SystemUiOverlayStyle.light,
                actions: [
                  _NotificationButton(hasUnread: notifProvider.hasUnread,
                    onTap: () => Navigator.pushNamed(
                        context, AppConstants.routeNotifications),
                  ),
                  const SizedBox(width: 4),
                  _IconActionButton(
                    icon: Icons.tune_rounded,
                    onTap: () => Navigator.pushNamed(
                        context, AppConstants.routeSettings),
                  ),
                  const SizedBox(width: 8),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.parallax,
                  background: _DashboardHeader(
                    firstName: firstName,
                    isProtected: isProtected,
                    isLostMode: lostMode.isLostMode,
                    pulseController: _pulseController,
                  ),
                ),
              ),

              // ─── Body ──────────────────────────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([

                    // ── Quick Stats Row ──
                    _QuickStatsRow(
                      batteryLevel: batteryLevel,
                      isLostMode: lostMode.isLostMode,
                      contactCount: contactProvider.contacts.length,
                    )
                        .animate()
                        .fadeIn(duration: 500.ms)
                        .slideY(begin: 0.15, duration: 500.ms, curve: Curves.easeOut),

                    const SizedBox(height: 28),

                    // ── Map Section ──
                    _SectionHeader(
                      title: 'Last Known Location',
                      icon: Icons.location_on_rounded,
                      trailing: lat != null && lng != null
                          ? _CoordChip(lat: lat, lng: lng)
                          : null,
                    ),
                    const SizedBox(height: 12),

                    _MapCard(
                      lat: lat,
                      lng: lng,
                      isLoading: locationProvider.isLoading,
                      timestamp: locationProvider.latestLocation?.timestamp,
                      onTap: () async {
                        await Navigator.pushNamed(context, AppConstants.routeMap);
                        if (context.mounted && auth.userId != null) {
                          context.read<LocationProvider>().fetchAndUploadCurrentLocation(auth.userId!);
                        }
                      },
                    )
                        .animate()
                        .fadeIn(delay: 80.ms, duration: 500.ms)
                        .slideY(begin: 0.1, duration: 500.ms, curve: Curves.easeOut),

                    const SizedBox(height: 28),

                    // ── Device Status ──
                    _SectionHeader(
                      title: 'Device Status',
                      icon: Icons.phone_android_rounded,
                    ),
                    const SizedBox(height: 12),

                    _DeviceStatusCard(
                      batteryLevel: batteryLevel,
                      isLostMode: lostMode.isLostMode,
                    )
                        .animate()
                        .fadeIn(delay: 160.ms, duration: 500.ms)
                        .slideY(begin: 0.1, duration: 500.ms, curve: Curves.easeOut),

                    const SizedBox(height: 28),

                    // ── Trusted Contacts ──
                    _SectionHeader(
                      title: 'Trusted Contacts',
                      icon: Icons.shield_rounded,
                      trailing: TextButton.icon(
                        onPressed: () => Navigator.pushNamed(
                            context, AppConstants.routeContacts),
                        icon: const Icon(Icons.manage_accounts_rounded, size: 16),
                        label: const Text('Manage'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primary,
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (contactProvider.contacts.isEmpty)
                      _EmptyContactsCard(
                        onAdd: () => Navigator.pushNamed(
                            context, AppConstants.routeContacts),
                      )
                          .animate()
                          .fadeIn(delay: 240.ms, duration: 500.ms)
                    else
                      _ContactsList(
                        contacts: contactProvider.contacts.take(3).toList(),
                        onContactTap: (c) async {
                          if (!c.isApproved) return;
                          final trackedUserId = await context
                              .read<ContactProvider>()
                              .resolveContactUserId(c);
                          if (!context.mounted) return;
                          if (trackedUserId == null || trackedUserId.isEmpty) {
                            final message = context
                                    .read<ContactProvider>()
                                    .errorMessage ??
                                'Location for ${c.contactName} is not available.';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                content: Text(message),
                              ),
                            );
                            return;
                          }
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LiveMapScreen(
                                trackedUserId: trackedUserId,
                                trackedContactName: c.contactName,
                              ),
                            ),
                          );
                          if (context.mounted && auth.userId != null) {
                            context.read<LocationProvider>().fetchAndUploadCurrentLocation(auth.userId!);
                          }
                        },
                      ).animate().fadeIn(delay: 240.ms, duration: 500.ms),

                    const SizedBox(height: 100),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashboard Header
// ─────────────────────────────────────────────────────────────────────────────

class _DashboardHeader extends StatelessWidget {
  final String firstName;
  final bool isProtected;
  final bool isLostMode;
  final AnimationController pulseController;

  const _DashboardHeader({
    required this.firstName,
    required this.isProtected,
    required this.isLostMode,
    required this.pulseController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            top: -30,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(13),
              ),
            ),
          ),
          Positioned(
            top: 20,
            right: 60,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(10),
              ),
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 88, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Good ${_greeting()}, $firstName 👋',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.3,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _StatusPill(
                            isLostMode: isLostMode,
                            pulseController: pulseController,
                          ),
                        ],
                      ),
                    ),
                    // Shield badge
                    _ShieldBadge(isProtected: isProtected),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }
}

class _StatusPill extends StatelessWidget {
  final bool isLostMode;
  final AnimationController pulseController;

  const _StatusPill({required this.isLostMode, required this.pulseController});

  @override
  Widget build(BuildContext context) {
    final color = isLostMode ? AppTheme.error : AppTheme.success;
    final label = isLostMode ? 'Lost Mode Active' : 'Phone Protected';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(50)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulseController,
            builder: (_, __) => Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(
                    color: color.withAlpha(
                        (pulseController.value * 150).toInt()),
                    blurRadius: 6,
                    spreadRadius: 2,
                  )
                ],
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withAlpha(230),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldBadge extends StatelessWidget {
  final bool isProtected;
  const _ShieldBadge({required this.isProtected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(22),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withAlpha(60), width: 1.5),
      ),
      child: Icon(
        isProtected ? Icons.shield_rounded : Icons.shield_outlined,
        color: isProtected ? AppTheme.success : AppTheme.error,
        size: 26,
      ),
    )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1.0, 1.0),
          duration: 2000.ms,
          curve: Curves.easeInOut,
        );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Action Buttons
// ─────────────────────────────────────────────────────────────────────────────

class _NotificationButton extends StatelessWidget {
  final bool hasUnread;
  final VoidCallback onTap;
  const _NotificationButton({required this.hasUnread, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_rounded, color: Colors.white),
          onPressed: onTap,
          tooltip: 'Notifications',
        ),
        if (hasUnread)
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: Colors.orange,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.primary, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}

class _IconActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconActionButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, color: Colors.white),
      onPressed: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick Stats Row
// ─────────────────────────────────────────────────────────────────────────────

class _QuickStatsRow extends StatelessWidget {
  final int batteryLevel;
  final bool isLostMode;
  final int contactCount;

  const _QuickStatsRow({
    required this.batteryLevel,
    required this.isLostMode,
    required this.contactCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.battery_charging_full_rounded,
            iconColor: _batteryColor(batteryLevel),
            label: 'Battery',
            value: '$batteryLevel%',
            valueColor: _batteryColor(batteryLevel),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.security_rounded,
            iconColor:
                isLostMode ? AppTheme.error : AppTheme.success,
            label: 'Status',
            value: isLostMode ? 'Lost' : 'Safe',
            valueColor: isLostMode ? AppTheme.error : AppTheme.success,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.people_alt_rounded,
            iconColor: AppTheme.primary,
            label: 'Contacts',
            value: '$contactCount',
            valueColor: AppTheme.primary,
          ),
        ),
      ],
    );
  }

  Color _batteryColor(int level) {
    if (level <= 20) return AppTheme.error; // red at 20% and below
    return AppTheme.success;               // green above 20%
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: iconColor.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: valueColor,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section Header
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? trailing;

  const _SectionHeader({
    required this.title,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppTheme.primary.withAlpha(18),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppTheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1F36),
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Map Card
// ─────────────────────────────────────────────────────────────────────────────

class _MapCard extends StatelessWidget {
  final double? lat;
  final double? lng;
  final bool isLoading;
  final DateTime? timestamp;
  final VoidCallback onTap;

  const _MapCard({
    required this.lat,
    required this.lng,
    required this.isLoading,
    required this.timestamp,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withAlpha(25),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // Map preview
            isLoading
                ? const LoadingSkeleton(height: 200)
                : MapPreviewWidget(
                    latitude: lat,
                    longitude: lng,
                    height: 200,
                    onTap: onTap,
                  ),

            // Footer bar
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  if (timestamp != null) ...[
                    Icon(Icons.access_time_rounded,
                        size: 13, color: Colors.grey.shade400),
                    const SizedBox(width: 5),
                    Text(
                      'Updated ${AppHelpers.formatTimestamp(timestamp!)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (lat != null && lng != null)
                    GestureDetector(
                      onTap: onTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withAlpha(15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.open_in_full_rounded,
                                size: 11, color: AppTheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              AppHelpers.formatShortCoordinates(lat!, lng!),
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Device Status Card
// ─────────────────────────────────────────────────────────────────────────────

class _DeviceStatusCard extends StatelessWidget {
  final int batteryLevel;
  final bool isLostMode;

  const _DeviceStatusCard({
    required this.batteryLevel,
    required this.isLostMode,
  });

  Color get _batteryColor {
    if (batteryLevel <= 20) return AppTheme.error; // red at 20% and below
    return AppTheme.success;                        // green above 20%
  }

  IconData get _batteryIcon {
    if (batteryLevel <= 20) return Icons.battery_alert_rounded;
    if (batteryLevel <= 50) return Icons.battery_4_bar_rounded;
    return Icons.battery_full_rounded;
  }

  String get _batteryLabel {
    if (batteryLevel <= 20) return 'Low battery — charge soon';
    if (batteryLevel <= 50) return 'Battery is moderate';
    return 'Battery is healthy';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Battery Row ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Row(
              children: [
                // Icon badge
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _batteryColor.withAlpha(22),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_batteryIcon, size: 26, color: _batteryColor),
                ),
                const SizedBox(width: 14),
                // Percentage + label
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$batteryLevel',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: _batteryColor,
                              letterSpacing: -1.5,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '%',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _batteryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _batteryLabel,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // ── Progress bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: batteryLevel / 100,
                    minHeight: 10,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(_batteryColor),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('0%',
                        style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade400,
                            fontWeight: FontWeight.w500)),
                    Text('100%',
                        style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade400,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
          ),
          if (isLostMode) ...[
            Divider(height: 1, color: Colors.grey.shade100),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withAlpha(15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.location_searching_rounded,
                      color: AppTheme.error,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🚨 Lost Mode Active',
                          style: TextStyle(
                            color: AppTheme.error,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Location updating every 10 minutes',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Contacts List
// ─────────────────────────────────────────────────────────────────────────────

class _ContactsList extends StatelessWidget {
  final List<dynamic> contacts;
  final Function(dynamic) onContactTap;

  const _ContactsList({
    required this.contacts,
    required this.onContactTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: contacts.asMap().entries.map((entry) {
            final index = entry.key;
            final c = entry.value;
            return Column(
              children: [
                ContactCard(
                  contact: c,
                  onTap: () => onContactTap(c),
                ).animate().fadeIn(
                      delay: Duration(milliseconds: 80 * index),
                      duration: 400.ms,
                    ),
                if (index < contacts.length - 1)
                  Divider(
                    height: 1,
                    indent: 70,
                    color: Colors.grey.shade100,
                  ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty Contacts Card
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyContactsCard extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyContactsCard({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onAdd,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.primary.withAlpha(40),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withAlpha(10),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primary.withAlpha(12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_add_alt_1_rounded,
                size: 36,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No trusted contacts yet',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1F36),
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Tap to add up to 3 trusted contacts',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                'Add Contact',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Coord Chip
// ─────────────────────────────────────────────────────────────────────────────

class _CoordChip extends StatelessWidget {
  final double lat;
  final double lng;
  const _CoordChip({required this.lat, required this.lng});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primary.withAlpha(12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.gps_fixed_rounded, size: 11, color: AppTheme.primary),
          const SizedBox(width: 4),
          Text(
            AppHelpers.formatShortCoordinates(lat, lng),
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
