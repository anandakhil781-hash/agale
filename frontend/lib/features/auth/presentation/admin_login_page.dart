import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_error_state.dart';
import '../../../core/widgets/nikkoo_form_fields.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import 'auth_controller.dart';

/// Staff & Admin portal sign-in page (`/admin/login`).
class AdminLoginPage extends ConsumerStatefulWidget {
  const AdminLoginPage({super.key});

  @override
  ConsumerState<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends ConsumerState<AdminLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await ref.read(authControllerProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (ok && mounted) {
      context.go(AppRoutes.admin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: NikkooColors.warmWhite,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(NikkooSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const NikkooSectionHeading(
                        eyebrow: 'Nikkoo Operations',
                        eyebrowColor: NikkooColors.lavender,
                        title: 'Staff & Admin Sign In',
                        subtitle:
                            'Access leads, consultation scheduling, orders, and field assignments.',
                      ),
                      const SizedBox(height: NikkooSpacing.lg),
                      NikkooTextField(
                        label: 'Work Email',
                        controller: _emailController,
                        hintText: 'admin@nikkoocurtains.local',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) =>
                            (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                      ),
                      const SizedBox(height: NikkooSpacing.md),
                      NikkooTextField(
                        label: 'Password',
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        validator: (v) => (v == null || v.length < 8)
                            ? 'Password must be at least 8 characters'
                            : null,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      if (authState.errorMessage != null) ...[
                        const SizedBox(height: NikkooSpacing.md),
                        NikkooErrorState(
                          title: 'Sign-in failed',
                          message: authState.errorMessage!,
                        ),
                      ],
                      const SizedBox(height: NikkooSpacing.lg),
                      NikkooPrimaryButton(
                        label: 'Sign In',
                        isLoading: authState.isBusy,
                        expanded: true,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: NikkooSpacing.md),
                      Center(
                        child: TextButton(
                          onPressed: () => context.go(AppRoutes.home),
                          child: const Text('← Back to Customer Website'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
