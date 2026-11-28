import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'more_strings.dart';

// The three languages of the app
const Map<String, String> kLanguages = {
  'en': 'English',
  'ar': 'العربية',
  'tr': 'Türkçe',
};

// The chosen language. When it changes, the whole app is rebuilt.
final ValueNotifier<String> languageNotifier = ValueNotifier<String>('en');

// Saves the language choice on the device
class LanguageController {
  static const _key = 'app_language';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null && kLanguages.containsKey(saved)) {
      languageNotifier.value = saved;
    }
  }

  static Future<void> set(String code) async {
    languageNotifier.value = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, code);
  }
}

// Placed once above the whole app (see main.dart). Any widget that calls
// context.tr(...) is rebuilt automatically when the language changes.
class LanguageScope extends InheritedWidget {
  final String lang;
  const LanguageScope({super.key, required this.lang, required super.child});

  @override
  bool updateShouldNotify(LanguageScope old) => old.lang != lang;
}

String _lookup(String lang, String key) =>
    kStrings[lang]?[key] ??
    kMoreStrings[lang]?[key] ??
    kStrings['en']![key] ??
    kMoreStrings['en']![key] ??
    key;

// Names stored in English (majors, skills...): translate for display only
String _lookupData(String lang, String english) =>
    kDataStrings[lang]?[english] ?? english;

extension Translate on BuildContext {
  String _lang() {
    final scope = dependOnInheritedWidgetOfExactType<LanguageScope>();
    return scope?.lang ?? languageNotifier.value;
  }

  // Use:  context.tr('sign_in')
  String tr(String key) => _lookup(_lang(), key);

  // Text with blanks:  context.trf('question_of', {'a': '3', 'b': '20'})
  String trf(String key, Map<String, Object> args) {
    var text = _lookup(_lang(), key);
    args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
    return text;
  }

  // Translate a stored English name, e.g. context.td('Software Engineering')
  String td(String english) => _lookupData(_lang(), english);

  // "Year 3" / "السنة 3" / "3. Sınıf"
  String yearLabel(int n) => trf('year_fmt', {'n': n});
}

// For places that have no context (like error messages from services)
String trNow(String key) => _lookup(languageNotifier.value, key);
String tdNow(String english) => _lookupData(languageNotifier.value, english);

// A small menu button to choose the language (used on login and settings)
class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: context.tr('language'),
      icon: const Icon(Icons.language),
      onSelected: LanguageController.set,
      itemBuilder: (_) => [
        for (final e in kLanguages.entries)
          PopupMenuItem(
            value: e.key,
            child: Row(children: [
              Icon(
                languageNotifier.value == e.key
                    ? Icons.check
                    : Icons.circle_outlined,
                size: 18,
              ),
              const SizedBox(width: 10),
              Text(e.value),
            ]),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// All the texts. Each key has English, Arabic and Turkish.
// To translate a new text: add the key to the three maps below.
// ---------------------------------------------------------------------------
const Map<String, Map<String, String>> kStrings = {
  'en': {
    'language': 'Language',
    'appearance': 'Appearance',
    'light': 'Light',
    'dark': 'Dark',
    'auto': 'Auto',
    'log_out': 'Log out',
    'tagline': 'Together, we can build the future',
    // login
    'welcome_back': 'Welcome Back',
    'sign_in_sub': 'Sign in with your student account to continue',
    'id_or_email': 'Student ID or email',
    'password': 'Password',
    'enter_id': 'Please enter your student ID',
    'id_min': 'Student ID must be at least 5 digits',
    'enter_password': 'Please enter your password',
    'password_min': 'Password must be at least 6 characters',
    'forgot_password_q': 'Forgot password?',
    'sign_in': 'Sign In',
    'new_to_jisr': 'New to Jisr?',
    'create_account': 'Create account',
    // register
    'create_your_account': 'Create your account',
    'register_sub': 'Join Jisr and start building your career from day one',
    'full_name': 'Full name',
    'enter_full_name': 'Please enter your full name',
    'student_id': 'Student ID',
    'at_least_5': 'At least 5 digits',
    'numbers_only': 'Numbers only',
    'email_reset': 'Email (for password reset)',
    'enter_email': 'Please enter your email',
    'valid_email': 'Enter a valid email address',
    'major': 'Major',
    'select_major': 'Please select your major',
    'academic_year': 'Academic year',
    'year_n': 'Year',
    'at_least_6': 'At least 6 characters',
    'confirm_password': 'Confirm password',
    'no_match': 'Passwords do not match',
    'have_account': 'Already have an account?',
    // forgot
    'send_reset': 'Send reset link',
    'forgot_sub':
        'Enter your student ID or email. We will send a reset link to the email you registered with.',
    'check_email': 'Check your email',
    'check_email_sub':
        'If an account exists for this ID, we sent a password reset link to the email it was registered with. Check your inbox and your spam folder.',
    'back_to_sign_in': 'Back to sign in',
    'enter_id_or_email': 'Please enter your student ID or email',
    // main
    'peers': 'Peers',
    'ai_advisor': 'AI Advisor',
    'assessments': 'Assessments',
    'certificates': 'Certificates',
    'profile': 'Profile',
    'nav_advisor': 'Advisor',
    'nav_tests': 'Tests',
    // errors
    'err_id_used': 'This student ID is already registered. Try signing in.',
    'err_email_used': 'This email is already registered. Try signing in.',
    'err_invalid_email': 'Please enter a valid email address.',
    'err_wrong': 'Wrong student ID or password. If you have no account yet, create one first.',
    'err_weak': 'Password is too weak. Use at least 6 characters.',
    'err_network': 'No internet connection. Please try again.',
    'err_many': 'Too many attempts. Please wait a moment.',
    'err_rules': 'The database rules blocked this action. Check that the latest Firestore rules are published.',
    'err_generic': 'Something went wrong. Please try again.',
  },
  'ar': {
    'language': 'اللغة',
    'appearance': 'المظهر',
    'light': 'فاتح',
    'dark': 'داكن',
    'auto': 'تلقائي',
    'log_out': 'تسجيل الخروج',
    'tagline': 'معاً نستطيع بناء المستقبل',
    'welcome_back': 'مرحباً بعودتك',
    'sign_in_sub': 'سجّل الدخول بحسابك الجامعي للمتابعة',
    'id_or_email': 'الرقم الجامعي أو البريد',
    'password': 'كلمة المرور',
    'enter_id': 'أدخل رقمك الجامعي',
    'id_min': 'الرقم الجامعي لا يقل عن 5 أرقام',
    'enter_password': 'أدخل كلمة المرور',
    'password_min': 'كلمة المرور لا تقل عن 6 أحرف',
    'forgot_password_q': 'نسيت كلمة المرور؟',
    'sign_in': 'تسجيل الدخول',
    'new_to_jisr': 'جديد على جسر؟',
    'create_account': 'إنشاء حساب',
    'create_your_account': 'أنشئ حسابك',
    'register_sub': 'انضم إلى جسر وابدأ بناء مسيرتك المهنية من اليوم الأول',
    'full_name': 'الاسم الكامل',
    'enter_full_name': 'أدخل اسمك الكامل',
    'student_id': 'الرقم الجامعي',
    'at_least_5': '5 أرقام على الأقل',
    'numbers_only': 'أرقام فقط',
    'email_reset': 'البريد الإلكتروني (لاستعادة كلمة المرور)',
    'enter_email': 'أدخل بريدك الإلكتروني',
    'valid_email': 'أدخل بريداً إلكترونياً صحيحاً',
    'major': 'التخصص',
    'select_major': 'اختر تخصصك',
    'academic_year': 'السنة الدراسية',
    'year_n': 'السنة',
    'at_least_6': '6 أحرف على الأقل',
    'confirm_password': 'تأكيد كلمة المرور',
    'no_match': 'كلمتا المرور غير متطابقتين',
    'have_account': 'لديك حساب بالفعل؟',
    'send_reset': 'إرسال رابط الاستعادة',
    'forgot_sub': 'أدخل رقمك الجامعي أو بريدك. سنرسل رابط الاستعادة إلى البريد الذي سجّلت به.',
    'check_email': 'تحقق من بريدك',
    'check_email_sub': 'إذا كان هناك حساب لهذا الرقم، أرسلنا رابط استعادة كلمة المرور إلى البريد المسجّل. تفقد الوارد والرسائل المزعجة.',
    'back_to_sign_in': 'العودة لتسجيل الدخول',
    'enter_id_or_email': 'أدخل رقمك الجامعي أو بريدك',
    'peers': 'الزملاء',
    'ai_advisor': 'المستشار الذكي',
    'assessments': 'الاختبارات',
    'certificates': 'الشهادات',
    'profile': 'الملف الشخصي',
    'nav_advisor': 'المستشار',
    'nav_tests': 'اختبارات',
    'err_id_used': 'هذا الرقم الجامعي مسجّل مسبقاً. جرّب تسجيل الدخول.',
    'err_email_used': 'هذا البريد مسجّل مسبقاً. جرّب تسجيل الدخول.',
    'err_invalid_email': 'أدخل بريداً إلكترونياً صحيحاً.',
    'err_wrong': 'الرقم الجامعي أو كلمة المرور خاطئة. إذا ليس لديك حساب، أنشئ واحداً أولاً.',
    'err_weak': 'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.',
    'err_network': 'لا يوجد اتصال بالإنترنت. حاول مرة أخرى.',
    'err_many': 'محاولات كثيرة. انتظر قليلاً.',
    'err_rules': 'قواعد قاعدة البيانات منعت هذا الإجراء. تأكد من نشر أحدث قواعد Firestore.',
    'err_generic': 'حدث خطأ ما. حاول مرة أخرى.',
  },
  'tr': {
    'language': 'Dil',
    'appearance': 'Görünüm',
    'light': 'Açık',
    'dark': 'Koyu',
    'auto': 'Otomatik',
    'log_out': 'Çıkış yap',
    'tagline': 'Birlikte gelece\u011fi inşa edebiliriz',
    'welcome_back': 'Tekrar Hoş Geldin',
    'sign_in_sub': 'Devam etmek için öğrenci hesabınla giriş yap',
    'id_or_email': 'Öğrenci numarası veya e-posta',
    'password': 'Şifre',
    'enter_id': 'Öğrenci numaranı gir',
    'id_min': 'Öğrenci numarası en az 5 haneli olmalı',
    'enter_password': 'Şifreni gir',
    'password_min': 'Şifre en az 6 karakter olmalı',
    'forgot_password_q': 'Şifreni mi unuttun?',
    'sign_in': 'Giriş Yap',
    'new_to_jisr': 'Jisr’de yeni misin?',
    'create_account': 'Hesap oluştur',
    'create_your_account': 'Hesabını oluştur',
    'register_sub': 'Jisr’e katıl ve kariyerini ilk günden inşa etmeye başla',
    'full_name': 'Ad soyad',
    'enter_full_name': 'Ad soyadını gir',
    'student_id': 'Öğrenci numarası',
    'at_least_5': 'En az 5 hane',
    'numbers_only': 'Sadece rakam',
    'email_reset': 'E-posta (şifre sıfırlama için)',
    'enter_email': 'E-postanı gir',
    'valid_email': 'Geçerli bir e-posta gir',
    'major': 'Bölüm',
    'select_major': 'Bölümünü seç',
    'academic_year': 'Sınıf',
    'year_n': 'Yıl',
    'at_least_6': 'En az 6 karakter',
    'confirm_password': 'Şifreyi doğrula',
    'no_match': 'Şifreler eşleşmiyor',
    'have_account': 'Zaten hesabın var mı?',
    'send_reset': 'Sıfırlama bağlantısı gönder',
    'forgot_sub': 'Öğrenci numaranı veya e-postanı gir. Kayıt olduğun e-postaya bir sıfırlama bağlantısı göndereceğiz.',
    'check_email': 'E-postanı kontrol et',
    'check_email_sub': 'Bu numaraya ait bir hesap varsa, kayıtlı e-postaya şifre sıfırlama bağlantısı gönderdik. Gelen kutunu ve spam klasörünü kontrol et.',
    'back_to_sign_in': 'Girişe dön',
    'enter_id_or_email': 'Öğrenci numaranı veya e-postanı gir',
    'peers': 'Arkadaşlar',
    'ai_advisor': 'Yapay Zekâ Danışmanı',
    'assessments': 'Testler',
    'certificates': 'Sertifikalar',
    'profile': 'Profil',
    'nav_advisor': 'Danışman',
    'nav_tests': 'Testler',
    'err_id_used': 'Bu öğrenci numarası zaten kayıtlı. Giriş yapmayı dene.',
    'err_email_used': 'Bu e-posta zaten kayıtlı. Giriş yapmayı dene.',
    'err_invalid_email': 'Geçerli bir e-posta gir.',
    'err_wrong': 'Öğrenci numarası veya şifre yanlış. Hesabın yoksa önce oluştur.',
    'err_weak': 'Şifre çok zayıf. En az 6 karakter kullan.',
    'err_network': 'İnternet bağlantısı yok. Tekrar dene.',
    'err_many': 'Çok fazla deneme. Biraz bekle.',
    'err_rules': 'Veritabanı kuralları bu işlemi engelledi. En son Firestore kurallarının yayınlandığından emin ol.',
    'err_generic': 'Bir şeyler ters gitti. Tekrar dene.',
  },
};