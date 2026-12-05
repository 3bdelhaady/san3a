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
        child: Padding(
          padding: const EdgeInsets.all(24),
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
                style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                S.appTagline,
                style: TextStyle(fontSize: 17, color: AppColors.gray700),
              ),
              const Spacer(flex: 3),
              FilledButton(
                key: const Key('enter-user'),
                onPressed: () => context.go(Routes.phone(Role.user)),
                child: const Text('أنا عميل وعايز صنايعي'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('enter-craftsman'),
                onPressed: () => context.go(Routes.phone(Role.craftsman)),
                child: const Text('أنا صنايعي'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Egyptian mobile numbers: 01 + (0, 1, 2 or 5) + 8 digits.
bool isValidEgyptPhone(String v) => RegExp(r'^01[0125]\d{8}$').hasMatch(v);

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key, required this.role});
  final Role role;

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final v = _controller.text.trim();
    if (!isValidEgyptPhone(v)) {
      setState(() => _error = 'اكتب رقم موبايل مصري صحيح، مثل 01012345678');
      return;
    }
    setState(() => _busy = true);
    final problem = await AppScope.of(context).sendCode(widget.role, v);
    if (!mounted) return;
    setState(() => _busy = false);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    context.go(Routes.otp(widget.role, v));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go(Routes.welcome)),
        title: Text('دخول ${roleTitle(widget.role)}'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              const Text(
                'رقم الموبايل',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'هنبعتلك كود تأكيد على الرقم ده.',
                style: TextStyle(fontSize: 16, color: AppColors.gray700),
              ),
              const SizedBox(height: 24),
              Directionality(
                // Digits are always typed left to right.
                textDirection: TextDirection.ltr,
                child: TextField(
                  key: const Key('phone-field'),
                  controller: _controller,
                  keyboardType: TextInputType.phone,
                  autofocus: true,
                  maxLength: 11,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 22,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700,
                  ),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: '01012345678',
                    counterText: '',
                    errorText: _error,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          '+20',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('send-code'),
                onPressed: _busy ? null : _submit,
                child: const Text('إرسال الكود'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Code entry screen. With the cloud backend the code comes by SMS; the demo
/// build accepts any six digits.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.role, required this.phone});
  final Role role;
  final String phone;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy) return;
    if (_controller.text.length != 6) {
      setState(() => _error = 'اكتب الكود المكوّن من 6 أرقام');
      return;
    }
    setState(() => _busy = true);
    final problem = await AppScope.of(context)
        .verifyCode(_controller.text, role: widget.role, phone: widget.phone);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = problem;
    });
    // On success the router redirect moves the person to the home of the role.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.go(Routes.phone(widget.role)),
        ),
        title: const Text('كود التأكيد'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              const Text(
                'اكتب الكود',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'بعتنا كود على ${widget.phone}',
                style: const TextStyle(fontSize: 16, color: AppColors.gray700),
              ),
              const SizedBox(height: 24),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  key: const Key('otp-field'),
                  controller: _controller,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 30,
                    letterSpacing: 12,
                    fontWeight: FontWeight.w800,
                  ),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _verify(),
                  decoration: InputDecoration(
                    hintText: '------',
                    counterText: '',
                    errorText: _error,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('verify-code'),
                onPressed: _busy ? null : _verify,
                child: const Text('تأكيد ودخول'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  final state = AppScope.of(context);
                  final problem = await state.sendCode(
                    widget.role,
                    widget.phone,
                  );
                  if (!context.mounted) return;
                  showToast(context, problem ?? 'تم إعادة إرسال الكود');
                },
                child: const Text('إعادة إرسال الكود'),
              ),
              const Spacer(),
              if (!AppScope.of(context).cloud)
                const InfoNote('نسخة تجريبية: أي كود من 6 أرقام بيدخّلك.'),
            ],
          ),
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
