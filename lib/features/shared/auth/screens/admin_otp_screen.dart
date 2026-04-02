/// Admin OTP verification screen — second factor after password auth.
///
/// Presented by the router when [pendingTwoFactorEmailProvider] is set.
/// The OTP was already sent by login_screen.dart before the password session
/// was revoked, so this screen calls [initializeWithoutSending] (not
/// [initialize]) to avoid sending a duplicate OTP on entry.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_providers.dart';
import '../providers/two_factor_controller.dart';

class AdminOtpScreen extends ConsumerStatefulWidget {
  const AdminOtpScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<AdminOtpScreen> createState() => _AdminOtpScreenState();
}

class _AdminOtpScreenState extends ConsumerState<AdminOtpScreen> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_initialized) {
        _initialized = true;
        // OTP was already sent in login_screen — just set state without resending.
        ref
            .read(twoFactorControllerProvider.notifier)
            .initializeWithoutSending(widget.email);
      }
    });
  }

  void _cancel() {
    // Clear the 2FA gate. Router sees pendingEmail=null + isLoggedIn=false
    // and redirects to /admin/login automatically.
    ref.read(pendingTwoFactorEmailProvider.notifier).set(null);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(twoFactorControllerProvider);
    final controller = ref.read(twoFactorControllerProvider.notifier);

    return Theme(
      data: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.info,
          brightness: Brightness.light,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            tooltip: 'Back to login',
            onPressed: _cancel,
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Icon
                    Icon(
                      Icons.verified_user_outlined,
                      size: 80,
                      color: AppColors.info,
                    ),
                    const SizedBox(height: 24),

                    // Title
                    Text(
                      'Two-Factor Verification',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.black,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),

                    // Subtitle
                    Text(
                      'A 6-digit code was sent to\n${widget.email}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.greyDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 48),

                    // OTP Input
                    TextField(
                      onChanged: controller.setOtpCode,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 6,
                      enabled: !state.isLoading && !state.isLockedOut,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 8,
                        color: AppColors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: '000000',
                        counterText: '',
                        hintStyle:
                            Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppColors.grey,
                          letterSpacing: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Verify Button
                    ElevatedButton(
                      onPressed: state.canVerify
                          ? () async {
                              final success = await controller.verifyOtp();
                              if (success && context.mounted) {
                                ref
                                    .read(pendingTwoFactorEmailProvider.notifier)
                                    .set(null);
                                context.go(RoutePaths.adminDashboard);
                              }
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.info,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: state.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.white,
                                ),
                              ),
                            )
                          : const Text(
                              'Verify & Access Dashboard',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),

                    // Error message
                    if (state.errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: AppColors.danger,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.errorMessage!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Resend
                    Center(
                      child: TextButton(
                        onPressed: state.canResend ? controller.resend : null,
                        child: Text(
                          state.resendCooldown > 0
                              ? 'Resend code (${state.resendCooldown}s)'
                              : 'Resend code',
                          style: TextStyle(
                            color: state.canResend
                                ? AppColors.info
                                : AppColors.greyDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Security notice
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.info.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            color: AppColors.info,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'This additional step protects the admin portal from unauthorized access.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.info,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
