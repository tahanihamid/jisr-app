import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../theme/colors.dart';
import 'login_screen.dart';
import 'main_screen.dart';

// Majors from different faculties (not only programming)
const List<String> kMajors = [
  'Software Engineering',
  'Computer Engineering',
  'Information Systems',
  'Electrical & Electronics Engineering',
  'Civil Engineering',
  'Industrial Engineering',
  'Architecture',
  'Interior Architecture',
  'Business Administration',
  'Marketing',
  'Accounting & Finance',
  'International Trade',
  'Law',
  'Psychology',
  'Pharmacy',
  'Nursing',
  'Physiotherapy',
  'Nutrition & Dietetics',
  'Dentistry',
  'Graphic Design',
  'Fashion Design',
  'Communication & Media',
  'English Language & Literature',
  'Education',
  'Other',
];

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _idCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _auth = AuthService();

  String? _major;
  int _year = 1;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _idCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      await _auth.register(
        studentId: _idCtrl.text,
        email: _emailCtrl.text,
        password: _passCtrl.text,
        fullName: _nameCtrl.text,
        major: _major!,
        year: _year,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_auth.friendlyError(e))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: brandColor, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(elevation: 0, actions: const [LanguageMenu()]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('create_your_account'),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('register_sub'),
                  style: TextStyle(fontSize: 14, color: muted),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration:
                      _decoration(context.tr('full_name'), Icons.person_outline),
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? context.tr('enter_full_name')
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _idCtrl,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: _decoration(context.tr('student_id'), Icons.badge_outlined),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.isEmpty) return context.tr('enter_id');
                    if (s.length < 5) return context.tr('at_least_5');
                    if (int.tryParse(s) == null) return context.tr('numbers_only');
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration:
                      _decoration(context.tr('email_reset'), Icons.email_outlined),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.isEmpty) return context.tr('enter_email');
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
                      return context.tr('valid_email');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _major,
                  isExpanded: true,
                  decoration: _decoration(context.tr('major'), Icons.school_outlined),
                  items: kMajors
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => _major = v),
                  validator: (v) => v == null ? context.tr('select_major') : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _year,
                  decoration:
                      _decoration(context.tr('academic_year'), Icons.calendar_today_outlined),
                  items: List.generate(
                    6,
                    (i) => DropdownMenuItem(
                        value: i + 1, child: Text('${context.tr('year_n')} ${i + 1}')),
                  ),
                  onChanged: (v) => setState(() => _year = v ?? 1),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  decoration: _decoration(
                    context.tr('password'),
                    Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 6)
                      ? context.tr('at_least_6')
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _register(),
                  decoration:
                      _decoration(context.tr('confirm_password'), Icons.lock_outline),
                  validator: (v) =>
                      v != _passCtrl.text ? context.tr('no_match') : null,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _loading ? null : _register,
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            context.tr('create_account'),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(context.tr('have_account'),
                        style: TextStyle(color: muted)),
                    TextButton(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      child: Text(context.tr('sign_in')),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}