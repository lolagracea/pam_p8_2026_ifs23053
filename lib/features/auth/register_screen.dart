// lib/features/auth/register_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_snackbar.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isLoading = false;
  bool _showPass = false;
  bool _showConfirm = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final success = await context.read<AuthProvider>().register(
      name: _nameCtrl.text.trim(),
      username: _userCtrl.text.trim(),
      password: _passCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      showAppSnackBar(context,
          message: 'Pendaftaran berhasil! Silahkan masuk.',
          type: SnackBarType.success);
      context.go(RouteConstants.login);
    } else {
      showAppSnackBar(context,
          message: context.read<AuthProvider>().errorMessage,
          type: SnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          // Header gradient
          Container(
            height: 200,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colorScheme.primary, colorScheme.tertiary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back,
                            color: Colors.white),
                        onPressed: () => context.go(RouteConstants.login),
                      ),
                      const Text(
                        'Buat Akun Baru',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Form
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Daftar Sekarang',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Isi data dirimu untuk membuat akun',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                    color:
                                    colorScheme.onSurfaceVariant),
                              ),
                              const SizedBox(height: 24),

                              // Nama
                              TextFormField(
                                controller: _nameCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Lengkap',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                  hintText: 'Contoh: Budi Santoso',
                                ),
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Nama tidak boleh kosong.'
                                    : null,
                              ),
                              const SizedBox(height: 16),

                              // Username
                              TextFormField(
                                controller: _userCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                  prefixIcon:
                                  Icon(Icons.alternate_email),
                                  hintText: 'Contoh: budi123',
                                ),
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Username tidak boleh kosong.'
                                    : null,
                              ),
                              const SizedBox(height: 16),

                              // Password
                              TextFormField(
                                controller: _passCtrl,
                                obscureText: !_showPass,
                                decoration: InputDecoration(
                                  labelText: 'Kata Sandi',
                                  prefixIcon:
                                  const Icon(Icons.lock_outline),
                                  hintText: 'Min. 6 karakter',
                                  suffixIcon: IconButton(
                                    icon: Icon(_showPass
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined),
                                    onPressed: () => setState(
                                            () => _showPass = !_showPass),
                                  ),
                                ),
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                (v == null || v.trim().length < 6)
                                    ? 'Kata sandi minimal 6 karakter.'
                                    : null,
                              ),
                              const SizedBox(height: 16),

                              // Konfirmasi Password
                              TextFormField(
                                controller: _confirmCtrl,
                                obscureText: !_showConfirm,
                                decoration: InputDecoration(
                                  labelText: 'Konfirmasi Kata Sandi',
                                  prefixIcon:
                                  const Icon(Icons.lock_outline),
                                  hintText: 'Ulangi kata sandi',
                                  suffixIcon: IconButton(
                                    icon: Icon(_showConfirm
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined),
                                    onPressed: () => setState(
                                            () => _showConfirm = !_showConfirm),
                                  ),
                                ),
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                validator: (v) =>
                                v != _passCtrl.text
                                    ? 'Kata sandi tidak cocok.'
                                    : null,
                              ),
                              const SizedBox(height: 28),

                              FilledButton.icon(
                                onPressed: _isLoading ? null : _submit,
                                icon: _isLoading
                                    ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white))
                                    : const Icon(
                                    Icons.person_add_outlined),
                                label: Text(
                                  _isLoading ? 'Mendaftar...' : 'Buat Akun',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Sudah punya akun
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Sudah punya akun?',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                                  TextButton(
                                    onPressed: () => context
                                        .go(RouteConstants.login),
                                    child: const Text(
                                      'Masuk',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
