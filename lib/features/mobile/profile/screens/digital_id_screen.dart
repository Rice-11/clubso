library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../../../../core/theme/theme.dart';
import '../models/user_profile_model.dart';
import '../providers/profile_provider.dart';

class DigitalIdScreen extends ConsumerStatefulWidget {
  const DigitalIdScreen({super.key});

  @override
  ConsumerState<DigitalIdScreen> createState() => _DigitalIdScreenState();
}

class _DigitalIdScreenState extends ConsumerState<DigitalIdScreen> {
  double? _previousBrightness;

  @override
  void initState() {
    super.initState();
    _boostBrightness();
  }

  @override
  void dispose() {
    _restoreBrightness();
    super.dispose();
  }

  Future<void> _boostBrightness() async {
    try {
      _previousBrightness = await ScreenBrightness().current;
      await ScreenBrightness().setScreenBrightness(1.0);
    } catch (_) {}
  }

  Future<void> _restoreBrightness() async {
    try {
      if (_previousBrightness != null) {
        await ScreenBrightness()
            .setScreenBrightness(_previousBrightness!);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).profile;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.white,
        title: const Text('Digital Student ID'),
      ),
      body: profile == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand))
          : Center(
              child: _IdCard(profile: profile),
            ),
    );
  }
}

class _IdCard extends StatelessWidget {
  const _IdCard({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.brand.withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 2),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.brand,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.school, color: AppColors.black, size: 24),
                const SizedBox(width: 8),
                Text(
                  profile.universityName ?? 'University',
                  style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.black, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.brandLight,
                  backgroundImage: profile.avatarUrl != null
                      ? CachedNetworkImageProvider(profile.avatarUrl!)
                      : null,
                  child: profile.avatarUrl == null
                      ? Text(
                          profile.fullName.isNotEmpty
                              ? profile.fullName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.white),
                        )
                      : null,
                ),
                const SizedBox(width: 16),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.fullName,
                          style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      if (profile.studentId.isNotEmpty)
                        _Field(label: 'Student ID', value: profile.studentId),
                      if (profile.faculty != null)
                        _Field(label: 'Faculty', value: profile.faculty!),
                      if (profile.programme != null)
                        _Field(label: 'Programme', value: profile.programme!),
                      if (profile.yearOfStudy != null)
                        _Field(
                            label: 'Year',
                            value: 'Year ${profile.yearOfStudy}'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // QR
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: QrImageView(
              data: 'clubso://student/${profile.profileId}',
              version: QrVersions.auto,
              size: 140,
              backgroundColor: AppColors.white,
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.brandLight,
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Center(
              child: Text('CLUBSO · Student Card',
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: AppColors.brandDark)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: AppColors.greyDark, fontSize: 11),
          children: [
            TextSpan(text: '$label: '),
            TextSpan(
              text: value,
              style: const TextStyle(
                  color: AppColors.black, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
