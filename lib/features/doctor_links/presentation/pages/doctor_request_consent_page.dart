import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/doctor_link_entities.dart';
import '../bloc/doctor_links_bloc.dart';
import '../bloc/doctor_links_event.dart';
import '../bloc/doctor_links_state.dart';
import '../widgets/doctor_link_widgets.dart';

/// Informed sharing consent screen for reviewing an incoming doctor request.
class DoctorRequestConsentPage extends StatelessWidget {
  final DoctorRequestEntity request;

  const DoctorRequestConsentPage({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Review Connection Request'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0.5,
      ),
      body: BlocConsumer<DoctorLinksBloc, DoctorLinksState>(
        listenWhen: (prev, curr) =>
            prev.lastAction != curr.lastAction ||
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          if (state.lastAction == DoctorLinksActionType.requestAccepted ||
              state.lastAction == DoctorLinksActionType.requestDeclined) {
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
                        .add(const DoctorLinksLoadRequestsEvent()),
                  ),
                  const SizedBox(height: 16),
                ],

                // Doctor Identity Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.16),
                            child: const Icon(
                              Icons.medical_services_outlined,
                              color: AppColors.supportingGreen,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  request.doctorName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                    color: AppColors.text,
                                  ),
                                ),
                                if (request.doctorSpecialty != null &&
                                    request.doctorSpecialty!.isNotEmpty)
                                  Text(
                                    request.doctorSpecialty!,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                if (request.doctorInstitution != null &&
                                    request.doctorInstitution!.isNotEmpty)
                                  Text(
                                    request.doctorInstitution!,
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
                      if (request.message != null &&
                          request.message!.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '"${request.message!}"',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.text,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        'Requested: ${formatDoctorLinkDate(request.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (request.expiresAt != null)
                        Text(
                          'Expires: ${formatDoctorLinkDate(request.expiresAt)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Purpose Explanation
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
                        'Why this doctor is requesting access',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.text,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'This doctor uses LungSense Pro to review longitudinal respiratory wellness trends and recordings. '
                        'Accepting this request links your Wellness account so they can view your respiratory wellness records in LungSense Pro.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Informational List of All Shared Categories (Non-selectable)
                const SharedCategoriesInfoCard(
                  title: 'Records the doctor will receive access to',
                ),
                const SizedBox(height: 16),

                // Informed Consent Statement
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.supportingGreen.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.supportingGreen,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'By accepting this request, you allow this doctor to view all your LungSense Wellness records, including your existing records and new records available while the connection remains active. You can stop sharing at any time.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.text,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Clear, equal-clarity actions (Accept vs Decline)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.supportingGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: state.isSubmitting
                        ? null
                        : () => context
                            .read<DoctorLinksBloc>()
                            .add(DoctorLinksAcceptRequestEvent(request.id)),
                    child: state.isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Accept and share records',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: BorderSide(
                        color: AppColors.error.withValues(alpha: 0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: state.isSubmitting
                        ? null
                        : () => context
                            .read<DoctorLinksBloc>()
                            .add(DoctorLinksDeclineRequestEvent(request.id)),
                    child: const Text(
                      'Decline request',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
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
