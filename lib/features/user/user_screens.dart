import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';

/// "طلباتي": the user's requests, newest first.
class UserRequestsScreen extends StatelessWidget {
  const UserRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final list = state.myRequests;
    return Scaffold(
      appBar: AppBar(title: const Text('طلباتي')),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-request'),
        onPressed: () => context.push(Routes.userNewRequest),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.white,
        elevation: 0,
        icon: const Icon(Icons.add),
        label: const Text(
          'طلب جديد',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.assignment_outlined,
              text: 'لسه ما طلبتش صنايعي.\nاضغط على "طلب جديد" وابدأ.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final r = list[i];
                final offers = state.offersFor(r.id).length;
                return AppCard(
                  key: Key('request-card-${r.id}'),
                  onTap: () => context.push(Routes.userRequest(r.id)),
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
                          RequestStatusBadge(r.status),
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
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              r.status == RequestStatus.open
                                  ? '$offers عروض'
                                  : timeAgo(r.createdAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: r.status == RequestStatus.open
                                  ? const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    )
                                  : const TextStyle(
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
    );
  }
}

/// Post a request: specialty, area and description.
class NewRequestScreen extends StatefulWidget {
  const NewRequestScreen({super.key});

  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  final _form = GlobalKey<FormState>();
  final _desc = TextEditingController();
  String? _specialtyId;
  String? _areaId;

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    final r = state.postRequest(
      specialtyId: _specialtyId!,
      areaId: _areaId!,
      description: _desc.text.trim(),
    );
    context.pushReplacement(Routes.userRequest(r.id));
    showToast(context, 'تم نشر طلبك. العروض هتوصلك هنا.');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('طلب جديد')),
      body: Form(
        key: _form,
        child: PageBody(
          children: [
            const SizedBox(height: 12),
            const _FieldLabel('التخصص المطلوب'),
            DropdownButtonFormField<String>(
              isExpanded: true,
              key: const Key('specialty-field'),
              initialValue: _specialtyId,
              hint: const Text('اختار التخصص'),
              items: [
                for (final s in state.specialties)
                  DropdownMenuItem(value: s.id, child: Text(s.name)),
              ],
              onChanged: (v) => setState(() => _specialtyId = v),
              validator: (v) => v == null ? 'اختار التخصص' : null,
            ),
            const SizedBox(height: 18),
            const _FieldLabel('المنطقة'),
            DropdownButtonFormField<String>(
              isExpanded: true,
              key: const Key('area-field'),
              initialValue: _areaId,
              hint: const Text('اختار المنطقة'),
              items: [
                for (final a in state.areas)
                  DropdownMenuItem(value: a.id, child: Text(a.name)),
              ],
              onChanged: (v) => setState(() => _areaId = v),
              validator: (v) => v == null ? 'اختار المنطقة' : null,
            ),
            const SizedBox(height: 18),
            const _FieldLabel('وصف المشكلة'),
            TextFormField(
              key: const Key('description-field'),
              controller: _desc,
              minLines: 4,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'اكتب المشكلة بالتفصيل عشان العروض تبقى دقيقة',
              ),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'اكتب وصف لا يقل عن 10 حروف'
                  : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('submit-request'),
              onPressed: _submit,
              child: const Text('نشر الطلب'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
    ),
  );
}

/// Request details: offers to compare, pick one, then follow the job.
class UserRequestScreen extends StatelessWidget {
  const UserRequestScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = state.request(requestId);
    final offers = state.offersFor(r.id);
    final accepted = r.acceptedOfferId == null
        ? null
        : state.offer(r.acceptedOfferId!);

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
                if (r.status == RequestStatus.open)
                  InfoRow('ينتهي بعد', _daysText(state.daysLeft(r))),
              ],
            ),
          ),
          if (r.status == RequestStatus.expired) ...[
            const SizedBox(height: 14),
            const InfoNote(
              'انتهت مهلة الطلب (7 أيام) من غير اختيار عرض. تقدر تفتحه تاني بضغطة واحدة.',
              icon: Icons.schedule,
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('reopen-request'),
              onPressed: () {
                state.reopenRequest(r.id);
                showToast(context, 'تم إعادة فتح الطلب لمدة 7 أيام');
              },
              child: const Text('إعادة فتح الطلب'),
            ),
          ],
          if (r.status == RequestStatus.open) ...[
            SectionTitle('العروض (${offers.length})'),
            if (offers.isEmpty)
              const InfoNote('لسه ما وصلتش عروض. هنبلغ الصنايعية المناسبين.')
            else ...[
              const InfoNote(
                'العروض مرتبة من الأرخص للأغلى. قارن واختار عرض واحد.',
              ),
              const SizedBox(height: 10),
              for (final o in offers) ...[
                _OfferCard(offer: o, canPick: true),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('cancel-request'),
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'إلغاء الطلب',
                  body: 'هيتم إلغاء الطلب وكل العروض عليه.',
                  yes: 'إلغاء الطلب',
                );
                if (ok && context.mounted) state.cancelRequest(r.id);
              },
              child: const Text('إلغاء الطلب'),
            ),
          ] else if (accepted != null) ...[
            SectionTitle(
              r.status == RequestStatus.done
                  ? 'الصنايعي المنفّذ'
                  : 'الصنايعي المختار',
            ),
            _OfferCard(offer: accepted, canPick: false),
            const SizedBox(height: 16),
            if (r.status == RequestStatus.inProgress) ...[
              FilledButton(
                key: const Key('complete-cash'),
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    title: 'تأكيد التنفيذ',
                    body:
                        'هل تم الشغل ودفعت ${money(accepted.price)} كاش للصنايعي؟',
                    yes: 'تم، دفعت كاش',
                  );
                  if (ok && context.mounted) {
                    state.completeJob(r.id, PaymentMethod.cash);
                  }
                },
                child: const Text('تم التنفيذ والدفع كاش'),
              ),
              const SizedBox(height: 10),
              // Online payment has no gateway yet: the button is visible and
              // disabled on purpose (see docs/decisions.md).
              const FilledButton(
                key: Key('pay-online'),
                onPressed: null,
                child: Text('الدفع أونلاين (قريبًا)'),
              ),
            ] else if (r.status == RequestStatus.done) ...[
              InfoRow(
                'طريقة الدفع',
                r.paymentMethod == PaymentMethod.cash ? 'كاش' : 'أونلاين',
              ),
              const SizedBox(height: 12),
              _RateButton(requestId: r.id),
              const SizedBox(height: 10),
              OutlinedButton(
                key: const Key('file-complaint'),
                onPressed: () => _complaintSheet(context, state, r.id),
                child: const Text('تقديم شكوى'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _complaintSheet(
    BuildContext context,
    AppState state,
    String requestId,
  ) async {
    final c = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'تقديم شكوى',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('complaint-field'),
              controller: c,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(hintText: 'اكتب شكواك'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                if (c.text.trim().isEmpty) return;
                state.fileComplaint(requestId, c.text.trim());
                Navigator.pop(ctx, true);
              },
              child: const Text('إرسال للإدارة'),
            ),
          ],
        ),
      ),
    );
    c.dispose();
    if (sent == true && context.mounted) {
      showToast(context, 'وصلت الشكوى للإدارة');
    }
  }
}

String _daysText(int days) {
  if (days <= 0) return 'أقل من يوم';
  if (days == 1) return 'يوم واحد';
  if (days == 2) return 'يومين';
  return '$days أيام';
}

/// Button that opens the rating screen, or shows the rating already given.
class _RateButton extends StatelessWidget {
  const _RateButton({required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final given = state.ratingBy(requestId, Role.user);
    if (given != null) {
      return AppCard(
        key: const Key('my-rating'),
        child: Row(
          children: [
            const Text('تقييمك للصنايعي'),
            const Spacer(),
            StarRow(given.stars),
          ],
        ),
      );
    }
    return FilledButton(
      key: const Key('rate-craftsman'),
      onPressed: () => context.push(Routes.rate(requestId)),
      child: const Text('قيّم الصنايعي'),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.canPick});
  final Offer offer;
  final bool canPick;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final c = state.craftsman(offer.craftsmanId);
    final rating = state.craftsmanRating(c.id);
    return AppCard(
      key: Key('offer-card-${offer.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  c.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!canPick) OfferStatusBadge(offer.status),
            ],
          ),
          const SizedBox(height: 4),
          RatingSummary(average: rating.average, count: rating.count),
          const SizedBox(height: 2),
          Text(
            '${c.jobsDone} شغلانة منفّذة',
            style: const TextStyle(fontSize: 13, color: AppColors.gray700),
          ),
          const SizedBox(height: 10),
          Text(
            money(offer.price),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          if (offer.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              offer.note,
              style: const TextStyle(height: 1.5, color: AppColors.gray700),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('chat-${offer.id}'),
                  onPressed: () => context.push(Routes.chat(offer.id)),
                  icon: const Icon(Icons.chat_bubble_outline, size: 20),
                  label: const Text('محادثة'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                  ),
                ),
              ),
              if (canPick) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: Key('pick-${offer.id}'),
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: 'اختيار العرض',
                        body:
                            'هتختار ${c.name} بسعر ${money(offer.price)}؟ باقي العروض هتتقفل.',
                        yes: 'اختيار',
                      );
                      if (ok && context.mounted) state.acceptOffer(offer.id);
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                    ),
                    child: const Text('اختار العرض'),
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
