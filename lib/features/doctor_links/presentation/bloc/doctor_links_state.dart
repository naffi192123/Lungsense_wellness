import 'package:equatable/equatable.dart';
import '../../domain/entities/doctor_link_entities.dart';

enum DoctorLinksActionType {
  none,
  requestSent,
  requestAccepted,
  requestDeclined,
  requestCancelled,
  sharingStopped,
}

class DoctorLinksState extends Equatable {
  final List<DoctorConnectionEntity> activeConnections;
  final List<DoctorConnectionEntity> endedConnections;
  final List<DoctorRequestEntity> incomingRequests;
  final List<DoctorRequestEntity> outgoingRequests;
  final List<DoctorRequestEntity> allRequests;
  final PendingLinkCountsEntity pendingCounts;
  final List<DoctorSharingHistoryEventEntity> historyEvents;

  final bool isLoadingOverview;
  final bool isLoadingRequests;
  final bool isLoadingHistory;
  final bool isSubmitting;
  final bool isOffline;

  final String? errorMessage;
  final String? errorCode;
  final String? successMessage;
  final DoctorLinksActionType lastAction;
  final DoctorRequestEntity? lastSentRequest;
  final DoctorConnectionEntity? lastAcceptedConnection;

  const DoctorLinksState({
    this.activeConnections = const [],
    this.endedConnections = const [],
    this.incomingRequests = const [],
    this.outgoingRequests = const [],
    this.allRequests = const [],
    this.pendingCounts = const PendingLinkCountsEntity(),
    this.historyEvents = const [],
    this.isLoadingOverview = false,
    this.isLoadingRequests = false,
    this.isLoadingHistory = false,
    this.isSubmitting = false,
    this.isOffline = false,
    this.errorMessage,
    this.errorCode,
    this.successMessage,
    this.lastAction = DoctorLinksActionType.none,
    this.lastSentRequest,
    this.lastAcceptedConnection,
  });

  factory DoctorLinksState.initial() => const DoctorLinksState();

  int get incomingPendingCount => pendingCounts.incoming;
  int get outgoingPendingCount => pendingCounts.outgoing;
  int get activeConnectionsCount => activeConnections.length;

  DoctorLinksState copyWith({
    List<DoctorConnectionEntity>? activeConnections,
    List<DoctorConnectionEntity>? endedConnections,
    List<DoctorRequestEntity>? incomingRequests,
    List<DoctorRequestEntity>? outgoingRequests,
    List<DoctorRequestEntity>? allRequests,
    PendingLinkCountsEntity? pendingCounts,
    List<DoctorSharingHistoryEventEntity>? historyEvents,
    bool? isLoadingOverview,
    bool? isLoadingRequests,
    bool? isLoadingHistory,
    bool? isSubmitting,
    bool? isOffline,
    String? errorMessage,
    bool clearError = false,
    String? errorCode,
    String? successMessage,
    bool clearSuccess = false,
    DoctorLinksActionType? lastAction,
    DoctorRequestEntity? lastSentRequest,
    bool clearLastSent = false,
    DoctorConnectionEntity? lastAcceptedConnection,
    bool clearLastAccepted = false,
  }) {
    return DoctorLinksState(
      activeConnections: activeConnections ?? this.activeConnections,
      endedConnections: endedConnections ?? this.endedConnections,
      incomingRequests: incomingRequests ?? this.incomingRequests,
      outgoingRequests: outgoingRequests ?? this.outgoingRequests,
      allRequests: allRequests ?? this.allRequests,
      pendingCounts: pendingCounts ?? this.pendingCounts,
      historyEvents: historyEvents ?? this.historyEvents,
      isLoadingOverview: isLoadingOverview ?? this.isLoadingOverview,
      isLoadingRequests: isLoadingRequests ?? this.isLoadingRequests,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isOffline: isOffline ?? this.isOffline,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
      lastAction: lastAction ?? this.lastAction,
      lastSentRequest:
          clearLastSent ? null : (lastSentRequest ?? this.lastSentRequest),
      lastAcceptedConnection: clearLastAccepted
          ? null
          : (lastAcceptedConnection ?? this.lastAcceptedConnection),
    );
  }

  @override
  List<Object?> get props => [
        activeConnections,
        endedConnections,
        incomingRequests,
        outgoingRequests,
        allRequests,
        pendingCounts,
        historyEvents,
        isLoadingOverview,
        isLoadingRequests,
        isLoadingHistory,
        isSubmitting,
        isOffline,
        errorMessage,
        errorCode,
        successMessage,
        lastAction,
        lastSentRequest,
        lastAcceptedConnection,
      ];
}
