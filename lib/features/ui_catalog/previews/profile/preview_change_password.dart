import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

class PreviewChangePassword extends StatefulWidget {
  const PreviewChangePassword({super.key});

  @override
  State<PreviewChangePassword> createState() => _PreviewChangePasswordState();
}

class _PreviewChangePasswordState extends State<PreviewChangePassword> {
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isObscureCurrent = true;
  bool _isObscureNew = true;
  bool _isObscureConfirm = true;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _currentPasswordController.text.isNotEmpty &&
      _passwordError == null &&
      _newPasswordController.text == _confirmController.text &&
      _newPasswordController.text != _currentPasswordController.text;

  String? get _passwordError {
    final p = _newPasswordController.text;
    if (p.isEmpty) return null;
    if (p.length < 8) return 'At least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(p)) return 'Need an uppercase letter';
    if (!RegExp(r'[a-z]').hasMatch(p)) return 'Need a lowercase letter';
    if (!RegExp(r'[0-9]').hasMatch(p)) return 'Need a digit';
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\\/~`]').hasMatch(p)) {
      return 'Need a special character';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Current password
            TextField(
              controller: _currentPasswordController,
              obscureText: _isObscureCurrent,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Current Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isObscureCurrent
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _isObscureCurrent = !_isObscureCurrent),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // New password
            TextField(
              controller: _newPasswordController,
              obscureText: _isObscureNew,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'New Password',
                hintText: 'At least 8 characters',
                prefixIcon: const Icon(Icons.lock_reset_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isObscureNew
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _isObscureNew = !_isObscureNew),
                ),
                errorText: _newPasswordController.text.isNotEmpty
                    ? _newPasswordController.text.length < 8
                          ? 'Password must be at least 8 characters'
                          : _newPasswordController.text ==
                                _currentPasswordController.text
                          ? 'New password must differ from current password'
                          : null
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Confirm new password
            TextField(
              controller: _confirmController,
              obscureText: _isObscureConfirm,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (_isValid) Navigator.of(context).pop();
              },
              decoration: InputDecoration(
                labelText: 'Confirm New Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isObscureConfirm
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _isObscureConfirm = !_isObscureConfirm),
                ),
                errorText:
                    _confirmController.text.isNotEmpty &&
                        _confirmController.text != _newPasswordController.text
                    ? 'Passwords do not match'
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),

            FilledButton(
              onPressed: _isValid
                  ? () => Navigator.of(context).pop()
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: AppColors.black,
                disabledBackgroundColor: AppColors.grey,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Change Password',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
