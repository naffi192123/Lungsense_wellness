import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/doctor_link_entities.dart';
import '../bloc/doctor_links_bloc.dart';
import '../bloc/doctor_links_event.dart';
import '../bloc/doctor_links_state.dart';
import '../widgets/doctor_link_widgets.dart';

/// Main overview screen for the Doctor Connections module.
class DoctorConnectionsPage extends StatefulWidget {
  const DoctorConnectionsPage({super.key});

  @override
  State<DoctorConnectionsPage> createState() => _DoctorConnectionsPageState();
}

class _DoctorConnectionsPageState extends State<DoctorConnectionsPage> {
  @override
  void initState() {
    super.initState();
    context.read<DoctorLinksBloc>().add(const DoctorLinksLoadOverviewEvent());
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<DoctorLinksBloc>();
    bloc.add(const DoctorLinksLoadOverviewEvent());
    await bloc.stream.firstWhere((s) => !s.isLoadingOverview);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Doctor Connections'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0.5,
      ),
      body: BlocConsumer<DoctorLinksBloc, DoctorLinksState>(
        listenWhen: (prev, curr) =>
            prev.lastAction != curr.lastAction ||
            prev.successMessage != curr.successMessage ||
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          if (state.lastAction == DoctorLinksActionType.sharingStopped &&
              state.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.successMessage!)),
            );
            context
                .read<DoctorLinksBloc>()
                .add(const DoctorLinksClearFeedbackEvent());
          }
        },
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
                          .add(const DoctorLinksLoadOverviewEvent()),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Summary Metrics Card
                  _buildSummaryMetricsCard(state),
                  const SizedBox(height: 16),

                  // Quick Actions (Connect, Requests with badge, Sharing History)
                  _buildActionButtons(context, state),
                  const SizedBox(height: 24),

                  // Active Connections Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Connected Doctors',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      if (state.isLoadingOverview)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (state.isLoadingOverview &&
                      state.activeConnections.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (state.activeConnections.isEmpty)
                    _buildEmptyConnectionsCard(context)
                  else
                    ...state.activeConnections.map(
                      (connection) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildConnectedDoctorCard(context, connection, state),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // How Data Sharing Works
                  _buildHowSharingWorksCard(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryMetricsCard(DoctorLinksState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _MetricTile(
            label: 'Connected',
            value: '${state.activeConnectionsCount}',
            color: AppColors.supportingGreen,
          ),
          _verticalDivider(),
          _MetricTile(
            label: 'Incoming',
            value: '${state.incomingPendingCount}',
            color: state.incomingPendingCount > 0
                ? AppColors.error
                : AppColors.textSecondary,
          ),
          _verticalDivider(),
          _MetricTile(
            label: 'Outgoing',
            value: '${state.outgoingPendingCount}',
            color: AppColors.secondary,
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 36,
      color: AppColors.border,
    );
  }

  Widget _buildActionButtons(BuildContext context, DoctorLinksState state) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.supportingGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => context.push(AppRouter.connectDoctorPath),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
            label: const Text(
              'Connect with a doctor',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => context.push(AppRouter.doctorRequestsPath),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.mark_email_unread_outlined,
                        size: 18, color: AppColors.secondary),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: Text(
                        'Requests',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (state.incomingPendingCount > 0) ...[
                      const SizedBox(width: 6),
                      PendingCountBadge(count: state.incomingPendingCount),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => context.push(AppRouter.sharingHistoryPath),
                icon: const Icon(Icons.history_rounded,
                    size: 18, color: AppColors.supportingGreen),
                label: const Text(
                  'Sharing history',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildConnectedDoctorCard(
    BuildContext context,
    DoctorConnectionEntity connection,
    DoctorLinksState state,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.supportingGreen.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.16),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: AppColors.supportingGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connection.doctorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                        color: AppColors.text,
                      ),
                    ),
                    if (connection.doctorSpecialty != null &&
                        connection.doctorSpecialty!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        connection.doctorSpecialty!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (connection.doctorInstitution != null &&
                        connection.doctorInstitution!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        connection.doctorInstitution!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.supportingGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'ACTIVE',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.supportingGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Connected: ${formatDoctorLinkDate(connection.connectedAt)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const Divider(color: AppColors.border, height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    context.push(
                      AppRouter.doctorConnectionDetailsPath,
                      extra: connection,
                    );
                  },
                  child: const Text(
                    'View Details',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: state.isSubmitting
                      ? null
                      : () async {
                          final confirmed =
                              await showStopSharingConfirmationDialog(
                            context,
                            doctorName: connection.doctorName,
                          );
                          if (confirmed && context.mounted) {
                            context
                                .read<DoctorLinksBloc>()
                                .add(DoctorLinksStopSharingEvent(connection.id));
                          }
                        },
                  child: const Text(
                    'Stop Sharing',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyConnectionsCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.health_and_safety_outlined,
              size: 32,
              color: AppColors.supportingGreen,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No Connected Doctors Yet',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'You are not currently sharing your LungSense Wellness records with any doctor. '
            'You can send a connection request using your doctor\'s LungSense Pro email, or accept an incoming request from your doctor.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowSharingWorksCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined,
                  color: AppColors.supportingGreen, size: 20),
              SizedBox(width: 8),
              Text(
                'How Data Sharing Works',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          Text(
            '• No Wellness records are shared until a connection becomes active.\n'
            '• Accepting or establishing a connection authorizes your doctor to view all available LungSense Wellness records in LungSense Pro.\n'
            '• Pending connection requests expire automatically after 14 days.\n'
            '• You remain in full control and can stop sharing at any time without deleting your Wellness records.\n'
            '• Wellness users do not receive access to clinical records from LungSense Pro.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
