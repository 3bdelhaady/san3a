import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';

/// Craftsman registration: name, specialties, areas, ID photo and personal
/// photo. Also used to resubmit after a rejection (the form is prefilled).
class CraftsmanSignupScreen extends StatefulWidget {
  const CraftsmanSignupScreen({super.key});

  @override
  State<CraftsmanSignupScreen> createState() => _CraftsmanSignupScreenState();
}

class _CraftsmanSignupScreenState extends State<CraftsmanSignupScreen> {
  final _name = TextEditingController();
  final _specialties = <String>{};
  final _areas = <String>{};
  bool _idPhoto = false;
  bool _personalPhoto = false;
  bool _loaded = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    // A rejected craftsman resubmits: start from what he sent before.
    final c = AppScope.of(context).currentCraftsman;
    if (c != null) {
      _name.text = c.name;
      _specialties.addAll(c.specialtyIds);
      _areas.addAll(c.areaIds);
      _idPhoto = c.idPhotoUploaded;
      _personalPhoto = c.personalPhotoUploaded;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit(AppState state) {
    final ok = state.submitRegistration(
      name: _name.text,
      specialtyIds: _specialties.toList(),
      areaIds: _areas.toList(),
      idPhoto: _idPhoto,
      personalPhoto: _personalPhoto,
    );
    if (!ok) {
      setState(() => _error =
          'اكتب اسمك، واختار تخصص ومنطقة على الأقل، وارفع صورة البطاقة والصورة الشخصية.');
      return;
    }
    context.go(Routes.craftsmanStatus);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final resubmit = state.currentCraftsman != null;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(resubmit ? 'تعديل وإعادة الإرسال' : 'تسجيل صنايعي جديد'),
        actions: [
          TextButton(onPressed: state.signOut, child: const Text(S.logout)),
        ],
      ),
      body: PageBody(
        children: [
          const SizedBox(height: 8),
          const InfoNote(
              'بعد الإرسال، المشرف بيراجع بياناتك. مش هتشوف طلبات غير بعد الموافقة.'),
          const SizedBox(height: 18),
          const _Label('الاسم بالكامل'),
          TextField(
            key: const Key('signup-name'),
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'مثال: أحمد علي'),
          ),
          const SizedBox(height: 18),
          const _Label('التخصصات'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in state.specialties)
                _Pick(
                  key: Key('signup-specialty-${s.id}'),
                  label: s.name,
                  selected: _specialties.contains(s.id),
                  onTap: () => setState(() => _specialties.contains(s.id)
                      ? _specialties.remove(s.id)
                      : _specialties.add(s.id)),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const _Label('المناطق اللي بتشتغل فيها'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in state.areas)
                _Pick(
                  key: Key('signup-area-${a.id}'),
                  label: a.name,
                  selected: _areas.contains(a.id),
                  onTap: () => setState(() => _areas.contains(a.id)
                      ? _areas.remove(a.id)
                      : _areas.add(a.id)),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const _Label('الصور'),
          Row(
            children: [
              Expanded(
                child: _PhotoSlot(
                  key: const Key('signup-id-photo'),
                  label: 'صورة البطاقة',
                  uploaded: _idPhoto,
                  onTap: () => setState(() => _idPhoto = !_idPhoto),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PhotoSlot(
                  key: const Key('signup-personal-photo'),
                  label: 'صورة شخصية',
                  uploaded: _personalPhoto,
                  onTap: () => setState(() => _personalPhoto = !_personalPhoto),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const InfoNote(
              'نسخة تجريبية: الضغط بيحط صورة مكانية. الرفع الحقيقي هيتفعّل مع Firebase.'),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.error_outline, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_error!,
                      key: const Key('signup-error'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('signup-submit'),
            onPressed: () => _submit(state),
            child: Text(resubmit ? 'إعادة الإرسال للمراجعة' : 'إرسال للمراجعة'),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      );
}

/// Multi-select chip: black when selected, outlined when not.
class _Pick extends StatelessWidget {
  const _Pick(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.black : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.black),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(Icons.check, size: 16, color: AppColors.white),
              const SizedBox(width: 4),
            ],
            Text(label,
                style: TextStyle(
                    fontSize: 14,
                    color: selected ? AppColors.white : AppColors.black)),
          ],
        ),
      ),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot(
      {super.key,
      required this.label,
      required this.uploaded,
      required this.onTap});
  final String label;
  final bool uploaded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: uploaded ? AppColors.gray100 : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: uploaded ? AppColors.gray300 : AppColors.black),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(uploaded ? Icons.check_circle_outline : Icons.add_a_photo_outlined,
                size: 30),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(uploaded ? 'تم الرفع، اضغط للحذف' : 'اضغط للرفع',
                style: const TextStyle(fontSize: 12, color: AppColors.gray700)),
          ],
        ),
      ),
    );
  }
}

/// Where a craftsman who is not approved lands: waiting, rejected with the
/// reason, or suspended.
class CraftsmanStatusScreen extends StatelessWidget {
  const CraftsmanStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final c = state.currentCraftsman;
    if (c == null) return const SizedBox.shrink();

    final String title;
    final String body;
    switch (c.status) {
      case CraftsmanStatus.pending:
        title = 'طلبك قيد المراجعة';
        body =
            'المشرف بيراجع بياناتك وصورك. هتقدر تشوف الطلبات وتبعت عروض أول ما يوافق.';
      case CraftsmanStatus.rejected:
        title = 'تم رفض التسجيل';
        body = 'تقدر تعدّل بياناتك وتبعتها تاني.';
      case CraftsmanStatus.suspended:
        title = 'حسابك موقوف';
        body = 'تواصل مع الإدارة لمعرفة السبب.';
      case CraftsmanStatus.approved:
        title = '';
        body = '';
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('حالة الحساب'),
      ),
      body: PageBody(
        children: [
          const SizedBox(height: 24),
          Center(
            child: Icon(
              c.status == CraftsmanStatus.pending
                  ? Icons.hourglass_empty
                  : Icons.block,
              size: 56,
            ),
          ),
          const SizedBox(height: 16),
          Center(child: CraftsmanStatusBadge(c.status)),
          const SizedBox(height: 14),
          Text(title,
              key: const Key('status-title'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 15, height: 1.6, color: AppColors.gray700)),
          if (c.status == CraftsmanStatus.rejected) ...[
            const SizedBox(height: 18),
            AppCard(
              key: const Key('rejection-reason'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('سبب الرفض',
                      style: TextStyle(fontSize: 13, color: AppColors.gray700)),
                  const SizedBox(height: 4),
                  Text(c.rejectionReason ?? '-',
                      style: const TextStyle(fontSize: 16, height: 1.5)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('resubmit'),
              onPressed: () => context.go(Routes.craftsmanSignup),
              child: const Text('تعديل وإعادة الإرسال'),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('status-logout'),
            onPressed: state.signOut,
            child: const Text(S.logout),
          ),
        ],
      ),
    );
  }
}
