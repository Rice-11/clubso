/// Static preview of [ResetPasswordScreen].
///
/// New-password form shown after OTP-based recovery. No back button.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewResetPassword extends StatefulWidget {
  const PreviewResetPassword({super.key});

  @override
  State<PreviewResetPassword> createState() => _PreviewResetPasswordState();
}

class _PreviewResetPasswordState extends State<PreviewResetPassword> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: const Text(
          'Reset Password',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: height * 0.17),
            const Text(
              'New password',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.greyDark,
                  height: 1.4,
                ),
                children: [
                  TextSpan(text: 'Something '),
                  TextSpan(
                    text: 'secure',
                    style: TextStyle(color: AppColors.brand),
                  ),
                  TextSpan(text: ' — make it count.'),
                ],
              ),
            ),
            SizedBox(height: height * 0.09),

            // New password
            _Field(
              hint: 'New Password',
              obscure: _obscure,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.greyDark,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            const SizedBox(height: 12),

            // Confirm
            _Field(
              hint: 'Confirm Password',
              obscure: true,
              suffixIcon: IconButton(
                icon: const Icon(
                  Icons.arrow_forward,
                  color: AppColors.brand,
                  size: 20,
                ),
                onPressed: () {},
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.hint,
    this.obscure = false,
    this.suffixIcon,
  });
  final String hint;
  final bool obscure;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey, width: 1.5),
      ),
      child: TextField(
        obscureText: obscure,
        style: const TextStyle(fontSize: 15, color: AppColors.black),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 14, color: AppColors.greyDark),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
}
