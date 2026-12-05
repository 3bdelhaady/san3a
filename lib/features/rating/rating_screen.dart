import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';

/// Rate the other side of a finished job: 1 to 5 stars and an optional short
/// comment. The customer rates the craftsman, the craftsman rates the
/// customer. Each side rates once; after that the screen shows the rating.
class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key, required this.requestId});
  final String requestId;

  static const maxComment = 140;

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  final _comment = TextEditingController();
  int _stars = 0;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit(AppState state) {
    if (_stars == 0) {
      setState(() => _error = 'اختار عدد النجوم من 1 إلى 5');
      return;
    }
    // Leave first, then save: saving refreshes the router and would
    // otherwise drop the pending pop.
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    router.pop();
    if (state.rate(widget.requestId, _stars, _comment.text)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('شكرًا على تقييمك')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final role = state.role;
    // Signed out while this screen was open: the router is leaving it.
    if (role == null) return const Scaffold();
    final req = state.request(widget.requestId);
    final accepted = state.offer(req.acceptedOfferId!);
    final aboutName = role == Role.user
        ? state.craftsman(accepted.craftsmanId).name
        : req.userName;
    final existing = state.ratingBy(req.id, role);

    return Scaffold(
      appBar: AppBar(title: const Text('التقييم')),
      body: PageBody(
        children: [
          const SizedBox(height: 16),
          Text(
            role == Role.user ? 'قيّم الصنايعي' : 'قيّم العميل',
            style: const TextStyle(fontSize: 14, color: AppColors.gray700),
          ),
          const SizedBox(height: 4),
          Text(
            aboutName,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            '${state.specialtyName(req.specialtyId)} · ${state.areaName(req.areaId)}',
            style: const TextStyle(color: AppColors.gray700),
          ),
          const SizedBox(height: 28),
          if (existing != null) ...[
            const InfoNote('سبق وقيّمت الشغلانة دي.'),
            const SizedBox(height: 16),
            Center(child: StarRow(existing.stars, size: 40)),
            if (existing.comment.isNotEmpty) ...[
              const SizedBox(height: 16),
              AppCard(child: Text(existing.comment)),
            ],
          ] else ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      key: Key('star-$i'),
                      iconSize: 44,
                      tooltip: '$i',
                      onPressed: () => setState(() {
                        _stars = i;
                        _error = null;
                      }),
                      icon: Icon(i <= _stars ? Icons.star : Icons.star_border),
                    ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Center(
                  child: Text(
                    _error!,
                    key: const Key('rating-error'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('rating-comment'),
              controller: _comment,
              maxLength: RatingScreen.maxComment,
              minLines: 3,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'تعليق قصير (اختياري)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('rating-submit'),
              onPressed: () => _submit(state),
              child: const Text('إرسال التقييم'),
            ),
          ],
        ],
      ),
    );
  }
}
