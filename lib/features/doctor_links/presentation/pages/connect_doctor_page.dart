import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/doctor_links_bloc.dart';
import '../bloc/doctor_links_event.dart';
import '../bloc/doctor_links_state.dart';
import '../widgets/doctor_link_widgets.dart';

/// Patient-initiated connection request screen ("Connect with a doctor").
class ConnectDoctorPage extends StatefulWidget {
  final String? initialDoctorEmail;

  const ConnectDoctorPage({super.key, this.initialDoctorEmail});

  @override
  State<ConnectDoctorPage> createState() => _ConnectDoctorPageState();
}

class _ConnectDoctorPageState extends State<ConnectDoctorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _messageController = TextEditingController();
  bool _submittedSuccessfully = false;

  @override
  void initState() {
    super.initState();
    _emailController =
        TextEditingController(text: widget.initialDoctorEmail ?? '');
    context.read<DoctorLinksBloc>().add(const DoctorLinksClearFeedbackEvent());
  }

  @override
  void dispose() {
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<DoctorLinksBloc>().add(
          DoctorLinksSendRequestEvent(
            doctorEmail: _emailController.text.trim(),
            message: _messageController.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Connect with a Doctor'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0.5,
      ),
      body: BlocConsumer<DoctorLinksBloc, DoctorLinksState>(
        listenWhen: (prev, curr) =>
            prev.lastAction != curr.lastAction ||
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          if (state.lastAction == DoctorLinksActionType.requestSent) {
            setState(() => _submittedSuccessfully = true);
            context
                .read<DoctorLinksBloc>()
                .add(const DoctorLinksClearFeedbackEvent());
          }
        },
        builder: (context, state) {
          if (_submittedSuccessfully) {
            return _buildConfirmationView(context);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state.errorMessage != null) ...[
                    DoctorLinksErrorBanner(
                      message: state.errorMessage!,
                      isOffline: state.isOffline,
                      onRetry: _submit,
                    ),
                    const SizedBox(height: 16),
                  ],

                  const Text(
                    'Doctor\'s LungSense Pro Email',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: 'doctor@example.com',
                      prefixIcon: const Icon(Icons.email_outlined),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Please enter your doctor\'s registered LungSense Pro email.';
                      }
                      final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                      if (!emailRegex.hasMatch(trimmed)) {
                        return 'Please enter a valid email address.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Optional Message (max 500 characters)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _messageController,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText:
                          'I would like to share my respiratory wellness records.',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const SharedCategoriesInfoCard(
                    title: 'What will be shared after acceptance',
                  ),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.supportingGreen.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Text(
                      'Sending a request does not share any data right away. Once your doctor accepts the request in LungSense Pro, they will be authorized to view all available Wellness records until you stop sharing.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.text,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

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
                      onPressed: state.isSubmitting ? null : _submit,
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
                              'Send Request',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15.5,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: TextButton(
                      onPressed: state.isSubmitting ? null : () => context.pop(),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConfirmationView(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.supportingGreen.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.supportingGreen,
                  size: 44,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Connection Request Sent',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your request to ${_emailController.text.trim()} is now pending. '
                'The doctor must accept this request in LungSense Pro before any Wellness records are shared. '
                'Pending requests expire after 14 days.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.supportingGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => context.pop(),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
