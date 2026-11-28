import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import 'kos_list_screen.dart';
import 'owner_dashboard_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isRegistering = false;
  bool _isPasswordObscured = true;
  bool _showFeedback = true;
  UserRole _selectedRole = UserRole.seeker;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final provider = context.read<AuthProvider>();
    setState(() => _showFeedback = true);

    final succeeded = _isRegistering
        ? await provider.register(
            email: _emailController.text,
            password: _passwordController.text,
            fullName: _fullNameController.text,
            role: _selectedRole,
            phone: _phoneController.text,
          )
        : await provider.login(
            email: _emailController.text,
            password: _passwordController.text,
          );

    if (!mounted || !succeeded) {
      return;
    }

    final profile = provider.profile;
    if (profile != null) {
      _navigateForRole(profile.role);
    }
  }

  Future<void> _resendVerificationEmail() async {
    setState(() => _showFeedback = true);
    await context.read<AuthProvider>().resendSignupConfirmation(
      email: _emailController.text,
    );
  }

  void _navigateForRole(UserRole role) {
    final navigator = Navigator.of(context);
    if (role == UserRole.owner) {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const OwnerDashboardScreen()),
        (_) => false,
      );
      return;
    }

    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const KosListScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Akun KosFinder')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _isRegistering ? 'Buat Akun' : 'Masuk ke KosFinder',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (_isRegistering) ...[
                    TextField(
                      key: const ValueKey('auth-name-field'),
                      controller: _fullNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama lengkap',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('auth-phone-field'),
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor telepon (opsional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<UserRole>(
                      key: const ValueKey('auth-role-field'),
                      initialValue: _selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Peran akun',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: UserRole.seeker,
                          child: Text('Seeker'),
                        ),
                        DropdownMenuItem(
                          value: UserRole.owner,
                          child: Text('Owner'),
                        ),
                      ],
                      onChanged: provider.isLoading
                          ? null
                          : (role) {
                              if (role != null) {
                                setState(() => _selectedRole = role);
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    key: const ValueKey('auth-email-field'),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('auth-password-field'),
                    controller: _passwordController,
                    obscureText: _isPasswordObscured,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _isPasswordObscured
                            ? 'Tampilkan password'
                            : 'Sembunyikan password',
                        icon: Icon(
                          _isPasswordObscured
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(
                            () => _isPasswordObscured = !_isPasswordObscured,
                          );
                        },
                      ),
                    ),
                  ),
                  if (_showFeedback && provider.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      provider.errorMessage!,
                      key: const ValueKey('auth-error-message'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (_showFeedback && provider.noticeMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      provider.noticeMessage!,
                      key: const ValueKey('auth-notice-message'),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const ValueKey('auth-submit'),
                    onPressed: provider.isLoading ? null : _submit,
                    child: provider.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isRegistering ? 'Daftar' : 'Masuk'),
                  ),
                  if (!_isRegistering)
                    TextButton(
                      key: const ValueKey('auth-resend-verification'),
                      onPressed: provider.isLoading
                          ? null
                          : _resendVerificationEmail,
                      child: const Text('Kirim ulang email verifikasi'),
                    ),
                  TextButton(
                    onPressed: provider.isLoading
                        ? null
                        : () {
                            setState(() {
                              _isRegistering = !_isRegistering;
                              _showFeedback = false;
                            });
                          },
                    child: Text(
                      _isRegistering
                          ? 'Sudah punya akun? Masuk'
                          : 'Belum punya akun? Daftar',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
