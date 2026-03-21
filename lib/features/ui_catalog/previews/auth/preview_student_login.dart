/// Static preview of [StudentLoginScreen].
///
/// "Join the Fray" login with vertical CLUBSO watermark, mascot area,
/// and swipe-to-register hint.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewStudentLogin extends StatefulWidget {
  const PreviewStudentLogin({super.key});

  @override
  State<PreviewStudentLogin> createState() => _PreviewStudentLoginState();
}

class _PreviewStudentLoginState extends State<PreviewStudentLogin> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeTop = MediaQuery.of(context).padding.top;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final availableHeight =
        MediaQuery.of(context).size.height - safeTop - safeBottom;
    final headlinePad = (availableHeight * 0.242).clamp(140.0, 210.0);

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.black, width: 0.5),
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          // Vertical CLUBSO watermark
          Positioned(
            left: -312,
            top: 20,
            width: 123,
            height: 809,
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              alignment: Alignment.center,
              child: Transform.rotate(
                angle: math.pi / 2,
                child: Text(
                  'CLUBSO',
                  style: TextStyle(
                    fontFamily: 'Pretendard',
                    fontSize: 184,
                    fontWeight: FontWeight.w100,
                    color: AppColors.grey.withValues(alpha: 0.9),
                    height: 1,
                  ),
                ),
              ),
            ),
          ),

          // Form
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 27, right: 26),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: availableHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: headlinePad),

                      // Headline
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontFamily: 'Pretendard',
                            fontSize: 40,
                            fontWeight: FontWeight.w500,
                            color: AppColors.black,
                            height: 1.0,
                          ),
                          children: [
                            const TextSpan(text: 'Join the '),
                            TextSpan(
                              text: 'Fray',
                              style: TextStyle(color: AppColors.brand),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Less paperwork. More passion',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: AppColors.greyDark,
                        ),
                      ),
                      const SizedBox(height: 106),

                      // Email
                      TextFormField(
                        decoration: InputDecoration(
                          hintText: 'Email',
                          hintStyle: TextStyle(
                            color: AppColors.greyDark.withValues(alpha: 0.7),
                          ),
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 15,
                          ),
                          border: inputBorder,
                          enabledBorder: inputBorder,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Password
                      TextFormField(
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          hintStyle: TextStyle(
                            color: AppColors.greyDark.withValues(alpha: 0.7),
                          ),
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 15,
                          ),
                          border: inputBorder,
                          enabledBorder: inputBorder,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.greyDark,
                              size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),

                      // Forgot password
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {},
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.greyDark,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              fontFamily: 'Pretendard',
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),

                      const Spacer(),

                      // Log In
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 28),
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: () {},
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.brand,
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'Log In',
                              style: TextStyle(
                                fontFamily: 'Pretendard',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Swipe hint (top right)
          Positioned(
            right: 20,
            top: safeTop + 70,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Swipe left\nto register',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'Pretendard',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                    height: 1.25,
                  ),
                ),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.black),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
