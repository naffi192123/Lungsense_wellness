import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/doctor_link_entities.dart';
import '../../domain/repositories/doctor_links_repository.dart';
import 'doctor_links_event.dart';
import 'doctor_links_state.dart';

class DoctorLinksBloc extends Bloc<DoctorLinksEvent, DoctorLinksState> {
  final DoctorLinksRepository _repository;

  static const Set<String> _refreshTriggerCodes = {
    'already_linked',
    'conflict',
    'request_expired',
    'request_accepted',
    'request_declined',
    'request_cancelled',
    '409',
  };

  DoctorLinksBloc({required DoctorLinksRepository repository})
      : _repository = repository,
        super(DoctorLinksState.initial()) {
    on<DoctorLinksLoadPendingCountsEvent>(_onLoadPendingCounts);
    on<DoctorLinksLoadOverviewEvent>(_onLoadOverview);
    on<DoctorLinksLoadRequestsEvent>(_onLoadRequests);
    on<DoctorLinksLoadHistoryEvent>(_onLoadHistory);
    on<DoctorLinksSendRequestEvent>(_onSendRequest);
    on<DoctorLinksAcceptRequestEvent>(_onAcceptRequest);
    on<DoctorLinksDeclineRequestEvent>(_onDeclineRequest);
    on<DoctorLinksCancelRequestEvent>(_onCancelRequest);
    on<DoctorLinksStopSharingEvent>(_onStopSharing);
    on<DoctorLinksClearFeedbackEvent>(_onClearFeedback);
    on<DoctorLinksClearEvent>(_onClear);
  }

  Future<void> _onLoadPendingCounts(
    DoctorLinksLoadPendingCountsEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    final result = await _repository.getPendingCounts();
    result.fold(
      (failure) {
        // Pending count badge refresh is best-effort; avoid disrupting other screens.
        if (failure is ConnectionFailure) {
          emit(state.copyWith(isOffline: true));
        }
      },
      (counts) {
        emit(state.copyWith(pendingCounts: counts, isOffline: false));
      },
    );
  }

  Future<void> _onLoadOverview(
    DoctorLinksLoadOverviewEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    emit(state.copyWith(
      isLoadingOverview: true,
      clearError: true,
    ));

    final connectionsFuture = _repository.getConnections(includeEnded: false);
    final countsFuture = _repository.getPendingCounts();
    final incomingFuture =
        _repository.getRequests(box: 'incoming', status: 'pending');
    final outgoingFuture =
        _repository.getRequests(box: 'outgoing', status: 'pending');

    final connectionsResult = await connectionsFuture;
    final countsResult = await countsFuture;
    final incomingResult = await incomingFuture;
    final outgoingResult = await outgoingFuture;

    Failure? firstFailure;
    final connections = connectionsResult.fold(
      (f) {
        firstFailure ??= f;
        return state.activeConnections;
      },
      (list) => list.where((c) => c.isActive).toList(),
    );

    final counts = countsResult.fold(
      (f) => state.pendingCounts,
      (c) => c,
    );

    final incoming = incomingResult.fold(
      (f) {
        firstFailure ??= f;
        return state.incomingRequests;
      },
      (list) => list,
    );

    final outgoing = outgoingResult.fold(
      (f) {
        firstFailure ??= f;
        return state.outgoingRequests;
      },
      (list) => list,
    );

    emit(state.copyWith(
      isLoadingOverview: false,
      activeConnections: connections,
      pendingCounts: counts,
      incomingRequests: incoming,
      outgoingRequests: outgoing,
      isOffline: firstFailure is ConnectionFailure,
      errorMessage: firstFailure?.message,
      errorCode: firstFailure?.code,
    ));
  }

  Future<void> _onLoadRequests(
    DoctorLinksLoadRequestsEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    emit(state.copyWith(
      isLoadingRequests: true,
      clearError: true,
    ));

    final incomingFuture =
        _repository.getRequests(box: 'incoming', status: 'pending');
    final outgoingFuture =
        _repository.getRequests(box: 'outgoing', status: 'pending');
    final allFuture = _repository.getRequests(status: 'all');
    final countsFuture = _repository.getPendingCounts();

    final incomingResult = await incomingFuture;
    final outgoingResult = await outgoingFuture;
    final allResult = await allFuture;
    final countsResult = await countsFuture;

    Failure? firstFailure;
    final incoming = incomingResult.fold(
      (f) {
        firstFailure ??= f;
        return state.incomingRequests;
      },
      (list) => list,
    );
    final outgoing = outgoingResult.fold(
      (f) {
        firstFailure ??= f;
        return state.outgoingRequests;
      },
      (list) => list,
    );
    final all = allResult.fold(
      (f) {
        firstFailure ??= f;
        return state.allRequests;
      },
      (list) => list,
    );
    final counts = countsResult.fold(
      (f) => PendingLinkCountsEntity(
        incoming: incoming.length,
        outgoing: outgoing.length,
      ),
      (c) => c,
    );

    emit(state.copyWith(
      isLoadingRequests: false,
      incomingRequests: incoming,
      outgoingRequests: outgoing,
      allRequests: all,
      pendingCounts: counts,
      isOffline: firstFailure is ConnectionFailure,
      errorMessage: firstFailure?.message,
      errorCode: firstFailure?.code,
    ));
  }

  Future<void> _onLoadHistory(
    DoctorLinksLoadHistoryEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    emit(state.copyWith(
      isLoadingHistory: true,
      clearError: true,
    ));

    final historyFuture = _repository.getSharingHistory();
    final connectionsFuture = _repository.getConnections(includeEnded: true);

    final historyResult = await historyFuture;
    final connectionsResult = await connectionsFuture;

    Failure? firstFailure;
    final events = historyResult.fold(
      (f) {
        firstFailure ??= f;
        return state.historyEvents;
      },
      (list) {
        final sorted = List<DoctorSharingHistoryEventEntity>.from(list);
        sorted.sort((a, b) {
          final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        });
        return sorted;
      },
    );

    final ended = connectionsResult.fold(
      (f) => state.endedConnections,
      (list) => list.where((c) => !c.isActive || c.endedAt != null).toList(),
    );

    emit(state.copyWith(
      isLoadingHistory: false,
      historyEvents: events,
      endedConnections: ended,
      isOffline: firstFailure is ConnectionFailure,
      errorMessage: firstFailure?.message,
      errorCode: firstFailure?.code,
    ));
  }

  Future<void> _onSendRequest(
    DoctorLinksSendRequestEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    if (state.isSubmitting) return;

    emit(state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
      clearLastSent: true,
      lastAction: DoctorLinksActionType.none,
    ));

    final result = await _repository.sendConnectionRequest(
      doctorEmail: event.doctorEmail,
      message: event.message,
    );

    await result.fold(
      (failure) async {
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: failure is ConnectionFailure,
          errorMessage: failure.message,
          errorCode: failure.code,
        ));
        if (_shouldAutoRefresh(failure.code)) {
          add(const DoctorLinksLoadOverviewEvent());
          add(const DoctorLinksLoadRequestsEvent());
        }
      },
      (request) async {
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: false,
          lastSentRequest: request,
          lastAction: DoctorLinksActionType.requestSent,
          successMessage:
              'Request sent. The doctor must accept it in LungSense Pro before any records are shared.',
        ));
        add(const DoctorLinksLoadOverviewEvent());
        add(const DoctorLinksLoadRequestsEvent());
      },
    );
  }

  Future<void> _onAcceptRequest(
    DoctorLinksAcceptRequestEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    if (state.isSubmitting) return;

    emit(state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
      clearLastAccepted: true,
      lastAction: DoctorLinksActionType.none,
    ));

    final result = await _repository.acceptRequest(event.requestId);

    await result.fold(
      (failure) async {
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: failure is ConnectionFailure,
          errorMessage: failure.message,
          errorCode: failure.code,
        ));
        if (_shouldAutoRefresh(failure.code)) {
          add(const DoctorLinksLoadRequestsEvent());
          add(const DoctorLinksLoadOverviewEvent());
        }
      },
      (connection) async {
        final updatedIncoming = state.incomingRequests
            .where((r) => r.id != event.requestId)
            .toList();
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: false,
          incomingRequests: updatedIncoming,
          lastAcceptedConnection: connection,
          lastAction: DoctorLinksActionType.requestAccepted,
          successMessage: 'Connection is now active.',
        ));
        add(const DoctorLinksLoadOverviewEvent());
        add(const DoctorLinksLoadRequestsEvent());
        add(const DoctorLinksLoadHistoryEvent());
      },
    );
  }

  Future<void> _onDeclineRequest(
    DoctorLinksDeclineRequestEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    if (state.isSubmitting) return;

    emit(state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
      lastAction: DoctorLinksActionType.none,
    ));

    final result = await _repository.declineRequest(event.requestId);

    await result.fold(
      (failure) async {
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: failure is ConnectionFailure,
          errorMessage: failure.message,
          errorCode: failure.code,
        ));
        if (_shouldAutoRefresh(failure.code)) {
          add(const DoctorLinksLoadRequestsEvent());
          add(const DoctorLinksLoadPendingCountsEvent());
        }
      },
      (_) async {
        final updatedIncoming = state.incomingRequests
            .where((r) => r.id != event.requestId)
            .toList();
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: false,
          incomingRequests: updatedIncoming,
          lastAction: DoctorLinksActionType.requestDeclined,
          successMessage: 'Connection request declined.',
        ));
        add(const DoctorLinksLoadOverviewEvent());
        add(const DoctorLinksLoadRequestsEvent());
        add(const DoctorLinksLoadHistoryEvent());
      },
    );
  }

  Future<void> _onCancelRequest(
    DoctorLinksCancelRequestEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    if (state.isSubmitting) return;

    emit(state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
      lastAction: DoctorLinksActionType.none,
    ));

    final result = await _repository.cancelRequest(event.requestId);

    await result.fold(
      (failure) async {
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: failure is ConnectionFailure,
          errorMessage: failure.message,
          errorCode: failure.code,
        ));
        if (_shouldAutoRefresh(failure.code)) {
          add(const DoctorLinksLoadRequestsEvent());
          add(const DoctorLinksLoadPendingCountsEvent());
        }
      },
      (_) async {
        final updatedOutgoing = state.outgoingRequests
            .where((r) => r.id != event.requestId)
            .toList();
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: false,
          outgoingRequests: updatedOutgoing,
          lastAction: DoctorLinksActionType.requestCancelled,
          successMessage: 'Outgoing connection request cancelled.',
        ));
        add(const DoctorLinksLoadOverviewEvent());
        add(const DoctorLinksLoadRequestsEvent());
        add(const DoctorLinksLoadHistoryEvent());
      },
    );
  }

  Future<void> _onStopSharing(
    DoctorLinksStopSharingEvent event,
    Emitter<DoctorLinksState> emit,
  ) async {
    if (state.isSubmitting) return;

    emit(state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
      lastAction: DoctorLinksActionType.none,
    ));

    final result = await _repository.stopSharing(event.linkId);

    await result.fold(
      (failure) async {
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: failure is ConnectionFailure,
          errorMessage: failure.message,
          errorCode: failure.code,
        ));
        if (_shouldAutoRefresh(failure.code)) {
          add(const DoctorLinksLoadOverviewEvent());
        }
      },
      (_) async {
        final updatedActive = state.activeConnections
            .where((c) => c.id != event.linkId)
            .toList();
        emit(state.copyWith(
          isSubmitting: false,
          isOffline: false,
          activeConnections: updatedActive,
          lastAction: DoctorLinksActionType.sharingStopped,
          successMessage:
              'Sharing stopped. Your Wellness records have been preserved.',
        ));
        add(const DoctorLinksLoadOverviewEvent());
        add(const DoctorLinksLoadHistoryEvent());
      },
    );
  }

  void _onClearFeedback(
    DoctorLinksClearFeedbackEvent event,
    Emitter<DoctorLinksState> emit,
  ) {
    emit(state.copyWith(
      clearError: true,
      clearSuccess: true,
      lastAction: DoctorLinksActionType.none,
    ));
  }

  void _onClear(
    DoctorLinksClearEvent event,
    Emitter<DoctorLinksState> emit,
  ) {
    emit(DoctorLinksState.initial());
  }

  bool _shouldAutoRefresh(String? code) {
    if (code == null) return false;
    return _refreshTriggerCodes.contains(code.trim().toLowerCase());
  }
}
