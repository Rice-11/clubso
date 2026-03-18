library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/dev_tools_provider.dart';

import '../../../../core/dev_tools_bar.dart';
import '../../../../core/theme/theme.dart';
import '../../notification/models/notification_model.dart';
import '../../notification/repositories/notification_repository.dart';
import '../models/event_model.dart';
import '../providers/providers.dart';
import '../repositories/event_repository.dart';
import '../../profile/providers/profile_provider.dart';

class CheckInScannerScreen extends ConsumerStatefulWidget {
  const CheckInScannerScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<CheckInScannerScreen> createState() =>
      _CheckInScannerScreenState();
}

class _CheckInScannerScreenState extends ConsumerState<CheckInScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();

  EventModel? _event;
  bool _isProcessing = false;
  String? _overlayMessage;
  bool _overlaySuccess = false;

  @override
  void initState() {
    super.initState();
    EventRepository.instance.getEvent(widget.eventId).then((e) {
      if (mounted) setState(() => _event = e);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || _event == null) return;

    final raw = capture.barcodes.firstOrNull?.rawValue ?? '';
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'clubso' || uri.host != 'student') {
      _showOverlay(false, 'Invalid QR code');
      return;
    }
    final scannedStudentId = uri.pathSegments.firstOrNull;
    if (scannedStudentId == null || scannedStudentId.isEmpty) {
      _showOverlay(false, 'Invalid QR code');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // QR encodes the university student ID number — resolve to profile UUID.
      final profileId = await EventRepository.instance
          .getProfileIdByStudentNumber(scannedStudentId);
      if (profileId == null) {
        _showOverlay(false, 'Student not found');
        return;
      }

      final reg = await EventRepository.instance.getMyRegistration(
        eventId: widget.eventId,
        profileId: profileId,
      );
      if (reg == null) {
        _showOverlay(false, 'Not registered for this event');
        return;
      }
      if (reg.hasCheckedIn) {
        _showOverlay(false, 'Already checked in');
        return;
      }
      await EventRepository.instance.checkIn(
        registrationId: reg.id,
        eventStart: _event!.effectiveStartTime,
        eventEnd: _event!.effectiveEndTime,
        checkInWindowMins: _event!.checkInWindowMins,
      );
      _showOverlay(true, 'Checked in!');

      // Invalidate cached providers so the student's event detail refreshes.
      ref.invalidate(
        myRegistrationProvider((
          eventId: widget.eventId,
          profileId: profileId,
        )),
      );
      ref.invalidate(eventDetailProvider(widget.eventId));
      ref.invalidate(myEventsProvider(profileId));
      // Also invalidate the current user's own registration in case leader scans own QR.
      final leaderProfileId = ref.read(profileProvider).profile?.profileId;
      if (leaderProfileId != null) {
        ref.invalidate(myEventsProvider(leaderProfileId));
      }

      // Notify the scanned student (fire-and-forget).
      NotificationRepository.instance.sendNotification(
        recipientProfileId: profileId,
        type: NotificationType.checkInConfirmed,
        title: 'Checked In',
        body: 'You\'re checked in to ${_event!.title}.',
        referenceId: widget.eventId,
        referenceType: 'event',
      ).ignore();
    } catch (e) {
      _showOverlay(false, 'Check-in failed');
    }
  }

  void _showOverlay(bool success, String message) {
    setState(() {
      _overlaySuccess = success;
      _overlayMessage = message;
      _isProcessing = false;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _overlayMessage = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Check-Ins'),
        actions: [
          Consumer(
            builder: (_, ref, _) => ref.watch(devToolsEnabledProvider)
                ? IconButton(
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      color: Colors.amber,
                    ),
                    tooltip: 'DEV: Send notification',
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      shape: const RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      builder: (_) => const DevNotificationSheet(),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Consumer(
            builder: (_, ref, _) => ref.watch(devToolsEnabledProvider)
                ? IconButton(
                    icon: const Icon(Icons.list_alt, color: Colors.amber),
                    tooltip: 'DEV: Pick attendee',
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      shape: const RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      builder: (_) =>
                          DevCheckInSheet(initialEventId: widget.eventId),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          // Scan frame
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.brand, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          // Instruction label
          Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Point at student\'s Digital ID QR',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
          // Processing spinner
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            ),
          // Result overlay
          if (_overlayMessage != null)
            Center(
              child: _ResultOverlay(
                success: _overlaySuccess,
                message: _overlayMessage!,
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({required this.success, required this.message});

  final bool success;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.brand : AppColors.danger;
    final icon = success ? Icons.check_circle : Icons.error_outline;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black26)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: success ? AppColors.black : AppColors.white,
            size: 28,
          ),
          const SizedBox(width: 12),
          Text(
            message,
            style: TextStyle(
              color: success ? AppColors.black : AppColors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
