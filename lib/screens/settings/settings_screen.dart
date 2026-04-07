import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryGradient,
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        AppHelpers.getInitials(user?.name ?? 'User'),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.name ?? 'User',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? '',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withAlpha(210),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.phone ?? '',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withAlpha(190),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Account section
            _SettingsSection(
              title: 'Account',
              items: [
                _SettingsItem(
                  icon: Icons.phone_outlined,
                  label: 'My Phone Number',
                  value: user?.phone ?? 'Not set',
                ),
                _SettingsItem(
                  icon: Icons.devices_outlined,
                  label: 'Device ID',
                  value: user?.deviceId.isEmpty == false
                      ? '${user!.deviceId.substring(0, 8)}...'
                      : 'Unknown',
                ),
                _SettingsItem(
                  icon: Icons.lock_outline,
                  label: 'Change Password',
                  onTap: () => _changePassword(context),
                ),
              ],
            ),

            _SettingsSection(
              title: 'Tracking',
              items: [
                _SettingsItem(
                  icon: Icons.update,
                  label: 'Auto Location Update',
                  value: 'Every 2 hours',
                ),
                _SettingsItem(
                  icon: Icons.location_searching,
                  label: 'Lost Mode Update',
                  value: 'Every 10 minutes',
                ),
                _SettingsItem(
                  icon: Icons.battery_alert,
                  label: 'Battery Alert Threshold',
                  value: '${AppConstants.batteryAlertThreshold}%',
                ),
              ],
            ),

            _SettingsSection(
              title: 'Security',
              items: [
                _SettingsItem(
                  icon: Icons.people_outline,
                  label: 'Trusted Contacts',
                  value: 'Max ${AppConstants.maxTrustedContacts}',
                  onTap: () => Navigator.pushNamed(
                      context, AppConstants.routeContacts),
                ),
                _SettingsItem(
                  icon: Icons.verified_user_outlined,
                  label: 'OTP Expiry',
                  value: '${AppConstants.otpExpiryMinutes} minutes',
                ),
              ],
            ),

            _SettingsSection(
              title: 'About',
              items: [
                _SettingsItem(
                  icon: Icons.info_outline,
                  label: 'App Version',
                  value: AppConstants.appVersion,
                ),
                _SettingsItem(
                  icon: Icons.map_outlined,
                  label: 'Map Provider',
                  value: 'OpenStreetMap',
                ),
              ],
            ),

            // Sign Out
            Padding(
              padding: const EdgeInsets.all(24),
              child: CustomButton(
                text: 'Sign Out',
                isOutlined: true,
                icon: Icons.logout,
                onPressed: () => _confirmSignOut(context, auth),
                width: double.infinity,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _changePassword(BuildContext context) {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Password updated!')),
              );
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await auth.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(
                    context, AppConstants.routeLogin);
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> items;

  const _SettingsSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(8),
                blurRadius: 8,
              ),
            ],
          ),
          child: Column(
            children: items.asMap().entries.map((e) {
              final isLast = e.key == items.length - 1;
              return Column(
                children: [
                  e.value,
                  if (!isLast)
                    const Divider(height: 1, indent: 56),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  const _SettingsItem({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading:
          Icon(icon, color: AppTheme.primary, size: 22),
      title: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      trailing: value != null
          ? Text(
              value!,
              style: TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13),
            )
          : onTap != null
              ? const Icon(Icons.chevron_right, color: AppTheme.textLight)
              : null,
      onTap: onTap,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
