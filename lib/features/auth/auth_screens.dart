import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';

String roleTitle(Role r) {
  switch (r) {
    case Role.user:
      return S.roleUser;
    case Role.craftsman:
      return S.roleCraftsman;
    case Role.admin:
      return S.roleAdmin;
  }
}

/// First screen. The person says which kind of account they are using.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 48),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(flex: 2),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width: 88,
                        height: 88,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.black,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(
                          Icons.handyman_outlined,
                          color: AppColors.white,
                          size: 46,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      S.appName,
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      S.appTagline,
                      style: TextStyle(fontSize: 17, color: AppColors.gray700),
                    ),
                    const Spacer(flex: 3),
                    FilledButton(
                      key: const Key('enter-user'),
                      onPressed: () => context.go(Routes.login(Role.user)),
                      child: const Text('أنا عميل وعايز صنايعي'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('enter-craftsman'),
                      onPressed: () => context.go(Routes.login(Role.craftsman)),
                      child: const Text('أنا صنايعي'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Egyptian mobile numbers: 01 + (0, 1, 2 or 5) + 8 digits.
bool isValidEgyptPhone(String v) => RegExp(r'^01[0125]\d{8}$').hasMatch(v);

/// Sign in or create an account. The cloud build uses email and password
/// (the phone number is typed by the person when registering, and is not
/// verified). The demo build only asks for a demo phone.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.role});
  final Role role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _register = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool _validEmail(String v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(v);

  Future<void> _submit() async {
    if (_busy) return;
    final state = AppScope.of(context);
    final phone = _phone.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    if (!state.cloud) {
      if (!isValidEgyptPhone(phone)) {
        setState(() => _error = 'اكتب رقم موبايل مصري صحيح، مثل 01012345678');
        return;
      }
      state.signIn(widget.role, phone);
      return;
    }
    if (!_validEmail(email)) {
      setState(() => _error = 'اكتب الإيميل صح.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'الباسورد لازم يكون 6 حروف أو أرقام على الأقل.');
      return;
    }
    if (_register && !isValidEgyptPhone(phone)) {
      setState(() => _error = 'اكتب رقم موبايل مصري صحيح، مثل 01012345678');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final problem = _register
        ? await state.signUp(
            widget.role,
            email: email,
            password: password,
            phone: phone,
          )
        : await state.logIn(email, password);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = problem;
    });
    // On success the router redirect moves the person to the home of the role.
  }

  Future<void> _forgot() async {
    final state = AppScope.of(context);
    final email = _email.text.trim();
    if (!_validEmail(email)) {
      setState(() => _error = 'اكتب إيميلك فوق الأول.');
      return;
    }
    final problem = await state.resetPassword(email);
    if (!mounted) return;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    showToast(context, 'بعتنالك رسالة على الإيميل لتغيير الباسورد');
  }

  Widget _phoneField() => Directionality(
    // Digits are always typed left to right.
    textDirection: TextDirection.ltr,
    child: TextField(
      key: const Key('phone-field'),
      controller: _phone,
      keyboardType: TextInputType.phone,
      maxLength: 11,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      decoration: const InputDecoration(
        labelText: 'رقم الموبايل',
        hintText: '01012345678',
        counterText: '',
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cloud = AppScope.of(context).cloud;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go(Routes.welcome)),
        title: Text(
          _register
              ? 'حساب جديد: ${roleTitle(widget.role)}'
              : 'دخول ${roleTitle(widget.role)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 12),
            if (cloud) ...[
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  key: const Key('email-field'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofocus: true,
                  autocorrect: false,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: const InputDecoration(labelText: 'الإيميل'),
                ),
              ),
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  key: const Key('password-field'),
                  controller: _password,
                  obscureText: true,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(labelText: 'الباسورد'),
                ),
              ),
              if (_register) ...[
                const SizedBox(height: 12),
                _phoneField(),
                const Text(
                  'الرقم ده بيوصل بيه العميل للصنايعي. مش بنبعتله كود.',
                  style: TextStyle(fontSize: 14, color: AppColors.gray700),
                ),
              ],
            ] else ...[
              _phoneField(),
              const SizedBox(height: 4),
              const InfoNote('نسخة تجريبية: اكتب رقم موبايل تجريبي بس.'),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const Key('auth-error'),
                style: const TextStyle(color: AppColors.black, fontSize: 15),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('submit-auth'),
              onPressed: _busy ? null : _submit,
              child: Text(
                !cloud
                    ? 'دخول'
                    : _register
                    ? 'إنشاء الحساب'
                    : 'دخول',
              ),
            ),
            if (cloud) ...[
              const SizedBox(height: 8),
              TextButton(
                key: const Key('toggle-mode'),
                onPressed: () => setState(() {
                  _register = !_register;
                  _error = null;
                }),
                child: Text(_register ? 'عندي حساب. دخول' : 'مفيش حساب؟ سجّل'),
              ),
              if (!_register)
                TextButton(
                  key: const Key('forgot-password'),
                  onPressed: _forgot,
                  child: const Text('نسيت الباسورد'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Profile tab shared by user and craftsman.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.roleLabel});
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: PageBody(
        children: [
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow('نوع الحساب', roleLabel),
                InfoRow('الموبايل', '+20 ${state.phone ?? ''}'),
                if (state.role == Role.craftsman) ...[
                  InfoRow('الاسم', state.me.name),
                  InfoRow(
                    'التخصصات',
                    state.me.specialtyIds.map(state.specialtyName).join('، '),
                  ),
                  InfoRow(
                    'المناطق',
                    state.me.areaIds.map(state.areaName).join('، '),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            key: const Key('logout'),
            onPressed: state.signOut,
            child: const Text(S.logout),
          ),
        ],
      ),
    );
  }
}
