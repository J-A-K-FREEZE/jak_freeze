import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../helpers/app_settings.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return AppSettings.t('Nieprawidłowy adres e-mail.', 'Invalid email address.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AppSettings.t('Nieprawidłowy e-mail lub hasło.', 'Invalid email or password.');
      case 'email-already-in-use':
        return AppSettings.t('Konto z tym adresem e-mail już istnieje.', 'An account with this email already exists.');
      case 'weak-password':
        return AppSettings.t('Hasło musi mieć co najmniej 6 znaków.', 'Password must be at least 6 characters.');
      default:
        return AppSettings.t('Wystąpił błąd: ${e.message ?? e.code}', 'Error: ${e.message ?? e.code}');
    }
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = AppSettings.t('Wpisz adres e-mail i hasło.', 'Enter your email and password.');
      });
      return;
    }

    if (!_isLoginMode && name.isEmpty) {
      setState(() {
        _errorMessage = AppSettings.t('Wpisz swoje imię.', 'Enter your name.');
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isLoginMode) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await cred.user?.updateDisplayName(name);
        await cred.user?.reload();
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = _friendlyError(e));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String hint, {IconData? icon, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.subtext, fontSize: 14),
      prefixIcon: icon != null ? Icon(icon, color: AppColors.primary, size: 20) : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo + szybki przełącznik języka
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.eco_outlined, color: AppColors.primary, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            'J.A.K. Freeze',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          AppSettings.setLanguage(AppSettings.isEnglish ? 'pl' : 'en');
                          setState(() {});
                        },
                        child: Text(
                          AppSettings.isEnglish ? 'PL' : 'EN',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Nagłówek
                  Text(
                    _isLoginMode
                        ? AppSettings.t('Witaj ponownie', 'Welcome back')
                        : AppSettings.t('Załóż konto', 'Create account'),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isLoginMode
                        ? AppSettings.t(
                            'Zaloguj się, aby otworzyć swoją lodówkę.',
                            'Sign in to open your fridge.',
                          )
                        : AppSettings.t(
                            'Dołącz do J.A.K. Freeze i marnuj mniej jedzenia.',
                            'Join J.A.K. Freeze and waste less food.',
                          ),
                    style: TextStyle(fontSize: 14, color: AppColors.subtext),
                  ),
                  const SizedBox(height: 20),

                  // Karta formularza
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!_isLoginMode) ...[
                          Text(
                            AppSettings.t('Imię i nazwisko', 'Full name'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(color: AppColors.text),
                            decoration: _inputDecoration(
                              AppSettings.t('np. Ania Kowalska', 'e.g. Anna Smith'),
                              icon: Icons.person_outline,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Text(
                          AppSettings.t('Adres e-mail', 'Email address'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          style: TextStyle(color: AppColors.text),
                          decoration: _inputDecoration(
                            AppSettings.t('ania.kowalska@gmail.com', 'anna.smith@gmail.com'),
                            icon: Icons.mail_outline,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          AppSettings.t('Hasło', 'Password'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) {
                            if (!_isLoading) _submit();
                          },
                          style: TextStyle(color: AppColors.text),
                          decoration: _inputDecoration(
                            '••••••••',
                            icon: Icons.lock_outline,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.subtext,
                                size: 20,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppSettings.isDark
                                  ? const Color(0xFF421F26)
                                  : const Color(0xFFFDE8EC),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppSettings.isDark
                                    ? const Color(0xFFFF8A80)
                                    : const Color(0xFFB3261E),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.buttonBg,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isLoginMode
                                        ? AppSettings.t('Zaloguj się', 'Sign in')
                                        : AppSettings.t('Zarejestruj się', 'Sign up'),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Przełącznik Logowanie / Rejestracja
                  Center(
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          _isLoginMode = !_isLoginMode;
                          _errorMessage = null;
                        });
                      },
                      child: Text(
                        _isLoginMode
                            ? AppSettings.t(
                                'Nie masz konta? Załóż je tutaj',
                                "Don't have an account? Sign up",
                              )
                            : AppSettings.t(
                                'Masz już konto? Zaloguj się',
                                'Already have an account? Sign in',
                              ),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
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