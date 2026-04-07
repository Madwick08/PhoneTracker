import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/lost_mode_provider.dart';
import '../../widgets/custom_button.dart';

class LostModeScreen extends StatefulWidget {
  const LostModeScreen({super.key});

  @override
  State<LostModeScreen> createState() => _LostModeScreenState();
}

class _LostModeScreenState extends State<LostModeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  final _messageController =
      TextEditingController(text: 'This phone is lost. Please contact the owner.');

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _toggleLostMode(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final locationProvider = context.read<LocationProvider>();
    final lostMode = context.read<LostModeProvider>();
    final userId = auth.userId;
    if (userId == null) return;

    if (lostMode.isLostMode) {
      await lostMode.deactivateLostMode(userId);
    } else {
      // Fetch current location first
      final location =
          await locationProvider.fetchAndUploadCurrentLocation(userId);
      final lat = location?.latitude ?? 0.0;
      final lng = location?.longitude ?? 0.0;
      final battery = location?.batteryLevel ?? 100;

      await lostMode.activateLostMode(
        userId: userId,
        latitude: lat,
        longitude: lng,
        batteryLevel: battery,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lostMode = context.watch<LostModeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lost Mode'),
        backgroundColor: lostMode.isLostMode ? AppTheme.error : AppTheme.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),

            // Status visual
            AnimatedBuilder(
              animation: _pulseController,
              builder: (_, __) => Transform.scale(
                scale: lostMode.isLostMode
                    ? 1.0 + (_pulseController.value * 0.05)
                    : 1.0,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: lostMode.isLostMode
                        ? AppTheme.error.withAlpha(20)
                        : AppTheme.accentLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: lostMode.isLostMode
                          ? AppTheme.error.withAlpha(100)
                          : AppTheme.primary.withAlpha(60),
                      width: 3,
                    ),
                  ),
                  child: Icon(
                    lostMode.isLostMode
                        ? Icons.location_searching
                        : Icons.shield_outlined,
                    size: 64,
                    color: lostMode.isLostMode ? AppTheme.error : AppTheme.primary,
                  ),
                ),
              ),
            ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),

            const SizedBox(height: 24),

            Text(
              lostMode.isLostMode ? '🚨 Lost Mode Active' : 'Lost Mode',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: lostMode.isLostMode ? AppTheme.error : AppTheme.textPrimary,
                  ),
            ),

            const SizedBox(height: 8),

            Text(
              lostMode.isLostMode
                  ? 'Your trusted contacts are being notified.\nLocation updates every 10 minutes.'
                  : 'Activate to alert your trusted contacts\nand enable rapid location tracking.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),

            const SizedBox(height: 40),

            // Feature cards
            _FeatureRow(
              icon: Icons.location_on,
              label: 'Live Tracking',
              value: lostMode.isLostMode ? 'Every 10 min' : 'Activates on trigger',
              isActive: lostMode.isLostMode,
            ),
            const SizedBox(height: 12),
            _FeatureRow(
              icon: Icons.people_outline,
              label: 'Contact Alerts',
              value: lostMode.isLostMode ? 'Notified' : 'Standby',
              isActive: lostMode.isLostMode,
            ),
            const SizedBox(height: 12),

            // Alarm toggle
            _FeatureRow(
              icon: Icons.volume_up,
              label: 'Loud Alarm',
              value: lostMode.isAlarmActive ? 'Active' : 'Inactive',
              isActive: lostMode.isAlarmActive,
              trailing: Switch(
                value: lostMode.isAlarmActive,
                activeColor: AppTheme.primary,
                onChanged: (_) => lostMode.toggleAlarm(),
              ),
            ),

            const SizedBox(height: 32),

            // Lock screen message
            Text(
              'Lock Screen Message',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _messageController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Message shown on lock screen...',
                prefixIcon: Icon(Icons.message_outlined),
              ),
              onChanged: (v) => context.read<LostModeProvider>().setLockMessage(v),
            ),

            const SizedBox(height: 40),

            // Activate / Deactivate
            CustomButton(
              text: lostMode.isLostMode ? 'Deactivate Lost Mode' : '🚨 Activate Lost Mode',
              onPressed: () => _toggleLostMode(context),
              isLoading: lostMode.isLoading,
              backgroundColor:
                  lostMode.isLostMode ? AppTheme.error : null,
              width: double.infinity,
            ),

            if (lostMode.isLostMode) ...[
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.error.withAlpha(10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.error.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: AppTheme.error, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Lost mode will continue running in the background even if you close the app.',
                        style: TextStyle(
                            color: AppTheme.error.withAlpha(200), fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isActive;
  final Widget? trailing;

  const _FeatureRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isActive,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (isActive ? AppTheme.success : AppTheme.textLight)
                  .withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: isActive ? AppTheme.success : AppTheme.textLight,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                Text(value,
                    style: TextStyle(
                        color: isActive ? AppTheme.success : AppTheme.textLight,
                        fontSize: 12)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
