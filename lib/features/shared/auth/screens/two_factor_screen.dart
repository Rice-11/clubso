/// Screen where users enter their 6-digit email verification code.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/auth_providers.dart';
import '../providers/two_factor_controller.dart';

class TwoFactorScreen extends ConsumerStatefulWidget {
  const TwoFactorScreen({
    super.key,
    required this.email,
    this.isVerificationOnly = false,
  });

  final String email;

  /// When true, returns true/false to the caller instead of going home (used for in-app checks like leadership transfer).
  final bool isVerificationOnly;

  @override
  ConsumerState<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends ConsumerState<TwoFactorScreen> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    // Wait until the first frame draws before sending the code.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_initialized) {
        _initialized = true;
        ref.read(twoFactorControllerProvider.notifier).initialize(widget.email);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(twoFactorControllerProvider);
    final controller = ref.read(twoFactorControllerProvider.notifier);
    final theme = Theme.of(context);

    ref.listen(twoFactorControllerProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Two-Factor Auth'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 18),
          onPressed: () => widget.isVerificationOnly
              ? Navigator.of(context).pop(false)
              : context.go(RoutePaths.login),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.security,
                  size: 64,
                  color: AppColors.brand.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 24),

                Text(
                  'Verify Your Identity',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),

                Text(
                  'We sent a 6-digit code to\n${widget.email}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                TextField(
                  onChanged: controller.setOtpCode,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                  ),
                  decoration: InputDecoration(
                    hintText: '000000',
                    counterText: '',
                    hintStyle: theme.textTheme.headlineMedium?.copyWith(
                      color: AppColors.greyDark.withValues(alpha: 0.3),
                      letterSpacing: 8,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                FilledButton(
                  onPressed: state.canVerify
                      ? () async {
                          final success = await controller.verifyOtp();
                          if (success && context.mounted) {
                            if (widget.isVerificationOnly) {
                              Navigator.of(context).pop(true);
                            } else {
                              // Clear the pending 2FA email so the router lets the user go home.
                              ref
                                  .read(pendingTwoFactorEmailProvider.notifier)
                                  .set(null);
                              context.go(RoutePaths.home);
                            }
                          }
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.grey,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                  ),
                  child: state.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Text(
                          'Verify',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
                const SizedBox(height: 16),

                Center(
                  child: TextButton(
                    onPressed: state.canResend ? controller.resend : null,
                    child: Text(
                      state.resendCooldown > 0
                          ? 'Resend code (${state.resendCooldown}s)'
                          : 'Resend code',
                      style: TextStyle(
                        color: state.canResend
                            ? AppColors.brandDark
                            : AppColors.greyDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
