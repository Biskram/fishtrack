import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/app_state.dart';
import '../ui/app_theme.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  static const _quickAccounts = <({String login, String password})>[
    (login: 'Oliwier', password: '1234'),
    (login: 'Marcel', password: '1234'),
    (login: 'Bartek', password: '1234'),
    (login: 'Konto1', password: '1234'),
    (login: 'Konto2', password: '1234'),
    (login: 'Konto3', password: '1234'),
  ];

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final login = _loginController.text.trim();
    final password = _passwordController.text;
    if (login.isEmpty || password.isEmpty) {
      setState(() => _error = 'Wpisz login i hasło.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AppStateScope.of(context).signIn(login: login, password: password);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Nieprawidłowy login lub hasło.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillQuickAccount(String login, String password) {
    _loginController.text = login;
    _passwordController.text = password;
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final state = AppStateScope.of(context);

    return Scaffold(
      backgroundColor: chrome.pageBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  Text(
                    'FishTrack',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Zaloguj się, żeby wejść do aplikacji.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.74),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppGradientCard(
                    gradient: LinearGradient(
                      colors: [
                        chrome.cardBackgroundAlt,
                        chrome.cardBackground,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderColor: Colors.white.withValues(alpha: 0.08),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _AuthField(
                          controller: _loginController,
                          label: 'Login',
                          hint: 'Login',
                          icon: Icons.person_outline_rounded,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        _AuthField(
                          controller: _passwordController,
                          label: 'Hasło',
                          hint: 'Wpisz hasło',
                          icon: Icons.lock_outline_rounded,
                          obscure: true,
                          onSubmitted: (_) => _submit(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: Color(0xFFFCA5A5),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (state.initError != null && !state.backendOnline) ...[
                          const SizedBox(height: 12),
                          Text(
                            state.initError!,
                            style: const TextStyle(
                              color: Color(0xFFFCD34D),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: AppGradientButton(
                            onPressed: _loading ? null : _submit,
                            child: Text(_loading ? 'Logowanie...' : 'Zaloguj się'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _quickAccounts
                        .map(
                          (account) => _QuickAccountChip(
                            login: account.login,
                            onTap: () => _fillQuickAccount(
                              account.login,
                              account.password,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ]
                    .animate(interval: 70.ms)
                    .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                    .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const _AuthField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.34),
            ),
            prefixIcon: Icon(icon, color: chrome.primaryAccentStrong),
            filled: true,
            fillColor: chrome.cardBackgroundAlt.withValues(alpha: 0.92),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(
                color: chrome.primaryAccentStrong.withValues(alpha: 0.9),
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAccountChip extends StatelessWidget {
  final String login;
  final VoidCallback onTap;

  const _QuickAccountChip({
    required this.login,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: chrome.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_outline_rounded, size: 16, color: chrome.primaryAccentStrong),
              const SizedBox(width: 8),
              Text(
                login,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
