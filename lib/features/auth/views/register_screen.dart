import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:praktikum_mobile/core/di/auth_repository_scope.dart';
import 'package:praktikum_mobile/core/network/api_config.dart';
import 'package:praktikum_mobile/features/auth/data/auth_repository.dart';
import 'package:praktikum_mobile/features/auth/viewmodels/register_view_model.dart';
import 'package:praktikum_mobile/routes/app_routes.dart';
import 'package:praktikum_mobile/shared/widgets/app_button.dart';
import 'package:praktikum_mobile/shared/widgets/app_text_field.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Daftar akun penumpang dengan email mahasiswa, lalu langsung masuk.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  RegisterViewModel? _viewModel;

  RegisterViewModel get _vm => _viewModel!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel ??= RegisterViewModel(
      repository:
          AuthRepositoryScope.maybeOf(context) ?? const LocalAuthRepository(),
    );
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = await _vm.register(
      name: _name.text,
      email: _email.text,
      password: _password.text,
    );
    if (!mounted || user == null) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Akunmu sudah jadi. Yuk, cari tebengan!')),
      );
    // Login di bawahnya ikut ditutup, jadi tombol kembali keluar aplikasi.
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.home,
      (_) => false,
      arguments: user.firstName,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _form(),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _form() => Form(
    key: _formKey,
    autovalidateMode: AutovalidateMode.onUnfocus,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Bikin akun dulu, yuk!', style: AppTextStyles.headingMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Khusus mahasiswa Unand, jadi pakai email mahasiswamu.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Nama lengkap',
          hint: 'Nama yang dikenal pengemudi',
          controller: _name,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          validator: _vm.validateName,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Email mahasiswa',
          hint: 'nama@student.unand.ac.id',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: _vm.validateEmail,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Password',
          hint: 'Minimal 8 karakter',
          controller: _password,
          obscureText: !_vm.passwordVisible,
          textInputAction: TextInputAction.done,
          validator: _vm.validatePassword,
          onFieldSubmitted: (_) => _submit(),
          suffix: IconButton(
            tooltip: _vm.passwordVisible
                ? 'Sembunyikan password'
                : 'Lihat password',
            onPressed: _vm.togglePassword,
            icon: Icon(
              _vm.passwordVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_vm.errorMessage case final message?) ...[
          ErrorBanner(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        AppButton(
          label: _vm.submitting ? 'Lagi daftar…' : 'Daftar Sekarang!',
          onPressed: _vm.submitting ? null : _submit,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Sudah punya akun?',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            TextButton(
              onPressed: _vm.submitting ? null : () => Navigator.pop(context),
              child: const Text('Masuk saja'),
            ),
          ],
        ),
        if (ApiConfig.privacyPolicy case final url?)
          TextButton(
            onPressed: () => launchUrl(url, mode: LaunchMode.inAppBrowserView),
            child: const Text('Baca kebijakan privasi'),
          ),
      ],
    ),
  );
}
