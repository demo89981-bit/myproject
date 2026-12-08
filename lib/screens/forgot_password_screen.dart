import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String? initialEmail;

  const ForgotPasswordScreen({
    super.key,
    this.initialEmail,
  });

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _otpSent = false;
  bool _sendingOtp = false;
  bool _resetting = false;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _emailController.text =
        widget.initialEmail?.trim() ?? '';
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _validEmail(String value) {
    return RegExp(
      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
    ).hasMatch(value.trim());
  }

  Future<void> _sendOtp() async {
    FocusScope.of(context).unfocus();

    final email =
        _emailController.text.trim().toLowerCase();

    if (!_validEmail(email)) {
      _show('Enter a valid email address.');
      return;
    }

    setState(() => _sendingOtp = true);

    final error = await AuthService.sendOtp(
      email: email,
    );

    if (!mounted) return;

    setState(() => _sendingOtp = false);

    if (error != null) {
      _show(error);
      return;
    }

    setState(() => _otpSent = true);

    _show(
      'OTP sent to your email. Check your inbox and spam folder.',
    );
  }

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();

    final email =
        _emailController.text.trim().toLowerCase();
    final otp = _otpController.text.trim();
    final newPassword =
        _newPasswordController.text;
    final confirmPassword =
        _confirmPasswordController.text;

    if (!_validEmail(email)) {
      _show('Enter a valid email address.');
      return;
    }

    if (otp.length != 6) {
      _show('Enter the 6-digit OTP.');
      return;
    }

    if (newPassword.length < 8) {
      _show(
        'New password must contain at least 8 characters.',
      );
      return;
    }

    if (newPassword != confirmPassword) {
      _show('New passwords do not match.');
      return;
    }

    setState(() => _resetting = true);

    final error = await AuthService.resetPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
    );

    if (!mounted) return;

    setState(() => _resetting = false);

    if (error != null) {
      _show(error);
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Password Updated'),
          content: const Text(
            'Your password has been changed successfully. '
            'You can now log in with the new password.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    Navigator.pop(context);
  }

  void _show(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  InputDecoration _decoration(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(
        icon,
        color: AppColors.primary,
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot Password'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFF8FBFF),
              Color(0xFFEFF6FF),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.lock_reset_rounded,
                  color: AppColors.primary,
                  size: 46,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Reset your password',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter your registered email. We will send '
                'a 6-digit OTP to verify your account.',
                style: TextStyle(
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _emailController,
                keyboardType:
                    TextInputType.emailAddress,
                readOnly: _otpSent,
                decoration: _decoration(
                  'Registered Email',
                  Icons.email_outlined,
                ),
              ),
              const SizedBox(height: 14),
              if (!_otpSent)
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        _sendingOtp ? null : _sendOtp,
                    icon: _sendingOtp
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child:
                                CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.mark_email_read_outlined,
                          ),
                    label: Text(
                      _sendingOtp
                          ? 'Sending OTP...'
                          : 'Send OTP to Email',
                    ),
                  ),
                ),
              if (_otpSent) ...[
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'OTP sent. It is valid for 5 minutes.',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: _decoration(
                    '6-Digit OTP',
                    Icons.password_outlined,
                  ).copyWith(
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _newPasswordController,
                  obscureText: _obscureNew,
                  decoration: _decoration(
                    'New Password',
                    Icons.lock_reset_outlined,
                  ).copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () {
                        setState(() =>
                            _obscureNew = !_obscureNew);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller:
                      _confirmPasswordController,
                  obscureText: _obscureConfirm,
                  decoration: _decoration(
                    'Confirm New Password',
                    Icons.lock_outline,
                  ).copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () {
                        setState(() =>
                            _obscureConfirm =
                                !_obscureConfirm);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        _resetting
                            ? null
                            : _resetPassword,
                    icon: _resetting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child:
                                CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline,
                          ),
                    label: Text(
                      _resetting
                          ? 'Updating Password...'
                          : 'Verify OTP & Change Password',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed:
                      _sendingOtp ? null : _sendOtp,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Resend OTP'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
