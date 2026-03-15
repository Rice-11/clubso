/// Preview: Login screen — static replica.
library;

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/mesh_gradient.dart';
import '../../../../core/theme/theme.dart';
import '../experiments/pulse_loading_button.dart';
import '../feed/preview_feed.dart';

class PreviewLogin extends StatefulWidget {
  const PreviewLogin({super.key});

  @override
  State<PreviewLogin> createState() => _PreviewLoginState();
}

class _PreviewLoginState extends State<PreviewLogin> {
  bool _obscure = true;
  bool _showErrors = false; // Dev tool toggle
  bool _simulateSuccess = true; // Dev tool toggle
  
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _buttonKey = GlobalKey();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Preview: Login'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Row(
            children: [
              Text(
                'Success', 
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              Switch(
                value: _simulateSuccess,
                onChanged: (val) {
                  setState(() => _simulateSuccess = val);
                },
                activeTrackColor: AppColors.brand.withValues(alpha: 0.5),
                activeThumbColor: AppColors.brand,
              ),
              const SizedBox(width: 8),
              Text(
                'Errors', 
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              Switch(
                value: _showErrors,
                onChanged: (val) {
                  setState(() {
                    _showErrors = val;
                    if (val) {
                      _emailController.text = 'student@gmail.com';
                      _passwordController.text = '123';
                    } else {
                      _emailController.clear();
                      _passwordController.clear();
                    }
                  });
                },
                activeTrackColor: theme.colorScheme.error.withValues(alpha: 0.5),
                activeThumbColor: theme.colorScheme.error,
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Gradient (ShaderGradient Replica)
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
            child: AnimatedMeshGradient(
              colors: [
                AppColors.brandLight,
                AppColors.white,
                AppColors.brandLight,
                AppColors.white,
              ],
              options: AnimatedMeshGradientOptions(
                speed: 0.1,
                frequency: 0.5,
                amplitude: 5,
              ),
            ),
          ),
          
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 16),
                              Icon(
                        Icons.account_balance_rounded,
                        size: 72,
                        color: AppColors.brand,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Welcome back',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in to your CLUBSO account',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyDark,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),

                      // Combined Error Message
                      if (_showErrors)
                        Container(
                          margin: const EdgeInsets.only(bottom: 24),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: theme.colorScheme.error.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Invalid email or password. Please try again.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Email
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'University Email',
                          hintText: 'student@university.edu.my',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Password
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText: '••••••••',
                          prefixIcon: const Icon(Icons.lock_outlined),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {},
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account?",
                            style: theme.textTheme.bodyMedium,
                          ),
                          TextButton(
                            onPressed: () {},
                            child: const Text('Sign Up'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // Pinned Bottom Button
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 8, 28, 12),
              child: PulseLoadingButton(
                key: _buttonKey,
                text: 'Sign In',
                onPressed: () async {
                  await Future.delayed(const Duration(milliseconds: 1500));
                  
                  if (_simulateSuccess && !_showErrors) {
                    if (!context.mounted) return true;
                    
                    // Get position of the button to origin the reveal
                    final buttonContext = _buttonKey.currentContext;
                    Offset? buttonCenter;
                    if (buttonContext != null) {
                      final box = buttonContext.findRenderObject() as RenderBox;
                      final position = box.localToGlobal(Offset.zero);
                      buttonCenter = position + Offset(box.size.width / 2, box.size.height / 2);
                    }

                    // Trigger circle transition to main page
                    Navigator.of(context).pushReplacement(
                      PageRouteBuilder(
                        pageBuilder: (context, animation, secondaryAnimation) => const PreviewFeed(),
                        transitionsBuilder: (context, animation, secondaryAnimation, child) {
                          if (buttonCenter == null) {
                             return FadeTransition(opacity: animation, child: child);
                          }
                          
                          final screenSize = MediaQuery.of(context).size;
                          final maxRadius = math.sqrt(
                            math.pow(math.max(buttonCenter.dx, screenSize.width - buttonCenter.dx), 2) +
                            math.pow(math.max(buttonCenter.dy, screenSize.height - buttonCenter.dy), 2)
                          );

                          // Multiply by 2.5 so that the 50% solid core (2.5 * 0.5 = 1.25)
                          // is strictly greater than 1.0, fully pushing the feathered edge off the furthest corner.
                          final radiusTween = Tween<double>(begin: 80.0, end: maxRadius * 2.5);
                          final curvedAnim = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);

                          return ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (Rect bounds) {
                              final currentRadius = math.max(radiusTween.evaluate(curvedAnim), 0.1);
                              return RadialGradient(
                                colors: const [
                                  Colors.black,
                                  Colors.black,
                                  Colors.transparent,
                                ],
                                // 50% feathering at the outer edge
                                stops: const [0.0, 0.5, 1.0],
                              ).createShader(Rect.fromCircle(
                                center: buttonCenter!, 
                                radius: currentRadius,
                              ));
                            },
                            child: child,
                          );
                        },
                        transitionDuration: const Duration(milliseconds: 1800),
                      ),
                    );
                    return true; // Keep expanded hollow state
                  }
                  
                  return false; // Revert to normal state
                },
              ),
            ),
          ],
        ),
      ),
    ),
  ),
],
      ),
    );
  }
}

