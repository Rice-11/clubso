/// Providers for leadership transfer request review workflow.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/leadership_transfer_request_model.dart';
import '../services/leadership_transfer_request_service.dart';
import 'admin_session_provider.dart';

final leadershipTransferRequestsProvider =
    FutureProvider<List<LeadershipTransferRequestModel>>((ref) async {
      final session = await ref.watch(adminSessionProvider.future);
      return LeadershipTransferRequestService.instance.fetchPendingRequests(
        universityId: session.universityId,
      );
    });

final approveLeadershipTransferRequestProvider =
    Provider<Future<void> Function(LeadershipTransferRequestModel)>((ref) {
      return (LeadershipTransferRequestModel request) async {
        final session = await ref.read(adminSessionProvider.future);
        await LeadershipTransferRequestService.instance.approveRequest(
          request: request,
          adminProfileId: session.profileId,
        );
        ref.invalidate(leadershipTransferRequestsProvider);
      };
    });

final rejectLeadershipTransferRequestProvider =
    Provider<Future<void> Function(LeadershipTransferRequestModel)>((ref) {
      return (LeadershipTransferRequestModel request) async {
        final session = await ref.read(adminSessionProvider.future);
        await LeadershipTransferRequestService.instance.rejectRequest(
          request: request,
          adminProfileId: session.profileId,
        );
        ref.invalidate(leadershipTransferRequestsProvider);
      };
    });

class LeadershipTransferProcessingIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void setProcessing(String requestId, bool isProcessing) {
    final next = <String>{...state};
    if (isProcessing) {
      next.add(requestId);
    } else {
      next.remove(requestId);
    }
    state = next;
  }
}

final leadershipTransferProcessingIdsProvider =
    NotifierProvider.autoDispose<
      LeadershipTransferProcessingIdsNotifier,
      Set<String>
    >(LeadershipTransferProcessingIdsNotifier.new);
