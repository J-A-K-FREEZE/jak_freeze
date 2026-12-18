import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../helpers/app_settings.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? get _user => FirebaseAuth.instance.currentUser;

  String get _displayName {
    final name = _user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = _user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return AppSettings.t('Użytkownik', 'User');
  }

  String get _initial {
    final name = _displayName.trim();
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(text: _displayName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppSettings.t('Dane konta', 'Account details'),
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppSettings.t('Nazwa użytkownika', 'Display name'),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.subtext),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: controller,
              style: TextStyle(color: AppColors.text),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.inputBg,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.border, width: 1.2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${AppSettings.t('E-mail', 'Email')}: ${_user?.email ?? '-'}',
              style: TextStyle(fontSize: 12.5, color: AppColors.subtext),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppSettings.t('Anuluj', 'Cancel'), style: TextStyle(color: AppColors.subtext)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.buttonBg,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await _user?.updateDisplayName(newName);
                await _user?.reload();
                if (mounted) setState(() {});
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(AppSettings.t('Zapisz', 'Save')),
          ),
        ],
      ),
    );
  }

  void _showSecurityDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppSettings.t('Logowanie i bezpieczeństwo', 'Login & security'),
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Text(
          AppSettings.t(
            'Wyślemy link do zmiany hasła na Twój adres:\n${_user?.email ?? ''}',
            'We will send a password reset link to:\n${_user?.email ?? ''}',
          ),
          style: TextStyle(color: AppColors.subtext, fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppSettings.t('Anuluj', 'Cancel'), style: TextStyle(color: AppColors.subtext)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.buttonBg,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final email = _user?.email;
              if (email != null && email.isNotEmpty) {
                await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppSettings.t(
                          'Wysłano e-mail z linkiem do zmiany hasła.',
                          'Password reset email sent.',
                        ),
                      ),
                    ),
                  );
                }
              }
            },
            child: Text(AppSettings.t('Wyślij link', 'Send link')),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppSettings.isDark;
    final String currentLang = AppSettings.language.value;
    final Color signedInColor =
        isDark ? const Color(0xFFA5D6A7) : const Color(0xFF3E6B48);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- GÓRNY PASEK ---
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
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.avatarBg,
                    child: Text(
                      _initial,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // --- POWRÓT ---
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left, color: AppColors.primary, size: 20),
                      const SizedBox(width: 2),
                      Text(
                        AppSettings.t('Moja lodówka', 'My fridge'),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // --- TYTUŁ ---
              Text(
                AppSettings.t('Mój profil', 'My profile'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppSettings.t('Twoje konto. Po Twojemu.', 'Your account. Your way.'),
                style: TextStyle(fontSize: 14, color: AppColors.subtext),
              ),
              const SizedBox(height: 20),

              // --- KARTA UŻYTKOWNIKA ---
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.softCard,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.avatarBg,
                      child: Text(
                        _initial,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _displayName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _user?.email ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: AppColors.subtext),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.check_circle_outline, size: 15, color: signedInColor),
                              const SizedBox(width: 5),
                              Text(
                                AppSettings.t('Zalogowano', 'Signed in'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: signedInColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- KONTO I LOGOWANIE ---
              Text(
                AppSettings.t('Konto i logowanie', 'Account & login'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    ListTile(
                      onTap: _showEditNameDialog,
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.softCard,
                        child: Icon(Icons.person_outline, color: AppColors.primary, size: 20),
                      ),
                      title: Text(
                        AppSettings.t('Dane konta', 'Account details'),
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.text),
                      ),
                      subtitle: Text(
                        AppSettings.t('Nazwa użytkownika i adres e-mail', 'Username and email address'),
                        style: TextStyle(fontSize: 12, color: AppColors.subtext),
                      ),
                      trailing: Icon(Icons.chevron_right, color: AppColors.primary),
                    ),
                    Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                    ListTile(
                      onTap: _showSecurityDialog,
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.softCard,
                        child: Icon(Icons.lock_outline, color: AppColors.primary, size: 20),
                      ),
                      title: Text(
                        AppSettings.t('Logowanie i bezpieczeństwo', 'Login & security'),
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.text),
                      ),
                      subtitle: Text(
                        AppSettings.t('Hasło i sposoby logowania', 'Password and sign-in methods'),
                        style: TextStyle(fontSize: 12, color: AppColors.subtext),
                      ),
                      trailing: Icon(Icons.chevron_right, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- USTAWIENIA APLIKACJI ---
              Text(
                AppSettings.t('Ustawienia aplikacji', 'App settings'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppSettings.t('Wygląd aplikacji', 'Appearance'),
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.text),
                        ),
                        Text(
                          isDark
                              ? AppSettings.t('Tryb ciemny', 'Dark mode')
                              : AppSettings.t('Tryb jasny', 'Light mode'),
                          style: TextStyle(fontSize: 12, color: AppColors.subtext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.softCard,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => AppSettings.setDarkMode(false)),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: !isDark ? AppColors.buttonBg : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.wb_sunny_outlined,
                                      size: 17,
                                      color: !isDark ? Colors.white : AppColors.subtext,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      AppSettings.t('Jasny', 'Light'),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: !isDark ? Colors.white : AppColors.subtext,
                                      ),
                                    ),
                                    if (!isDark) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.check, size: 15, color: Colors.white),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => AppSettings.setDarkMode(true)),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.buttonBg : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.nightlight_outlined,
                                      size: 17,
                                      color: isDark ? Colors.white : AppColors.subtext,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      AppSettings.t('Ciemny', 'Dark'),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white : AppColors.subtext,
                                      ),
                                    ),
                                    if (isDark) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.check, size: 15, color: Colors.white),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.softCard,
                          child: Icon(Icons.translate, color: AppColors.primary, size: 19),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            AppSettings.t('Język aplikacji', 'App language'),
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.text),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.softCard,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: currentLang,
                              dropdownColor: AppColors.card,
                              icon: Icon(Icons.keyboard_arrow_down, color: AppColors.primary, size: 18),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                              items: const [
                                DropdownMenuItem(value: 'pl', child: Text('Polski')),
                                DropdownMenuItem(value: 'en', child: Text('English')),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => AppSettings.setLanguage(val));
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),

              // --- PRZYCISK WYLOGUJ ---
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonBg,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout, size: 20),
                  label: Text(
                    AppSettings.t('Wyloguj', 'Sign out'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  AppSettings.t(
                    'Twoja lodówka będzie tu na Ciebie czekać.',
                    'Your fridge will be waiting for you here.',
                  ),
                  style: TextStyle(fontSize: 12, color: AppColors.subtext),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}