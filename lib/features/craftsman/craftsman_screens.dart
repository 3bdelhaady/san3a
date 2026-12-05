import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';

/// Incoming requests: only open requests that match the craftsman's own
/// specialties and areas, with two filters on top.
class IncomingRequestsScreen extends StatefulWidget {
  const IncomingRequestsScreen({super.key});

  @override
  State<IncomingRequestsScreen> createState() => _IncomingRequestsScreenState();
}

class _IncomingRequestsScreenState extends State<IncomingRequestsScreen> {
  String? _specialtyId;
  String? _areaId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Signing out (or a status change) rebuilds this tab once before the
    // router leaves it.
    if (state.currentCraftsman == null) return const SizedBox.shrink();
    final me = state.me;
    final list = state.incomingRequests(
      specialtyId: _specialtyId,
      areaId: _areaId,
    );

    final specialtyOptions = <String?, String>{
      null: 'كل التخصصات',
      for (final id in me.specialtyIds) id: state.specialtyName(id),
    };
    final areaOptions = <String?, String>{
      null: 'كل المناطق',
      for (final id in me.areaIds) id: state.areaName(id),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('الطلبات الواردة')),
      body: Column(
        children: [
          const SizedBox(height: 10),
          FilterChips<String>(
            options: specialtyOptions,
            value: _specialtyId,
            onChanged: (v) => setState(() => _specialtyId = v),
          ),
          const SizedBox(height: 6),
          FilterChips<String>(
            options: areaOptions,
            value: _areaId,
            onChanged: (v) => setState(() => _areaId = v),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.inbox_outlined,
                    text: 'مفيش طلبات جديدة تناسب تخصصك ومنطقتك دلوقتي.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final r = list[i];
                      final mine = state.myOfferOn(r.id);
                      return AppCard(
                        key: Key('incoming-${r.id}'),
                        onTap: () =>
                            context.push(Routes.craftsmanRequest(r.id)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    state.specialtyName(r.specialtyId),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (mine != null)
                                  const StatusBadge('تم إرسال عرض')
                                else
                                  const StatusBadge(
                                    'جديد',
                                    style: BadgeStyle.solid,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              r.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.gray700,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(Icons.place_outlined, size: 18),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    state.areaName(r.areaId),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    timeAgo(r.createdAt),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.gray500,
                                    ),
                                  ),
                                ),
                              ],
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

/// Request details for a craftsman, with the price-offer form.
class CraftsmanRequestScreen extends StatefulWidget {
  const CraftsmanRequestScreen({super.key, required this.requestId});
  final String requestId;

  @override
  State<CraftsmanRequestScreen> createState() => _CraftsmanRequestScreenState();
}

class _CraftsmanRequestScreenState extends State<CraftsmanRequestScreen> {
  final _form = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit(AppState state) {
    if (!_form.currentState!.validate()) return;
    state.sendOffer(
      requestId: widget.requestId,
      price: double.parse(_price.text.trim()),
      note: _note.text.trim(),
    );
    showToast(context, 'تم إرسال عرضك للعميل');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = state.request(widget.requestId);
    final mine = state.myOfferOn(r.id);

    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الطلب')),
      body: PageBody(
        children: [
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        state.specialtyName(r.specialtyId),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    RequestStatusBadge(r.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(r.description, style: const TextStyle(height: 1.6)),
                const SizedBox(height: 10),
                InfoRow('المنطقة', state.areaName(r.areaId)),
                InfoRow('نُشر', timeAgo(r.createdAt)),
              ],
            ),
          ),
          if (mine != null) ...[
            const SectionTitle('عرضك'),
            AppCard(
              key: const Key('my-offer'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          money(mine.price),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      OfferStatusBadge(mine.status),
                    ],
                  ),
                  if (mine.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      mine.note,
                      style: const TextStyle(color: AppColors.gray700),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push(Routes.chat(mine.id)),
              icon: const Icon(Icons.chat_bubble_outline, size: 20),
              label: const Text('محادثة مع العميل'),
            ),
            if (mine.status == OfferStatus.pending &&
                r.status == RequestStatus.open) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                key: const Key('withdraw-offer'),
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    title: 'سحب العرض',
                    body: 'هيتشال عرضك من الطلب. تقدر تبعت عرض جديد بعدها طالما الطلب لسه مفتوح.',
                    yes: 'سحب العرض',
                  );
                  if (ok && context.mounted) {
                    state.withdrawOffer(mine.id);
                    showToast(context, 'تم سحب عرضك');
                  }
                },
                child: const Text('سحب العرض'),
              ),
            ],
            if (mine.status == OfferStatus.accepted &&
                r.status == RequestStatus.done) ...[
              const SizedBox(height: 10),
              _RateCustomer(requestId: r.id),
            ],
          ] else if (r.status == RequestStatus.open) ...[
            const SectionTitle('ابعت عرض سعر'),
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const Key('offer-price'),
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'السعر بالجنيه',
                      suffixText: 'ج.م',
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'اكتب سعر صحيح';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('offer-note'),
                    controller: _note,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات للعميل (اختياري)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const Key('send-offer'),
                    onPressed: () => _submit(state),
                    child: const Text('إرسال العرض'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "عملي": dues balance, jobs in progress and offers sent.
class MyWorkScreen extends StatelessWidget {
  const MyWorkScreen({super.key});

  String _ledgerLabel(LedgerType t) {
    switch (t) {
      case LedgerType.commissionDue:
        return 'عمولة مستحقة (شغل كاش)';
      case LedgerType.dueSettled:
        return 'سداد مستحقات';
      case LedgerType.onlineCommission:
        return 'عمولة خُصمت (دفع أونلاين)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.currentCraftsman == null) return const SizedBox.shrink();
    final me = state.me;
    final offers = state.myOffers;
    final active = offers
        .where(
          (o) =>
              o.status == OfferStatus.accepted &&
              state.request(o.requestId).status == RequestStatus.inProgress,
        )
        .toList();
    final pending = offers
        .where((o) => o.status == OfferStatus.pending)
        .toList();
    final done = offers
        .where(
          (o) =>
              o.status == OfferStatus.accepted &&
              state.request(o.requestId).status == RequestStatus.done,
        )
        .toList();
    final ledger = state.myLedger;

    return Scaffold(
      appBar: AppBar(title: const Text('عملي')),
      body: PageBody(
        children: [
          const SizedBox(height: 8),
          AppCard(
            key: const Key('dues-card'),
            filled: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'مستحقات عليك للمنصة',
                  style: TextStyle(fontSize: 14, color: AppColors.gray300),
                ),
                const SizedBox(height: 4),
                Text(
                  money(me.dues),
                  key: const Key('dues-amount'),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'نسبة العمولة الحالية ${formatPercent(state.commissionPercent)}. '
                  'الشغل الكاش بيسجّل المستحق هنا، والدفع الأونلاين بيخصم المستحقات الأول.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.gray300,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          StatGrid([
            StatTile('${me.jobsDone}', 'شغلانة منفّذة'),
            StatTile('${pending.length}', 'عرض في الانتظار'),
          ]),
          const SizedBox(height: 10),
          AppCard(
            child: Row(
              children: [
                const Expanded(child: Text('تقييمك')),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RatingSummary(
                      average: state.craftsmanRating(me.id).average,
                      count: state.craftsmanRating(me.id).count,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SectionTitle('شغل قيد التنفيذ (${active.length})'),
          if (active.isEmpty)
            const InfoNote('مفيش شغل قيد التنفيذ دلوقتي.')
          else
            for (final o in active) _JobTile(offer: o),
          SectionTitle('عروض في الانتظار (${pending.length})'),
          if (pending.isEmpty)
            const InfoNote('مفيش عروض في الانتظار.')
          else
            for (final o in pending) _JobTile(offer: o),
          if (done.isNotEmpty) ...[
            SectionTitle('شغل منتهي (${done.length})'),
            for (final o in done) _JobTile(offer: o),
          ],
          const SectionTitle('حركة الحساب'),
          if (ledger.isEmpty)
            const InfoNote('لسه مفيش حركة على حسابك.')
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < ledger.length; i++) ...[
                    if (i > 0) const Divider(),
                    ListTile(
                      title: Text(_ledgerLabel(ledger[i].type)),
                      subtitle: Text(timeAgo(ledger[i].createdAt)),
                      trailing: Text(
                        money(ledger[i].amount),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String formatPercent(double p) =>
    '${p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toString()}%';

/// Craftsman side of the rating: rate the customer once the job is done.
class _RateCustomer extends StatelessWidget {
  const _RateCustomer({required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final given = state.ratingBy(requestId, Role.craftsman);
    if (given != null) {
      return AppCard(
        key: const Key('my-rating'),
        child: Row(
          children: [
            const Text('تقييمك للعميل'),
            const Spacer(),
            StarRow(given.stars),
          ],
        ),
      );
    }
    return FilledButton(
      key: const Key('rate-customer'),
      onPressed: () => context.push(Routes.rate(requestId)),
      child: const Text('قيّم العميل'),
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.offer});
  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = state.request(offer.requestId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => context.push(Routes.craftsmanRequest(r.id)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.specialtyName(r.specialtyId),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${state.areaName(r.areaId)} · ${r.userName}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.gray700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      money(offer.price),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 4),
                  OfferStatusBadge(offer.status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
