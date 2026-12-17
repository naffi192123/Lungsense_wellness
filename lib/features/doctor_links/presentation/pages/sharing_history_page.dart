import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/doctor_link_entities.dart';
import '../bloc/doctor_links_bloc.dart';
import '../bloc/doctor_links_event.dart';
import '../bloc/doctor_links_state.dart';
import '../widgets/doctor_link_widgets.dart';

/// Displays chronological sharing history events and ended/revoked connections.
class SharingHistoryPage extends StatefulWidget {
  const SharingHistoryPage({super.key});

  @override
  State<SharingHistoryPage> createState() => _SharingHistoryPageState();
}

class _SharingHistoryPageState extends State<SharingHistoryPage> {
  @override
  void initState() {
    super.initState();
    context.read<DoctorLinksBloc>().add(const DoctorLinksLoadHistoryEvent());
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<DoctorLinksBloc>();
    bloc.add(const DoctorLinksLoadHistoryEvent());
    await bloc.stream.firstWhere((s) => !s.isLoadingHistory);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sharing History'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0.5,
      ),
      body: BlocBuilder<DoctorLinksBloc, DoctorLinksState>(
        builder: (context, state) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _onRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state.errorMessage != null) ...[
                    DoctorLinksErrorBanner(
                      message: state.errorMessage!,
                      isOffline: state.isOffline,
                      onRetry: () => context
                          .read<DoctorLinksBloc>()
                          .add(const DoctorLinksLoadHistoryEvent()),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (state.isLoadingHistory &&
                      state.historyEvents.isEmpty &&
                      state.endedConnections.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else ...[
                    const Text(
                      'Activity Timeline',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (state.historyEvents.isEmpty)
                      _buildEmptyTimeline()
                    else
                      ...state.historyEvents.map(
                        (event) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildHistoryEventTile(event),
                        ),
                      ),

                    if (state.endedConnections.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      const Text(
                        'Past / Ended Connections',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...state.endedConnections.map(
                        (conn) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildEndedConnectionCard(conn),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyTimeline() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.history_rounded, size: 34, color: AppColors.textSecondary),
          SizedBox(height: 10),
          Text(
            'No Sharing Activity Yet',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15.5,
              color: AppColors.text,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Connection requests, acceptances, and sharing revocations will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryEventTile(DoctorSharingHistoryEventEntity event) {
    final visual = _resolveEventVisual(event.eventType);
    final actorLabel = _formatActorSide(event.actorSide);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: visual.color.withValues(alpha: 0.14),
            child: Icon(visual.icon, color: visual.color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visual.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.text,
                  ),
                ),
                if (event.doctorName != null &&
                    event.doctorName!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    event.doctorName!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (actorLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Action by: $actorLabel',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (event.message != null &&
                    event.message!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    event.message!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  formatDoctorLinkDate(event.createdAt),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndedConnectionCard(DoctorConnectionEntity conn) {
    final endedActor = _formatActorSide(conn.endedBy);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  conn.doctorName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppColors.text,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.textSecondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  conn.status.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (conn.doctorSpecialty != null &&
              conn.doctorSpecialty!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              conn.doctorSpecialty!,
              style:
                  const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
          if (conn.doctorInstitution != null &&
              conn.doctorInstitution!.isNotEmpty)
            Text(
              conn.doctorInstitution!,
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          const SizedBox(height: 6),
          if (conn.connectedAt != null)
            Text(
              'Connected: ${formatDoctorLinkDate(conn.connectedAt)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          if (conn.endedAt != null)
            Text(
              'Sharing stopped: ${formatDoctorLinkDate(conn.endedAt)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          if (endedActor != null)
            Text(
              'Stopped by: $endedActor',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }

  String? _formatActorSide(String? actorSide) {
    if (actorSide == null || actorSide.trim().isEmpty) return null;
    final lower = actorSide.trim().toLowerCase();
    if (lower == 'patient' || lower == 'wellness' || lower == 'user') {
      return 'You (Wellness User)';
    }
    if (lower == 'doctor' || lower == 'pro' || lower == 'clinician') {
      return 'Doctor (LungSense Pro)';
    }
    if (lower == 'system') {
      return 'System';
    }
    return actorSide;
  }

  _EventVisual _resolveEventVisual(String eventType) {
    final lower = eventType.trim().toLowerCase();
    if (lower.contains('accept') || lower.contains('establish') || lower.contains('linked')) {
      return _EventVisual(
        title: _humanizeEventType(eventType),
        icon: Icons.check_circle_outline_rounded,
        color: AppColors.supportingGreen,
      );
    }
    if (lower.contains('stop') || lower.contains('revok') || lower.contains('end')) {
      return _EventVisual(
        title: _humanizeEventType(eventType),
        icon: Icons.link_off_rounded,
        color: AppColors.error,
      );
    }
    if (lower.contains('declin') || lower.contains('cancel') || lower.contains('expir')) {
      return _EventVisual(
        title: _humanizeEventType(eventType),
        icon: Icons.cancel_outlined,
        color: AppColors.textSecondary,
      );
    }
    return _EventVisual(
      title: _humanizeEventType(eventType),
      icon: Icons.send_outlined,
      color: AppColors.secondary,
    );
  }

  String _humanizeEventType(String raw) {
    final cleaned = raw.replaceAll('_', ' ').replaceAll('-', ' ').trim();
    if (cleaned.isEmpty) return 'Connection Event';
    return cleaned
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}

class _EventVisual {
  final String title;
  final IconData icon;
  final Color color;

  const _EventVisual({
    required this.title,
    required this.icon,
    required this.color,
  });
}
