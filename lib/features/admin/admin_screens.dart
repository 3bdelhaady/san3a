import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../craftsman/craftsman_screens.dart' show formatPercent;

/// Admin home: counters and the items waiting for a decision.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pending = state.craftsmen
        .where((c) => c.status == CraftsmanStatus.pending)
        .length;
    final openComplaints = state.complaints
        .where((c) => c.status == ComplaintStatus.open)
        .length;
    final openRequests = state.requests
        .where((r) => r.status == RequestStatus.open)
        .length;
    final totalDues = state.craftsmen.fold<double>(0, (s, c) => s + c.dues);

    return Scaffold(
      appBar: AppBar(title: const Text('لوحة المشرف')),
      body: PageBody(
        children: [
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.45,
            children: [
              _Counter(
                '$pending',
                'صنايعية بانتظار الاعتماد',
                onTap: () => context.go(Routes.adminCraftsmen),
              ),
              _Counter(
                '$openComplaints',
                'شكاوى مفتوحة',
                onTap: () => context.go(Routes.adminComplaints),
              ),
              _Counter(
                '$openRequests',
                'طلبات مفتوحة',
                onTap: () => context.go(Routes.adminRequests),
              ),
              _Counter(
                money(totalDues),
                'مستحقات على الصنايعية',
                onTap: () => context.go(Routes.adminCraftsmen),
              ),
            ],
          ),
          const SectionTitle('إعدادات سريعة'),
          AppCard(
            onTap: () => context.go(Routes.adminSettings),
            child: Row(
              children: [
                const Icon(Icons.percent),
                const SizedBox(width: 10),
                const Expanded(child: Text('نسبة العمولة')),
                Text(
                  formatPercent(state.commissionPercent),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(onPressed: state.signOut, child: const Text(S.logout)),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter(this.value, this.label, {required this.onTap});
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.gray700),
          ),
        ],
      ),
    );
  }
}

/// Approve craftsmen. Also shows each craftsman's dues and lets the admin
/// record a settlement.
class AdminCraftsmenScreen extends StatefulWidget {
  const AdminCraftsmenScreen({super.key});

  @override
  State<AdminCraftsmenScreen> createState() => _AdminCraftsmenScreenState();
}

class _AdminCraftsmenScreenState extends State<AdminCraftsmenScreen> {
  CraftsmanStatus? _filter = CraftsmanStatus.pending;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final list = state.craftsmen
        .where((c) => _filter == null || c.status == _filter)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('الصنايعية')),
      body: Column(
        children: [
          const SizedBox(height: 10),
          FilterChips<CraftsmanStatus>(
            options: const {
              CraftsmanStatus.pending: S.craftsmanPending,
              CraftsmanStatus.approved: S.craftsmanApproved,
              CraftsmanStatus.rejected: S.craftsmanRejected,
              CraftsmanStatus.suspended: S.craftsmanSuspended,
              null: S.all,
            },
            value: _filter,
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.engineering_outlined,
                    text: 'مفيش صنايعية هنا.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) =>
                        _CraftsmanCard(craftsman: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Asks for the rejection reason (required) and rejects the registration.
Future<void> _rejectDialog(
  BuildContext context,
  AppState state,
  Craftsman c,
) async {
  final reason = TextEditingController();
  String? error;
  final done = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text(
          'رفض التسجيل',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: TextField(
          key: const Key('reject-reason'),
          controller: reason,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(hintText: 'سبب الرفض', errorText: error),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(S.cancel),
          ),
          TextButton(
            key: const Key('reject-confirm'),
            onPressed: () {
              if (reason.text.trim().isEmpty) {
                setState(() => error = 'اكتب سبب الرفض');
                return;
              }
              state.rejectCraftsman(c.id, reason.text);
              Navigator.pop(ctx, true);
            },
            child: const Text('رفض'),
          ),
        ],
      ),
    ),
  );
  // The controller is not disposed here: the dialog is still animating out.
  if (done == true && context.mounted) {
    showToast(context, 'تم رفض ${c.name}');
  }
}

class _CraftsmanCard extends StatelessWidget {
  const _CraftsmanCard({required this.craftsman});
  final Craftsman craftsman;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final c = craftsman;
    return AppCard(
      key: Key('craftsman-${c.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  c.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              CraftsmanStatusBadge(c.status),
            ],
          ),
          const SizedBox(height: 6),
          InfoRow('الموبايل', c.phone),
          InfoRow(
            'التخصصات',
            c.specialtyIds.map(state.specialtyName).join('، '),
          ),
          InfoRow('المناطق', c.areaIds.map(state.areaName).join('، ')),
          if (c.status == CraftsmanStatus.rejected)
            InfoRow('سبب الرفض', c.rejectionReason ?? '-'),
          if (c.status == CraftsmanStatus.approved)
            InfoRow('المستحقات', money(c.dues)),
          const SizedBox(height: 10),
          Row(
            children: [
              if (c.status != CraftsmanStatus.approved)
                Expanded(
                  child: FilledButton(
                    key: Key('approve-${c.id}'),
                    onPressed: () {
                      state.setCraftsmanStatus(c.id, CraftsmanStatus.approved);
                      showToast(context, 'تم اعتماد ${c.name}');
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text('اعتماد'),
                  ),
                ),
              if (c.status == CraftsmanStatus.pending) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    key: Key('reject-${c.id}'),
                    onPressed: () => _rejectDialog(context, state, c),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text('رفض'),
                  ),
                ),
              ],
              if (c.status == CraftsmanStatus.approved) ...[
                if (c.dues > 0)
                  Expanded(
                    child: FilledButton(
                      key: Key('settle-${c.id}'),
                      onPressed: () async {
                        final ok = await confirmDialog(
                          context,
                          title: 'تسجيل سداد',
                          body:
                              'تسجيل أن ${c.name} سدّد ${money(c.dues)} كاملة؟',
                          yes: 'تسجيل السداد',
                        );
                        if (ok && context.mounted) {
                          state.settleDues(c.id, c.dues);
                        }
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      child: const Text('تسجيل سداد'),
                    ),
                  ),
                if (c.dues > 0) const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    key: Key('suspend-${c.id}'),
                    onPressed: () => state.setCraftsmanStatus(
                      c.id,
                      CraftsmanStatus.suspended,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text('إيقاف'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// All requests, read only, with a status filter.
class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen({super.key});

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  RequestStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final list =
        state.requests
            .where((r) => _filter == null || r.status == _filter)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(title: const Text('كل الطلبات')),
      body: Column(
        children: [
          const SizedBox(height: 10),
          FilterChips<RequestStatus>(
            options: const {
              null: S.all,
              RequestStatus.open: S.statusOpen,
              RequestStatus.inProgress: S.statusInProgress,
              RequestStatus.done: S.statusDone,
              RequestStatus.cancelled: S.statusCancelled,
              RequestStatus.expired: S.statusExpired,
            },
            value: _filter,
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.assignment_outlined,
                    text: 'مفيش طلبات هنا.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final r = list[i];
                      final accepted = r.acceptedOfferId == null
                          ? null
                          : state.offer(r.acceptedOfferId!);
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    state.specialtyName(r.specialtyId),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                RequestStatusBadge(r.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              r.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.gray700,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${state.areaName(r.areaId)} · ${r.userName} · ${state.offersFor(r.id).length} عروض',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.gray700,
                              ),
                            ),
                            if (accepted != null)
                              Text(
                                'المنفّذ: ${state.craftsman(accepted.craftsmanId).name} بسعر ${money(accepted.price)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class AdminComplaintsScreen extends StatelessWidget {
  const AdminComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final list = [...state.complaints]
      ..sort((a, b) {
        if (a.status != b.status) {
          return a.status == ComplaintStatus.open ? -1 : 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('الشكاوى')),
      body: list.isEmpty
          ? const EmptyState(icon: Icons.report_outlined, text: 'مفيش شكاوى.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final k = list[i];
                final open = k.status == ComplaintStatus.open;
                return AppCard(
                  key: Key('complaint-${k.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'على ${k.aboutName}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          StatusBadge(
                            open ? 'مفتوحة' : 'تم الحل',
                            style: open ? BadgeStyle.solid : BadgeStyle.muted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(k.text, style: const TextStyle(height: 1.6)),
                      const SizedBox(height: 6),
                      Text(
                        '${k.fromName} · ${timeAgo(k.createdAt)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.gray500,
                        ),
                      ),
                      if (open) ...[
                        const SizedBox(height: 10),
                        OutlinedButton(
                          key: Key('resolve-${k.id}'),
                          onPressed: () => state.resolveComplaint(k.id),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          child: const Text('تم الحل'),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}

/// Settings: commission percentage and links to specialties and areas.
class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  late final TextEditingController _rate;
  String? _error;

  @override
  void initState() {
    super.initState();
    _rate = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rate.text.isEmpty) {
      final p = AppScope.of(context).commissionPercent;
      _rate.text = p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString();
    }
  }

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  void _save(AppState state) {
    final v = double.tryParse(_rate.text.trim().replaceAll(',', '.'));
    if (v == null || !state.setCommission(v)) {
      setState(() => _error = 'اكتب نسبة من 0 إلى 100');
      return;
    }
    setState(() => _error = null);
    showToast(context, 'تم حفظ نسبة العمولة ${formatPercent(v)}');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: PageBody(
        children: [
          const SectionTitle('نسبة العمولة'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'نسبة من سعر كل شغلانة. تبدأ من 0%. تُطبّق على الشغل الجديد فقط.',
                  style: TextStyle(color: AppColors.gray700, height: 1.5),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('commission-field'),
                  controller: _rate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'النسبة',
                    suffixText: '%',
                    errorText: _error,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('save-commission'),
                  onPressed: () => _save(state),
                  child: const Text(S.save),
                ),
              ],
            ),
          ),
          const SectionTitle('القوائم'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  key: const Key('open-specialties'),
                  leading: const Icon(Icons.build_outlined),
                  title: const Text('التخصصات'),
                  subtitle: Text('${state.specialties.length} تخصص'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => context.push(Routes.adminSpecialties),
                ),
                const Divider(),
                ListTile(
                  key: const Key('open-areas'),
                  leading: const Icon(Icons.place_outlined),
                  title: const Text('المناطق'),
                  subtitle: Text('${state.areas.length} منطقة'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => context.push(Routes.adminAreas),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(onPressed: state.signOut, child: const Text(S.logout)),
        ],
      ),
    );
  }
}

enum CatalogKind { specialties, areas }

/// Add and remove specialties or areas.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.kind});
  final CatalogKind kind;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isSpecialties => widget.kind == CatalogKind.specialties;

  void _add(AppState state) {
    final t = _controller.text.trim();
    if (t.isEmpty) return;
    final exists = _isSpecialties
        ? state.specialties.any((s) => s.name == t)
        : state.areas.any((a) => a.name == t);
    if (exists) {
      showToast(context, 'موجود بالفعل');
      return;
    }
    _isSpecialties ? state.addSpecialty(t) : state.addArea(t);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items = _isSpecialties
        ? [for (final s in state.specialties) (s.id, s.name)]
        : [for (final a in state.areas) (a.id, a.name)];

    return Scaffold(
      appBar: AppBar(title: Text(_isSpecialties ? 'التخصصات' : 'المناطق')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('catalog-input'),
                    controller: _controller,
                    onSubmitted: (_) => _add(state),
                    decoration: InputDecoration(
                      hintText: _isSpecialties ? 'تخصص جديد' : 'منطقة جديدة',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('catalog-add'),
                  onPressed: () => _add(state),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(80, 48),
                  ),
                  child: const Text(S.add),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) {
                final (id, name) = items[i];
                return ListTile(
                  title: Text(name),
                  trailing: IconButton(
                    tooltip: S.delete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: 'حذف',
                        body: 'حذف "$name" من القائمة؟',
                        yes: S.delete,
                      );
                      if (!ok || !context.mounted) return;
                      _isSpecialties
                          ? state.removeSpecialty(id)
                          : state.removeArea(id);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
