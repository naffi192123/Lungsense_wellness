import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/doctor_link_entities.dart';
import '../bloc/doctor_links_bloc.dart';
import '../bloc/doctor_links_event.dart';
import '../bloc/doctor_links_state.dart';
import '../widgets/doctor_link_widgets.dart';

/// Displays active connection details and provides Stop Sharing revocation.
class DoctorConnectionDetailPage extends StatelessWidget {
  final DoctorConnectionEntity connection;

  const DoctorConnectionDetailPage({super.key, required this.connection});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Connection Details'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0.5,
      ),
      body: BlocConsumer<DoctorLinksBloc, DoctorLinksState>(
        listenWhen: (prev, curr) =>
            prev.lastAction != curr.lastAction ||
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          if (state.lastAction == DoctorLinksActionType.sharingStopped) {
            if (state.successMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.successMessage!)),
              );
            }
            context
                .read<DoctorLinksBloc>()
                .add(const DoctorLinksClearFeedbackEvent());
            if (context.canPop()) {
              context.pop();
            }
          }
        },
        builder: (context, state) {
          // Use latest instance from state if available
          final latest = state.activeConnections.firstWhere(
            (c) => c.id == connection.id,
            orElse: () => connection,
          );

          return SingleChildScrollView(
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

                // Doctor Header Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.supportingGreen.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.16),
                            child: const Icon(
                              Icons.medical_services_outlined,
                              color: AppColors.supportingGreen,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  latest.doctorName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: AppColors.text,
                                  ),
                                ),
                                if (latest.doctorSpecialty != null &&
                                    latest.doctorSpecialty!.isNotEmpty)
                                  Text(
                                    latest.doctorSpecialty!,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                if (latest.doctorInstitution != null &&
                                    latest.doctorInstitution!.isNotEmpty)
                                  Text(
                                    latest.doctorInstitution!,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: AppColors.border, height: 24),
                      _DetailRow(
                        label: 'Sharing Status',
                        value: latest.isActive ? 'Active' : latest.status,
                        valueColor: latest.isActive
                            ? AppColors.supportingGreen
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 8),
                      _DetailRow(
                        label: 'Date Sharing Began',
                        value: formatDoctorLinkDate(latest.connectedAt),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Categories Being Shared
                const SharedCategoriesInfoCard(
                  title: 'Information categories being shared',
                ),
                const SizedBox(height: 16),

                // Continuing Access & Scope Clarification
                Container(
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
                      Text(
                        'About Your Connection',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.text,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '• While this connection remains active, this doctor can view your existing and newly recorded LungSense Wellness data.\n'
                        '• This connection only governs the doctor\'s access to your LungSense Wellness records. It does not grant access to clinical records, collection sessions, X-rays, or doctor notes in LungSense Pro.\n'
                        '• Stopping sharing removes future authorized Wellness data access immediately while preserving all of your Wellness scores, check-ins, and recordings.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Stop Sharing Action
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: state.isSubmitting
                        ? null
                        : () async {
                            final confirmed =
                                await showStopSharingConfirmationDialog(
                              context,
                              doctorName: latest.doctorName,
                            );
                            if (confirmed && context.mounted) {
                              context
                                  .read<DoctorLinksBloc>()
                                  .add(DoctorLinksStopSharingEvent(latest.id));
                            }
                          },
                    icon: state.isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.link_off_rounded, size: 20),
                    label: const Text(
                      'Stop Sharing',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.text,
          ),
        ),
      ],
    );
  }
}
