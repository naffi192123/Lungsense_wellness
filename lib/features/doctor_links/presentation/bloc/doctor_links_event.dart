import 'package:equatable/equatable.dart';

abstract class DoctorLinksEvent extends Equatable {
  const DoctorLinksEvent();

  @override
  List<Object?> get props => [];
}

/// Fetches pending incoming & outgoing request counts (used for badges).
class DoctorLinksLoadPendingCountsEvent extends DoctorLinksEvent {
  const DoctorLinksLoadPendingCountsEvent();
}

/// Loads overview data: active connections, pending incoming/outgoing, and counts.
class DoctorLinksLoadOverviewEvent extends DoctorLinksEvent {
  const DoctorLinksLoadOverviewEvent();
}

/// Loads requests management data: incoming pending, outgoing pending, and all requests.
class DoctorLinksLoadRequestsEvent extends DoctorLinksEvent {
  const DoctorLinksLoadRequestsEvent();
}

/// Loads sharing history timeline and historical (ended/revoked) connections.
class DoctorLinksLoadHistoryEvent extends DoctorLinksEvent {
  const DoctorLinksLoadHistoryEvent();
}

/// Patient-initiated connection request.
class DoctorLinksSendRequestEvent extends DoctorLinksEvent {
  final String doctorEmail;
  final String? message;

  const DoctorLinksSendRequestEvent({
    required this.doctorEmail,
    this.message,
  });

  @override
  List<Object?> get props => [doctorEmail, message];
}

/// Accept an incoming doctor request (with informed consent).
class DoctorLinksAcceptRequestEvent extends DoctorLinksEvent {
  final String requestId;

  const DoctorLinksAcceptRequestEvent(this.requestId);

  @override
  List<Object?> get props => [requestId];
}

/// Decline an incoming doctor request.
class DoctorLinksDeclineRequestEvent extends DoctorLinksEvent {
  final String requestId;

  const DoctorLinksDeclineRequestEvent(this.requestId);

  @override
  List<Object?> get props => [requestId];
}

/// Cancel an outgoing pending request.
class DoctorLinksCancelRequestEvent extends DoctorLinksEvent {
  final String requestId;

  const DoctorLinksCancelRequestEvent(this.requestId);

  @override
  List<Object?> get props => [requestId];
}

/// Stop sharing with an active connected doctor using `link_id`.
class DoctorLinksStopSharingEvent extends DoctorLinksEvent {
  final String linkId;

  const DoctorLinksStopSharingEvent(this.linkId);

  @override
  List<Object?> get props => [linkId];
}

/// Clears transient feedback messages / submission flags.
class DoctorLinksClearFeedbackEvent extends DoctorLinksEvent {
  const DoctorLinksClearFeedbackEvent();
}

/// Clears all account-specific state on logout or account switch.
class DoctorLinksClearEvent extends DoctorLinksEvent {
  const DoctorLinksClearEvent();
}
