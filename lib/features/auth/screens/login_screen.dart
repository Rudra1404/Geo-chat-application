import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../bloc/auth_bloc.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// Root screen — switches between Sign In / Register views
// ═══════════════════════════════════════════════════════════════════════════════

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (prev, curr) =>
          curr is RegisterAwaitingEmail ||
          curr is RegisterOtpSent ||
          curr is RegisterOtpVerified,
      listener: (context, state) {
        // When registration state changes, switch to register tab
        if (state is RegisterAwaitingEmail ||
            state is RegisterOtpSent ||
            state is RegisterOtpVerified) {
          if (_tabController.index != 1) {
            _tabController.animateTo(1);
          }
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 48),

                  // ── Logo ───────────────────────────────────────────────────
                  _buildLogo(cs),

                  const SizedBox(height: 24),

                  Text(
                    'GeoChat',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 200.ms),

                  const SizedBox(height: 6),

                  Text(
                    'Connect with people nearby',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: cs.onSurface.withOpacity(0.6),
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 300.ms),

                  const SizedBox(height: 36),

                  // ── Tab Bar ────────────────────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: cs.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: cs.onPrimary,
                      unselectedLabelColor: cs.onSurface.withOpacity(0.7),
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      tabs: const [
                        Tab(text: 'Sign In'),
                        Tab(text: 'Register'),
                      ],
                    ),
                  ).animate().fadeIn(delay: 400.ms),

                  const SizedBox(height: 32),

                  // ── Tab Views ──────────────────────────────────────────────
                  SizedBox(
                    height: 520,
                    child: TabBarView(
                      controller: _tabController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: const [
                        _SignInPanel(),
                        _RegisterPanel(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLogo(ColorScheme cs) {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary, cs.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(Icons.location_on, size: 44, color: Colors.white),
    ).animate().fadeIn().scale();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SIGN IN PANEL
// ═══════════════════════════════════════════════════════════════════════════════

class _SignInPanel extends StatefulWidget {
  const _SignInPanel();

  @override
  State<_SignInPanel> createState() => _SignInPanelState();
}

class _SignInPanelState extends State<_SignInPanel> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (_, curr) => curr is AuthError,
      listener: (context, state) {
        if (state is AuthError) {
          _showError(context, state.message);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;

        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Email
              _buildField(
                controller: _emailController,
                hint: 'Email address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                cs: cs,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Please enter your email';
                  if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$')
                      .hasMatch(v)) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.05),

              const SizedBox(height: 14),

              // Password
              _buildField(
                controller: _passwordController,
                hint: 'Password',
                icon: Icons.lock_outline,
                obscure: _obscure,
                cs: cs,
                suffix: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: cs.onSurface.withOpacity(0.5),
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Please enter your password';
                  return null;
                },
              ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.05),

              const SizedBox(height: 24),

              // Sign In button
              FilledButton(
                onPressed: isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Sign In',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ).animate().fadeIn(delay: 300.ms),

              const SizedBox(height: 20),

              // Info box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: cs.primary.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: cs.primary, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Don\'t have an account? Switch to the Register tab to create one.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurface.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 400.ms),
            ],
          ),
        );
      },
    );
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthBloc>().add(
            SignInRequested(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            ),
          );
    }
  }

  void _showError(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign In Failed'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// REGISTER PANEL  (3-step: Email → OTP → Password)
// ═══════════════════════════════════════════════════════════════════════════════

class _RegisterPanel extends StatefulWidget {
  const _RegisterPanel();

  @override
  State<_RegisterPanel> createState() => _RegisterPanelState();
}

class _RegisterPanelState extends State<_RegisterPanel> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  final _emailFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  bool _obscureCreate = true;
  bool _obscureConfirm = true;

  // Password strength flags
  bool _hasMinLength = false;
  bool _hasUpper = false;
  bool _hasLower = false;
  bool _hasSpecial = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_checkStrength);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _checkStrength() {
    final v = _passwordController.text;
    setState(() {
      _hasMinLength = v.length >= 7;
      _hasUpper = v.contains(RegExp(r'[A-Z]'));
      _hasLower = v.contains(RegExp(r'[a-z]'));
      _hasSpecial = v.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\;/]'));
    });
  }

  bool get _passwordValid =>
      _hasMinLength && _hasUpper && _hasLower && _hasSpecial;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (_, curr) => curr is AuthError,
      listener: (context, state) {
        if (state is AuthError) {
          _showError(context, state.message);
        }
      },
      builder: (context, state) {
        if (state is AuthLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is RegisterOtpSent) {
          return _buildOtpStep(context, state);
        }

        if (state is RegisterOtpVerified) {
          return _buildPasswordStep(context, state);
        }

        // Default: email entry step
        return _buildEmailStep(context, state);
      },
    );
  }

  // ── Step 1: Email ────────────────────────────────────────────────────────────

  Widget _buildEmailStep(BuildContext context, AuthState state) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepIndicator(cs, 1),
          const SizedBox(height: 16),
          Text(
            'Create your account',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ).animate().fadeIn(),
          const SizedBox(height: 6),
          Text(
            'Enter your email — we\'ll send you a verification code.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurface.withOpacity(0.6),
            ),
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 24),
          _buildField(
            controller: _emailController,
            hint: 'Email address',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            cs: cs,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please enter your email';
              if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$')
                  .hasMatch(v)) {
                return 'Please enter a valid email address';
              }
              return null;
            },
          ).animate().fadeIn(delay: 150.ms),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              if (_emailFormKey.currentState?.validate() ?? false) {
                context.read<AuthBloc>().add(
                      RegisterEmailSubmitted(
                          email: _emailController.text.trim()),
                    );
              }
            },
            icon: const Icon(Icons.send_outlined),
            label: const Text(
              'Send Verification Code',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ).animate().fadeIn(delay: 250.ms),
        ],
      ),
    );
  }

  // ── Step 2: OTP ──────────────────────────────────────────────────────────────

  Widget _buildOtpStep(BuildContext context, RegisterOtpSent state) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepIndicator(cs, 2),
        const SizedBox(height: 16),
        Text(
          'Check your email',
          style:
              theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ).animate().fadeIn(),
        const SizedBox(height: 6),
        Text(
          'We sent a 6-digit code to ${state.email}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurface.withOpacity(0.6),
          ),
        ).animate().fadeIn(delay: 100.ms),

        const SizedBox(height: 12),

        // Info tip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withOpacity(0.25),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cs.primary.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: cs.primary, size: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Didn\'t receive it? Check your spam/junk folder.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurface.withOpacity(0.75),
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 150.ms),

        const SizedBox(height: 24),

        // OTP input
        PinCodeTextField(
          appContext: context,
          length: 6,
          controller: _otpController,
          keyboardType: TextInputType.number,
          animationType: AnimationType.fade,
          pinTheme: PinTheme(
            shape: PinCodeFieldShape.box,
            borderRadius: BorderRadius.circular(10),
            fieldHeight: 52,
            fieldWidth: 44,
            activeColor: cs.primary,
            selectedColor: cs.primary,
            inactiveColor: cs.outline.withOpacity(0.4),
            activeFillColor: cs.primaryContainer.withOpacity(0.2),
            selectedFillColor: cs.primaryContainer.withOpacity(0.3),
            inactiveFillColor: cs.surfaceContainerHighest.withOpacity(0.5),
          ),
          enableActiveFill: true,
          onChanged: (_) {},
          onCompleted: (_) {},
        ).animate().fadeIn(delay: 200.ms),

        const SizedBox(height: 20),

        FilledButton(
          onPressed: () {
            final otp = _otpController.text.trim();
            if (otp.length != 6) {
              _showError(context, 'Please enter the complete 6-digit code.');
              return;
            }
            context
                .read<AuthBloc>()
                .add(RegisterOtpSubmitted(otp: otp));
          },
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Verify Code',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ).animate().fadeIn(delay: 250.ms),

        const SizedBox(height: 14),

        TextButton(
          onPressed: () {
            _otpController.clear();
            context.read<AuthBloc>().add(RegisterOtpResendRequested());
          },
          child: Text(
            'Resend Code',
            style: TextStyle(color: cs.primary, fontWeight: FontWeight.w500),
          ),
        ).animate().fadeIn(delay: 300.ms),
      ],
    );
  }

  // ── Step 3: Password ─────────────────────────────────────────────────────────

  Widget _buildPasswordStep(BuildContext context, RegisterOtpVerified state) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Form(
      key: _passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepIndicator(cs, 3),
          const SizedBox(height: 16),
          Text(
            'Create a password',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ).animate().fadeIn(),
          const SizedBox(height: 6),
          Text(
            'Choose a strong password for ${state.email}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurface.withOpacity(0.6),
            ),
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 20),

          // Create password field
          _buildField(
            controller: _passwordController,
            hint: 'Create password',
            icon: Icons.lock_outline,
            obscure: _obscureCreate,
            cs: cs,
            suffix: IconButton(
              icon: Icon(
                _obscureCreate
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: cs.onSurface.withOpacity(0.5),
              ),
              onPressed: () =>
                  setState(() => _obscureCreate = !_obscureCreate),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please create a password';
              if (!_passwordValid) {
                return 'Password doesn\'t meet all requirements';
              }
              return null;
            },
          ).animate().fadeIn(delay: 150.ms),

          const SizedBox(height: 10),

          // Password strength indicators
          _buildStrengthIndicators(cs, theme),

          const SizedBox(height: 16),

          // Confirm password field
          _buildField(
            controller: _confirmController,
            hint: 'Confirm password',
            icon: Icons.lock_outline,
            obscure: _obscureConfirm,
            cs: cs,
            suffix: IconButton(
              icon: Icon(
                _obscureConfirm
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: cs.onSurface.withOpacity(0.5),
              ),
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please confirm your password';
              if (v != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ).animate().fadeIn(delay: 200.ms),

          const SizedBox(height: 24),

          FilledButton.icon(
            onPressed: () {
              if (_passwordFormKey.currentState?.validate() ?? false) {
                context.read<AuthBloc>().add(
                      RegisterPasswordSubmitted(
                        password: _passwordController.text,
                        confirmPassword: _confirmController.text,
                      ),
                    );
              }
            },
            icon: const Icon(Icons.check_circle_outline),
            label: const Text(
              'Create Account',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ).animate().fadeIn(delay: 250.ms),
        ],
      ),
    );
  }

  Widget _buildStrengthIndicators(ColorScheme cs, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _strengthRow(cs, theme, _hasMinLength, 'At least 7 characters'),
        _strengthRow(cs, theme, _hasUpper, 'At least one uppercase letter (A-Z)'),
        _strengthRow(cs, theme, _hasLower, 'At least one lowercase letter (a-z)'),
        _strengthRow(
            cs, theme, _hasSpecial, 'At least one special character (!@#\$...)'),
      ],
    );
  }

  Widget _strengthRow(
      ColorScheme cs, ThemeData theme, bool met, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            child: Icon(
              met ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 16,
              color: met ? Colors.green : cs.onSurface.withOpacity(0.4),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: met ? Colors.green : cs.onSurface.withOpacity(0.5),
              fontWeight: met ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────────

  Widget _stepIndicator(ColorScheme cs, int currentStep) {
    return Row(
      children: List.generate(3, (i) {
        final step = i + 1;
        final isActive = step == currentStep;
        final isDone = step < currentStep;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
            height: 4,
            decoration: BoxDecoration(
              color: isDone
                  ? Colors.green
                  : isActive
                      ? cs.primary
                      : cs.outline.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }

  void _showError(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SHARED TEXT FIELD BUILDER
// ═══════════════════════════════════════════════════════════════════════════════

Widget _buildField({
  required TextEditingController controller,
  required String hint,
  required IconData icon,
  required ColorScheme cs,
  TextInputType keyboardType = TextInputType.text,
  bool obscure = false,
  Widget? suffix,
  String? Function(String?)? validator,
}) {
  return TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    obscureText: obscure,
    autocorrect: false,
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: cs.primary),
      suffixIcon: suffix,
      filled: true,
      fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      errorMaxLines: 2,
    ),
    validator: validator,
  );
}
