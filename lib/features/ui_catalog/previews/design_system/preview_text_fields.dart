import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

// ── Standard outlined field style ─────────────────────────────────────────────
// Matches StudentLoginScreen / RegistrationScreen exactly.

OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

const _kBaseStyle = TextStyle(
  fontFamily: AppTypography.fontFamily,
  fontSize: 16,
  fontWeight: FontWeight.w400,
  color: AppColors.black,
);

const _kHintStyle = TextStyle(
  fontFamily: AppTypography.fontFamily,
  fontSize: 16,
  color: Color(0xFFADB5BD), // greyDark @ 70%
);

InputDecoration _dec({
  required String hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
  String? helperText,
}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: _kHintStyle,
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      border: _border(AppColors.black, 0.5),
      enabledBorder: _border(AppColors.black, 0.5),
      focusedBorder: _border(AppColors.brand, 1.5),
      errorBorder: _border(AppColors.danger, 1),
      focusedErrorBorder: _border(AppColors.danger, 1.5),
      disabledBorder: _border(AppColors.grey, 0.5),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      helperText: helperText,
      helperStyle: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 12,
        color: AppColors.greyDark,
      ),
      counterStyle: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 11,
        color: AppColors.greyDark,
      ),
    );

// ── Pill field style ───────────────────────────────────────────────────────────
// Used in search bars and chat/comment inputs — no visible border, filled pill.

const _kPillBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(50)),
  borderSide: BorderSide.none,
);

InputDecoration _pillDec({
  required String hint,
  double fontSize = 15,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: fontSize,
        color: const Color(0xFFADB5BD),
      ),
      filled: true,
      fillColor: const Color(0xFFF2F3F5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      border: _kPillBorder,
      enabledBorder: _kPillBorder,
      focusedBorder: _kPillBorder,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
    );

// ─────────────────────────────────────────────────────────────────────────────

class _DsDropdown extends StatelessWidget {
  const _DsDropdown({required this.hint, required this.value, this.onTap});
  final String hint;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.black, width: 0.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasValue ? value : hint,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: hasValue ? 15 : 14,
                  color: hasValue ? AppColors.black : const Color(0xFFADB5BD),
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              color: AppColors.greyDark,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class PreviewTextFields extends StatefulWidget {
  const PreviewTextFields({super.key});

  @override
  State<PreviewTextFields> createState() => _PreviewTextFieldsState();
}

class _PreviewTextFieldsState extends State<PreviewTextFields> {
  bool _obscure = true;
  final _searchCtrl = TextEditingController();
  bool _searchHasText = false;
  final _otpCtrl = TextEditingController();
  bool _otpLoading = false;
  String _faculty = '';

  static const _kFaculties = [
    'Faculty of Computing',
    'Faculty of Engineering',
    'Faculty of Business',
    'Faculty of Applied Sciences',
    'Faculty of Communication',
  ];

  Future<void> _submitOtp() async {
    if (_otpLoading) return;
    setState(() => _otpLoading = true);
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() => _otpLoading = false);
  }

  Future<void> _pickFaculty() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ..._kFaculties.map(
              (f) => ListTile(
                title: Text(
                  f,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 15,
                    color: AppColors.black,
                  ),
                ),
                onTap: () => Navigator.pop(context, f),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _faculty = picked);
  }

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(
      () => setState(() => _searchHasText = _searchCtrl.text.isNotEmpty),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      color: AppColors.greyDark,
      letterSpacing: 0.3,
    );

    return Scaffold(
      appBar: dsAppBar('Text Fields'),
      backgroundColor: AppColors.white,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Section 1: States ───────────────────────────────────────────────
          const DsSection(
            'States',
            rules: [
              'hintText as placeholder — no floating labelText',
              'Idle border: AppColors.black 0.5px · radius 14',
              'Focused border: AppColors.brand 1.5px',
              'Error border: AppColors.danger 1px · errorText for field-specific messages',
              'Disabled border: AppColors.grey 0.5px · fill stays white',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('EMPTY', style: labelStyle),
                const SizedBox(height: 6),
                TextFormField(
                  style: _kBaseStyle,
                  decoration: _dec(hint: 'Email'),
                ),
                const SizedBox(height: 20),

                const Text('FILLED', style: labelStyle),
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: 'student@tarumt.edu.my',
                  style: _kBaseStyle,
                  decoration: _dec(hint: 'Email'),
                ),
                const SizedBox(height: 20),

                const Text('ERROR', style: labelStyle),
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: 'not-an-email',
                  style: _kBaseStyle,
                  decoration: _dec(hint: 'Email').copyWith(
                    enabledBorder: _border(AppColors.danger, 1),
                  ),
                ),
                const SizedBox(height: 20),

                const Text('ERROR WITH MESSAGE', style: labelStyle),
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: 'not-an-email',
                  style: _kBaseStyle,
                  decoration: _dec(hint: 'Email').copyWith(
                    errorText: 'Use your university email (e.g. name@tarumt.edu.my)',
                    errorStyle: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.danger,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                const Text('DISABLED', style: labelStyle),
                const SizedBox(height: 6),
                TextFormField(
                  enabled: false,
                  initialValue: 'student@tarumt.edu.my',
                  style: _kBaseStyle.copyWith(color: AppColors.greyDark),
                  decoration: _dec(hint: 'Email'),
                ),
              ],
            ),
          ),

          // ── Section 2: Variants ─────────────────────────────────────────────
          const DsSection(
            'Variants',
            rules: [
              'Proceed arrow: Icons.arrow_forward · AppColors.brand · size 20 — single-field step forms',
              'OTP: digitsOnly · maxLength 6 · arrow → spinner on submit',
              'Password toggle: Icons.visibility_off_outlined · AppColors.greyDark · size 20',
              'Prefix icon: AppColors.greyDark · size 20 — URL, social handle, phone',
              'Helper text: 12sp · AppColors.greyDark — format or length guidance below field',
              'Character counter: maxLength — multiline fields with a copy limit',
              'Multiline: maxLines ≥ 3 · no suffix icon',
              'Dropdown: GestureDetector Container — not a TextField · keyboard_arrow_down suffix',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Plain
                TextFormField(
                  style: _kBaseStyle,
                  decoration: _dec(hint: 'Full name'),
                ),
                const SizedBox(height: 16),

                // Proceed arrow
                TextFormField(
                  style: _kBaseStyle,
                  decoration: _dec(
                    hint: 'Email',
                    suffixIcon: IconButton(
                      icon: const Icon(
                        Icons.arrow_forward,
                        color: AppColors.brand,
                        size: 20,
                      ),
                      onPressed: () {},
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // OTP code input (tap arrow to see spinner)
                TextFormField(
                  controller: _otpCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: _kBaseStyle,
                  decoration: _dec(
                    hint: 'Verification Code',
                    suffixIcon: _otpLoading
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.brand,
                              ),
                            ),
                          )
                        : IconButton(
                            icon: const Icon(
                              Icons.arrow_forward,
                              color: AppColors.brand,
                              size: 20,
                            ),
                            onPressed: _submitOtp,
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // Password toggle
                TextFormField(
                  obscureText: _obscure,
                  initialValue: 'password123',
                  style: _kBaseStyle,
                  decoration: _dec(
                    hint: 'Password',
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
                ),
                const SizedBox(height: 16),

                // Prefix icon (URL)
                TextFormField(
                  style: _kBaseStyle,
                  keyboardType: TextInputType.url,
                  decoration: _dec(
                    hint: 'https://…',
                    prefixIcon: const Icon(
                      Icons.link_rounded,
                      color: AppColors.greyDark,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Prefix icon (social handle) + helper text
                TextFormField(
                  style: _kBaseStyle,
                  decoration: _dec(
                    hint: 'username',
                    prefixIcon: const Icon(
                      Icons.alternate_email,
                      color: AppColors.greyDark,
                      size: 20,
                    ),
                    helperText: 'Lowercase letters, numbers, underscores · 3–20 chars',
                  ),
                ),
                const SizedBox(height: 16),

                // Multiline + character counter
                TextFormField(
                  maxLines: 3,
                  maxLength: 200,
                  style: _kBaseStyle,
                  decoration: _dec(hint: 'Tell us about yourself'),
                ),
                const SizedBox(height: 16),

                // Dropdown (tappable selector — tap to open picker)
                _DsDropdown(
                  hint: 'Select faculty',
                  value: _faculty,
                  onTap: _pickFaculty,
                ),
              ],
            ),
          ),

          // ── Section 3: Pill Inputs ──────────────────────────────────────────
          const DsSection(
            'Pill Inputs',
            rules: [
              'No visible border — fill only · radius 50',
              'Fill: #F2F3F5 (light grey) — never white, never brand tint',
              'Search: pill field + separate 46px circle filter button · same fill color',
              'Chat/comment: minLines 1 · maxLines 4 · expands with content',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Search bar + filter button
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        style: _kBaseStyle.copyWith(fontSize: 15),
                        decoration: _pillDec(
                          hint: 'Search',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.black,
                            size: 20,
                          ),
                          suffixIcon: _searchHasText
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: AppColors.greyDark,
                                    size: 18,
                                  ),
                                  onPressed: () => _searchCtrl.clear(),
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF2F3F5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.filter_alt_outlined,
                        color: AppColors.black,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Chat / comment input
                TextField(
                  minLines: 1,
                  maxLines: 4,
                  style: _kBaseStyle.copyWith(fontSize: 15),
                  decoration: _pillDec(
                    hint: 'Add a comment…',
                    suffixIcon: IconButton(
                      icon: const Icon(
                        Icons.arrow_upward_rounded,
                        color: AppColors.brand,
                        size: 20,
                      ),
                      onPressed: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
