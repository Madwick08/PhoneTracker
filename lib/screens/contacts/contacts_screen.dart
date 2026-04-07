import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/contact_provider.dart';
import '../../models/trusted_contact_model.dart';
import '../../widgets/contact_card_widget.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_skeleton.dart';
import 'add_contact_screen.dart';
import '../map/live_map_screen.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final contactProvider = context.watch<ContactProvider>();
    final userId = auth.userId ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trusted Contacts'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: contactProvider.isLoading && contactProvider.contacts.isEmpty
          ? const ContactListSkeleton()
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Header info card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: AppTheme.cardGradient,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.shield_outlined,
                                color: Colors.white, size: 32),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Trusted Contacts',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    '${contactProvider.contactCount}/${AppConstants.maxTrustedContacts} contacts added',
                                    style: TextStyle(
                                        color: Colors.white.withAlpha(210),
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 400.ms),

                      const SizedBox(height: 24),

                      if (contactProvider.errorMessage != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.error.withAlpha(15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            contactProvider.errorMessage!,
                            style: TextStyle(
                                color: AppTheme.error, fontSize: 13),
                          ),
                        ),

                      // Contacts list
                      if (contactProvider.contacts.isEmpty)
                        _EmptyState(
                          onAdd: () => _navigateToAdd(context, userId),
                        )
                      else ...[
                        ...contactProvider.contacts.asMap().entries.map((e) {
                          final contact = e.value;
                          return ContactCard(
                            contact: contact,
                            batteryLevel: contactProvider
                                .getBatteryForContact(contact),
                            onDelete: () => _confirmDelete(
                                context, contact.id, userId, contactProvider),
                            onTap: () => _openContactLocation(
                                context, contact, contactProvider),
                          ).animate().fadeIn(
                              delay: (e.key * 100).ms, duration: 400.ms);
                        }),
                      ],

                      const SizedBox(height: 24),

                      if (contactProvider.canAddMore)
                        CustomButton(
                          text: 'Add Trusted Contact',
                          icon: Icons.person_add_outlined,
                          onPressed: () => _navigateToAdd(context, userId),
                          width: double.infinity,
                        ).animate().fadeIn(delay: 200.ms),

                      if (!contactProvider.canAddMore)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.accentLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '✓ Maximum ${AppConstants.maxTrustedContacts} trusted contacts reached',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),

                      const SizedBox(height: 20),
                    ]),
                  ),
                ),
              ],
            ),
    );
  }

  void _navigateToAdd(BuildContext context, String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => AddContactScreen(userId: userId)),
    );
  }

  void _confirmDelete(BuildContext context, String contactId, String userId,
      ContactProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove Contact'),
        content: const Text(
            'Are you sure you want to remove this trusted contact?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () {
              Navigator.pop(ctx);
              provider.removeContact(contactId, userId);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  Future<void> _openContactLocation(BuildContext context,
      TrustedContactModel contact, ContactProvider provider) async {
    if (!contact.isApproved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only verified contacts can be tracked on the map.'),
        ),
      );
      return;
    }

    final trackedUserId = await provider.resolveContactUserId(contact);
    if (!context.mounted) return;

    if (trackedUserId == null || trackedUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ??
                'Location for ${contact.contactName} is not available.',
          ),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LiveMapScreen(
          trackedUserId: trackedUserId,
          trackedContactName: contact.contactName,
        ),
      ),
    );
    if (context.mounted) {
      final auth = context.read<AuthProvider>();
      if (auth.userId != null) {
        context.read<LocationProvider>().fetchAndUploadCurrentLocation(auth.userId!);
      }
    }
  }
}

// ── Lost Mode Alert Button Widget ──
class _LostModeAlertButton extends StatefulWidget {
  final String userId;
  const _LostModeAlertButton({required this.userId});

  @override
  State<_LostModeAlertButton> createState() => _LostModeAlertButtonState();
}

class _LostModeAlertButtonState extends State<_LostModeAlertButton> {
  bool _isSending = false;

  Future<void> _sendLostModeAlert() async {
    // Show confirmation dialog first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: AppTheme.error.withAlpha(20),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.warning_amber_rounded,
              color: AppTheme.error, size: 36),
        ),
        title: const Text('Activate Lost Mode Alert'),
        content: const Text(
          'This will send a push notification to ALL your trusted contacts saying:\n\n'
          '"Phone Lost, Please surrender it to the nearest Police Station. Thank You!"\n\n'
          'Are you sure you want to proceed?',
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
                  borderRadius: BorderRadius.circular(12)),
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
      final callable = FirebaseFunctions.instance.httpsCallable('sendLostModeAlert');
      await callable.call({'userId': widget.userId});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.error.withAlpha(15),
            AppTheme.error.withAlpha(5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.error.withAlpha(60), width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isSending ? null : _sendLostModeAlert,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.error, AppTheme.error.withAlpha(180)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.error.withAlpha(60),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _isSending
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.campaign_rounded,
                          color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🚨 Lost Mode Alert',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.error,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Notify all contacts that your phone is lost',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textLight,
                            ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 16, color: AppTheme.error.withAlpha(120)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 40),
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: AppTheme.accentLight,
            shape: BoxShape.circle,
          ),
          child:
              Icon(Icons.people_outline, size: 48, color: AppTheme.primaryLight),
        ),
        const SizedBox(height: 20),
        Text(
          'No trusted contacts yet',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Add up to 3 trusted contacts who can\ntrack your phone if it gets lost.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
