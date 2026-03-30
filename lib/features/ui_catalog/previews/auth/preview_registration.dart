/// Static preview of [RegistrationScreen].
///
/// Multi-step wizard: Email → OTP → Name → Username → Password → Academic → Interests.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewRegistration extends StatefulWidget {
  const PreviewRegistration({super.key});

  @override
  State<PreviewRegistration> createState() => _PreviewRegistrationState();
}

class _PreviewRegistrationState extends State<PreviewRegistration> {
  final _pageCtrl = PageController();
  int _step = 0;
  final List<String> _selectedInterests = [];

  static const _stepLabels = [
    'Email',
    'OTP',
    'Full Name',
    'Username',
    'Password',
    'Academic',
    'Interests',
  ];
  static const _kInterests = [
    'Sports & Fitness',
    'Arts & Culture',
    'Technology',
    'Music',
    'Photography',
    'Gaming',
    'Volunteering',
    'Debate & Public Speaking',
    'Entrepreneurship',
    'Reading',
    'Environmental',
    'Film & Media',
    'Dance',
    'Fashion',
    'Food & Cooking',
    'Travel',
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _advance() {
    if (_step >= 6) return;
    setState(() => _step++);
    _pageCtrl.animateToPage(
      _step,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _step--);
    _pageCtrl.animateToPage(
      _step,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          'Register  •  ${_stepLabels[_step]}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.black),
          onPressed: _back,
        ),
      ),
      body: Column(
        children: [
          // Step progress
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
            child: LinearProgressIndicator(
              value: (_step + 1) / 7,
              backgroundColor: AppColors.grey,
              valueColor: AlwaysStoppedAnimation(AppColors.brand),
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          Expanded(
            child: PageView(
              controller: _pageCtrl,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep(
                  headline: 'Ready to find\nyour people?',
                  subtitle: 'Let\'s start with your university email.',
                  child: _MockField(
                    hint: 'University Email',
                    suffixIcon: _ArrowButton(onTap: _advance),
                  ),
                ),
                _buildStep(
                  headline: 'Check your\ninbox',
                  subtitle: 'We sent a 6-digit code to your email.',
                  child: _MockField(
                    hint: 'Verification Code',
                    suffixIcon: _ArrowButton(onTap: _advance),
                  ),
                ),
                _buildStep(
                  headline: 'Full legal name',
                  subtitle: 'Keep it real — we know who you are.',
                  child: Column(
                    children: [
                      const _MockField(hint: 'First Name'),
                      const SizedBox(height: 12),
                      _MockField(
                        hint: 'Last Name',
                        suffixIcon: _ArrowButton(onTap: _advance),
                      ),
                    ],
                  ),
                ),
                _buildStep(
                  headline: 'Display name',
                  subtitle: 'Be yourself — or make something up.',
                  child: _MockField(
                    hint: 'Username',
                    suffixIcon: _ArrowButton(onTap: _advance),
                  ),
                ),
                _buildStep(
                  headline: 'Password',
                  subtitle: 'Something secure, we won\'t even know.',
                  child: Column(
                    children: [
                      const _MockField(hint: 'Password', obscure: true),
                      const SizedBox(height: 12),
                      _MockField(
                        hint: 'Confirm Password',
                        obscure: true,
                        suffixIcon: _ArrowButton(onTap: _advance),
                      ),
                    ],
                  ),
                ),
                _buildStep(
                  headline: 'Academic\nDetails',
                  subtitle: 'Tell us about your studies.',
                  child: Column(
                    children: [
                      _MockDropdown(label: 'Academic Year'),
                      const SizedBox(height: 12),
                      _MockDropdown(label: 'Semester'),
                      const SizedBox(height: 12),
                      _MockDropdown(label: 'Faculty'),
                      const SizedBox(height: 12),
                      const _MockField(hint: 'Programme / Major'),
                      const SizedBox(height: 12),
                      _MockField(
                        hint: 'Student ID Number',
                        suffixIcon: _ArrowButton(onTap: _advance),
                      ),
                    ],
                  ),
                ),
                // Interests
                _buildStep(
                  headline: 'What are\nyou into?',
                  subtitle: 'Helps us find the right clubs for you.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _kInterests.map((interest) {
                          final selected =
                              _selectedInterests.contains(interest);
                          return GestureDetector(
                            onTap: () => setState(() {
                              if (selected) {
                                _selectedInterests.remove(interest);
                              } else {
                                _selectedInterests.add(interest);
                              }
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: selected
                                    ? AppColors.brand
                                    : Colors.transparent,
                                border: Border.all(
                                  color:
                                      selected ? AppColors.brand : AppColors.grey,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                interest,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: selected
                                      ? AppColors.white
                                      : AppColors.greyDark,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: () {},
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.black,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Get started',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep({
    required String headline,
    required String subtitle,
    required Widget child,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.12),
          Text(
            headline,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 14, color: AppColors.greyDark),
          ),
          const SizedBox(height: 40),
          child,
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

// ── Helper widgets ──────────────────────────────────────────────────────

class _MockField extends StatelessWidget {
  const _MockField({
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

class _MockDropdown extends StatelessWidget {
  const _MockDropdown({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey, width: 1.5),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.greyDark),
          ),
          const Spacer(),
          const Icon(Icons.keyboard_arrow_down, color: AppColors.greyDark),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_forward, color: AppColors.brand, size: 20),
      onPressed: onTap,
    );
  }
}
