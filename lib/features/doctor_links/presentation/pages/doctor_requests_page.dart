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

/// Request management screen with Incoming, Outgoing, and All History tabs.
class DoctorRequestsPage extends StatefulWidget {
  final int initialTab;

  const DoctorRequestsPage({super.key, this.initialTab = 0});

  @override
  State<DoctorRequestsPage> createState() => _DoctorRequestsPageState();
}

class _DoctorRequestsPageState extends State<DoctorRequestsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    context.read<DoctorLinksBloc>().add(const DoctorLinksLoadRequestsEvent());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<DoctorLinksBloc>();
    bloc.add(const DoctorLinksLoadRequestsEvent());
    await bloc.stream.firstWhere((s) => !s.isLoadingRequests);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DoctorLinksBloc, DoctorLinksState>(
      listenWhen: (prev, curr) =>
          prev.lastAction != curr.lastAction ||
          prev.successMessage != curr.successMessage,
      listener: (context, state) {
        if ((state.lastAction == DoctorLinksActionType.requestDeclined ||
                state.lastAction == DoctorLinksActionType.requestCancelled) &&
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
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Connection Requests'),
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.text,
            elevation: 0.5,
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppColors.supportingGreen,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.supportingGreen,
              tabs: [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Incoming'),
                      if (state.incomingPendingCount > 0) ...[
                        const SizedBox(width: 6),
                        PendingCountBadge(count: state.incomingPendingCount),
                      ],
                    ],
                  ),
                ),
                Tab(text: 'Outgoing (${state.outgoingRequests.length})'),
                const Tab(text: 'All'),
              ],
            ),
          ),
          body: Column(
            children: [
              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: DoctorLinksErrorBanner(
                    message: state.errorMessage!,
                    isOffline: state.isOffline,
                    onRetry: () => context
                        .read<DoctorLinksBloc>()
                        .add(const DoctorLinksLoadRequestsEvent()),
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildRequestList(
                      requests: state.incomingRequests,
                      isLoading: state.isLoadingRequests,
                      isSubmitting: state.isSubmitting,
                      emptyTitle: 'No Incoming Requests',
                      emptyMessage:
                          'When a LungSense Pro doctor requests access to your Wellness records, it will appear here for your review.',
                      builder: (req) => _buildIncomingCard(context, req, state),
                    ),
                    _buildRequestList(
                      requests: state.outgoingRequests,
                      isLoading: state.isLoadingRequests,
                      isSubmitting: state.isSubmitting,
                      emptyTitle: 'No Outgoing Requests',
                      emptyMessage:
                          'Requests you send to LungSense Pro doctors will appear here while waiting for acceptance.',
                      builder: (req) => _buildOutgoingCard(context, req, state),
                    ),
                    _buildRequestList(
                      requests: state.allRequests,
                      isLoading: state.isLoadingRequests,
                      isSubmitting: state.isSubmitting,
                      emptyTitle: 'No Request History',
                      emptyMessage:
                          'Past and current connection requests will appear here.',
                      builder: (req) => _buildAllRequestCard(context, req, state),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRequestList({
    required List<DoctorRequestEntity> requests,
    required bool isLoading,
    required bool isSubmitting,
    required String emptyTitle,
    required String emptyMessage,
    required Widget Function(DoctorRequestEntity) builder,
  }) {
    if (isLoading && requests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _onRefresh,
      child: requests.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.inbox_outlined,
                        size: 36,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        emptyTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        emptyMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, index) => builder(requests[index]),
            ),
    );
  }

  Widget _buildIncomingCard(
    BuildContext context,
    DoctorRequestEntity req,
    DoctorLinksState state,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  req.doctorName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15.5,
                    color: AppColors.text,
                  ),
                ),
              ),
              RequestStatusPill(status: req.status),
            ],
          ),
          if (req.doctorSpecialty != null && req.doctorSpecialty!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              req.doctorSpecialty!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (req.doctorInstitution != null &&
              req.doctorInstitution!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              req.doctorInstitution!,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (req.message != null && req.message!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '"${req.message!}"',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.text,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Requested: ${formatDoctorLinkDate(req.createdAt)}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (req.expiresAt != null)
            Text(
              'Expires: ${formatDoctorLinkDate(req.expiresAt)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.supportingGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: state.isSubmitting
                      ? null
                      : () => context.push(
                            AppRouter.doctorRequestConsentPath,
                            extra: req,
                          ),
                  child: const Text(
                    'Review Request',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: BorderSide(color: AppColors.error.withValues(alpha: 0.45)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: state.isSubmitting
                    ? null
                    : () => context
                        .read<DoctorLinksBloc>()
                        .add(DoctorLinksDeclineRequestEvent(req.id)),
                child: const Text(
                  'Decline',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOutgoingCard(
    BuildContext context,
    DoctorRequestEntity req,
    DoctorLinksState state,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  req.doctorName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15.5,
                    color: AppColors.text,
                  ),
                ),
              ),
              RequestStatusPill(status: req.status),
            ],
          ),
          if (req.doctorEmail != null && req.doctorEmail!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              req.doctorEmail!,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Waiting for the doctor to accept in LungSense Pro',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sent: ${formatDoctorLinkDate(req.createdAt)}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (req.expiresAt != null)
            Text(
              'Expires: ${formatDoctorLinkDate(req.expiresAt)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: BorderSide(color: AppColors.error.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: state.isSubmitting
                  ? null
                  : () => context
                      .read<DoctorLinksBloc>()
                      .add(DoctorLinksCancelRequestEvent(req.id)),
              child: const Text(
                'Cancel Request',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllRequestCard(
    BuildContext context,
    DoctorRequestEntity req,
    DoctorLinksState state,
  ) {
    if (req.isPending && req.incoming) {
      return _buildIncomingCard(context, req, state);
    }
    if (req.isPending && !req.incoming) {
      return _buildOutgoingCard(context, req, state);
    }

    final canReinitiate = req.status == DoctorRequestStatus.declined ||
        req.status == DoctorRequestStatus.cancelled ||
        req.status == DoctorRequestStatus.expired;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  req.doctorName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.text,
                  ),
                ),
              ),
              RequestStatusPill(status: req.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            req.incoming ? 'Incoming from doctor' : 'Sent by you',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (req.createdAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Created: ${formatDoctorLinkDate(req.createdAt)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
          if (req.respondedAt != null)
            Text(
              'Responded: ${formatDoctorLinkDate(req.respondedAt)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            )
          else if (req.expiresAt != null)
            Text(
              'Expired/Expires: ${formatDoctorLinkDate(req.expiresAt)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          if (canReinitiate) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => context.push(
                  AppRouter.connectDoctorPath,
                  extra: req.doctorEmail,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Send New Request'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
