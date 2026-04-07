import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/contact_provider.dart';
import '../../widgets/custom_button.dart';

class VerifyContactScreen extends StatefulWidget {
  final String contactId;
  final String contactName;
  final String contactEmail;

  const VerifyContactScreen({
    super.key,
    required this.contactId,
    required this.contactName,
    required this.contactEmail,
  });

  @override
  State<VerifyContactScreen> createState() => _VerifyContactScreenState();
}

class _VerifyContactScreenState extends State<VerifyContactScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  String get _otpCode =>
      _controllers.map((c) => c.text).join();

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_otpCode.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the 6-digit code')),
      );
      return;
    }

    final provider = context.read<ContactProvider>();
    final success = await provider.verifyContact(widget.contactId, _otpCode);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Contact verified successfully!'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.popUntil(
          context, ModalRoute.withName(AppConstants.routeContacts));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Verification failed'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ContactProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Contact'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.accentLight,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.verified_user_outlined,
                  size: 40, color: AppTheme.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'Verify ${widget.contactName}',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                children: [
                  const TextSpan(text: 'A 6-digit verification code was sent to\n'),
                  TextSpan(
                    text: widget.contactEmail,
                    style: TextStyle(
                        color: AppTheme.primary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // OTP Input
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(6, (i) {
                return SizedBox(
                  width: 44,
                  child: TextFormField(
                    controller: _controllers[i],
                    focusNode: _focusNodes[i],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    decoration: InputDecoration(
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                            color: AppTheme.primaryLight.withAlpha(120)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: AppTheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: AppTheme.accentLight,
                    ),
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700),
                    onChanged: (v) {
                      if (v.isNotEmpty && i < 5) {
                        _focusNodes[i + 1].requestFocus();
                      } else if (v.isEmpty && i > 0) {
                        _focusNodes[i - 1].requestFocus();
                      }
                      setState(() {});
                    },
                  ),
                );
              }),
            ),

            const SizedBox(height: 40),

            CustomButton(
              text: 'Verify Contact',
              onPressed: _otpCode.length == 6 ? _verify : null,
              isLoading: provider.isLoading,
              width: double.infinity,
            ),

            const SizedBox(height: 16),

            TextButton(
              onPressed: () {
                // TODO: Resend OTP
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Verification code resent!')),
                );
              },
              child: const Text('Resend verification code'),
            ),
          ],
        ),
      ),
    );
  }
}
