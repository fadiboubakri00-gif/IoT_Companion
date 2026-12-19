import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import 'login_view_model.dart';

/// Authentication screen styled after `IoT_companion_frontend/login.html`
/// (Windows 7 / Aero Blue gradient background and card layout).
class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.viewModel, super.key});

  final LoginViewModel viewModel;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _credentialsFormKey = GlobalKey<FormState>();
  final _mfaFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _mfaController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberSession = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _mfaController.dispose();
    super.dispose();
  }

  Future<void> _submitCredentials() async {
    if (!(_credentialsFormKey.currentState?.validate() ?? false)) return;
    await widget.viewModel.loginCommand.execute(
      LoginCredentials(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  Future<void> _submitMfa() async {
    if (!(_mfaFormKey.currentState?.validate() ?? false)) return;
    await widget.viewModel.verifyMfaCommand.execute(_mfaController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.loginBackgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: ListenableBuilder(
                  listenable: Listenable.merge([
                    widget.viewModel,
                    widget.viewModel.loginCommand,
                    widget.viewModel.verifyMfaCommand,
                  ]),
                  builder: (context, _) {
                    final vm = widget.viewModel;
                    return _LoginCard(
                      subtitle: vm.isMfaStep
                          ? 'Vérification en deux étapes (MFA)'
                          : 'Connexion à votre espace',
                      errorMessage: vm.errorMessage,
                      child: vm.isMfaStep
                          ? _buildMfaForm(vm)
                          : _buildCredentialsForm(vm),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCredentialsForm(LoginViewModel vm) {
    return Form(
      key: _credentialsFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FieldLabel('Adresse e-mail :'),
          TextFormField(
            key: const Key('login_email_field'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            enabled: !vm.isBusy,
            decoration: const InputDecoration(hintText: 'nom@domaine.com'),
            onChanged: (_) => vm.clearError(),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Veuillez saisir votre adresse e-mail.';
              }
              if (!trimmed.contains('@') || !trimmed.contains('.')) {
                return 'Adresse e-mail invalide.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Mot de passe :'),
          TextFormField(
            key: const Key('login_password_field'),
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            enabled: !vm.isBusy,
            decoration: InputDecoration(
              hintText: 'Votre mot de passe',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
            ),
            onChanged: (_) => vm.clearError(),
            onFieldSubmitted: (_) => _submitCredentials(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Veuillez saisir votre mot de passe.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: _rememberSession,
                  activeColor: AppColors.blue,
                  onChanged: vm.isBusy
                      ? null
                      : (v) => setState(() => _rememberSession = v ?? true),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Mémoriser la session',
                  style: TextStyle(fontSize: 12.5, color: AppColors.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _AeroPrimaryButton(
            key: const Key('login_submit_button'),
            label: 'Se connecter',
            loading: vm.loginCommand.running,
            onPressed: vm.isBusy ? null : _submitCredentials,
          ),
          const SizedBox(height: 14),
          const Text(
            'Authentification sécurisée Zero Trust (DPoP + TLS 1.2+)',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildMfaForm(LoginViewModel vm) {
    return Form(
      key: _mfaFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.infoBg,
              border: Border.all(color: AppColors.infoBorder),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              vm.pendingEmail != null
                  ? 'Saisissez le code à 6 chiffres généré par votre application TOTP pour ${vm.pendingEmail}.'
                  : 'Saisissez le code à 6 chiffres généré par votre application TOTP.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.infoText),
            ),
          ),
          const _FieldLabel('Code d\'authentification (MFA) :'),
          TextFormField(
            key: const Key('mfa_code_field'),
            controller: _mfaController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 6,
            enabled: !vm.isBusy,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              hintText: 'Code à 6 chiffres',
              counterText: '',
            ),
            onChanged: (_) => vm.clearError(),
            onFieldSubmitted: (_) => _submitMfa(),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
                return 'Le code MFA doit contenir 6 chiffres.';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          _AeroPrimaryButton(
            key: const Key('mfa_verify_button'),
            label: 'Vérifier le code',
            loading: vm.verifyMfaCommand.running,
            onPressed: vm.isBusy ? null : _submitMfa,
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('mfa_cancel_button'),
            onPressed: vm.isBusy
                ? null
                : () {
                    _mfaController.clear();
                    vm.cancelMfa();
                  },
            child: const Text('Retour à la connexion'),
          ),
        ],
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.subtitle,
    required this.child,
    this.errorMessage,
  });

  final String subtitle;
  final String? errorMessage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.panelBackground,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF555555)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73000000),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              gradient: AppTheme.loginHeaderGradient,
              border: Border(bottom: BorderSide(color: Color(0xFF777777))),
            ),
            child: Column(
              children: [
                const Text(
                  'IoT Companion',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF102A45),
                    shadows: [
                      Shadow(
                        color: Color(0xE6FFFFFF),
                        offset: Offset(1, 1),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: AppColors.cardBackground,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (errorMessage != null) ...[
                  Container(
                    key: const Key('login_error_banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      border: Border.all(color: AppColors.dangerBorder),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.dangerText,
                      ),
                    ),
                  ),
                ],
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF333333),
        ),
      ),
    );
  }
}

class _AeroPrimaryButton extends StatelessWidget {
  const _AeroPrimaryButton({
    required this.label,
    required this.loading,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(3),
        child: Ink(
          height: 40,
          decoration: BoxDecoration(
            gradient: enabled
                ? AppTheme.primaryButtonGradient
                : const LinearGradient(
                    colors: [Color(0xFF8AA8C5), Color(0xFF7B99B5)],
                  ),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: AppColors.blueBorder),
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      shadows: [
                        Shadow(color: Color(0x4D000000), offset: Offset(0, -1)),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
