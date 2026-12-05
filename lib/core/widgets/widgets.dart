import 'package:material_ui/material_ui.dart';

import '../../data/ledger.dart';
import '../../data/models.dart';
import '../strings.dart';
import '../theme/app_colors.dart';

/// Text badge used for every status. Status is never shown with colour.
enum BadgeStyle {
  /// Black background, white text. For the state that needs attention.
  solid,

  /// White background, black border. Neutral state.
  outline,

  /// Gray text, gray border. Finished or inactive state.
  muted,
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.style = BadgeStyle.outline});

  final String label;
  final BadgeStyle style;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Color border;
    switch (style) {
      case BadgeStyle.solid:
        bg = AppColors.black;
        fg = AppColors.white;
        border = AppColors.black;
      case BadgeStyle.outline:
        bg = AppColors.white;
        fg = AppColors.black;
        border = AppColors.black;
      case BadgeStyle.muted:
        bg = AppColors.white;
        fg = AppColors.gray500;
        border = AppColors.gray300;
    }
    // A cap on the width: at a large text scale the label wraps inside the
    // badge instead of pushing the row past the card edge.
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
      ),
    );
  }
}

class RequestStatusBadge extends StatelessWidget {
  const RequestStatusBadge(this.status, {super.key});
  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case RequestStatus.open:
        return const StatusBadge(S.statusOpen, style: BadgeStyle.solid);
      case RequestStatus.inProgress:
        return const StatusBadge(S.statusInProgress);
      case RequestStatus.done:
        return const StatusBadge(S.statusDone, style: BadgeStyle.muted);
      case RequestStatus.cancelled:
        return const StatusBadge(S.statusCancelled, style: BadgeStyle.muted);
      case RequestStatus.expired:
        return const StatusBadge(S.statusExpired);
    }
  }
}

class OfferStatusBadge extends StatelessWidget {
  const OfferStatusBadge(this.status, {super.key});
  final OfferStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case OfferStatus.pending:
        return const StatusBadge(S.offerPending);
      case OfferStatus.accepted:
        return const StatusBadge(S.offerAccepted, style: BadgeStyle.solid);
      case OfferStatus.rejected:
        return const StatusBadge(S.offerRejected, style: BadgeStyle.muted);
      case OfferStatus.withdrawn:
        return const StatusBadge(S.offerWithdrawn, style: BadgeStyle.muted);
    }
  }
}

class CraftsmanStatusBadge extends StatelessWidget {
  const CraftsmanStatusBadge(this.status, {super.key});
  final CraftsmanStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case CraftsmanStatus.pending:
        return const StatusBadge(S.craftsmanPending, style: BadgeStyle.solid);
      case CraftsmanStatus.approved:
        return const StatusBadge(S.craftsmanApproved);
      case CraftsmanStatus.rejected:
        return const StatusBadge(S.craftsmanRejected);
      case CraftsmanStatus.suspended:
        return const StatusBadge(S.craftsmanSuspended, style: BadgeStyle.muted);
    }
  }
}

/// Flat bordered container. The only card style in the app.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.filled = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Inverted card (black with white text) for the one number that matters.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: padding,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: filled ? AppColors.white : AppColors.black),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
    return Material(
      color: filled ? AppColors.black : AppColors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: filled ? AppColors.black : AppColors.gray300),
      ),
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: box.maxHeight.isFinite ? box.maxHeight : 0,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 44, color: AppColors.gray500),
                  const SizedBox(height: 12),
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.gray700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gray note box for explanations and mock-mode hints.
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.gray700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Label and value on one row.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.gray700, fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

String money(double v) => '${formatMoney(v)} ${S.currency}';

String timeAgo(DateTime t, [DateTime? now]) {
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inMinutes < 60) return 'منذ ${d.inMinutes} دقيقة';
  if (d.inHours < 24) return 'منذ ${d.inHours} ساعة';
  return 'منذ ${d.inDays} يوم';
}

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Simple yes/no dialog. Returns true when confirmed.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  String yes = S.confirm,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text(S.cancel),
        ),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
      ],
    ),
  );
  return r ?? false;
}

/// Padded scrollable page body shared by most screens.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.bottomPadding = 24});
  final List<Widget> children;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
      children: children,
    );
  }
}

/// Horizontal single-choice chips (filters).
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  /// Label by value. A null key means "all".
  final Map<T?, String> options;
  final T? value;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final e in options.entries)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(e.value),
                selected: value == e.key,
                labelStyle: TextStyle(
                  fontFamily: 'Cairo',
                  color: value == e.key ? AppColors.white : AppColors.black,
                ),
                onSelected: (_) => onChanged(e.key),
              ),
            ),
        ],
      ),
    );
  }
}

/// Star row, read only. Black stars for the value, outlined for the rest.
class StarRow extends StatelessWidget {
  const StarRow(this.stars, {super.key, this.size = 18});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(i <= stars ? Icons.star : Icons.star_border, size: size),
      ],
    );
  }
}

/// Short rating summary: one star, average and count.
class RatingSummary extends StatelessWidget {
  const RatingSummary({super.key, required this.average, required this.count});
  final double average;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 0) {
      return const Text(
        'جديد · بدون تقييم',
        style: TextStyle(fontSize: 13, color: AppColors.gray700),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star, size: 16),
        const SizedBox(width: 3),
        Text(
          average.toStringAsFixed(1),
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            '($count تقييم)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.gray700),
          ),
        ),
      ],
    );
  }
}

/// A number above a label. The card is as tall as its content, so it holds at
/// any text scale. A long number shrinks to the card width instead of
/// wrapping, and a long label wraps.
class StatTile extends StatelessWidget {
  const StatTile(this.value, this.label, {super.key, this.onTap});
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.gray700),
          ),
        ],
      ),
    );
  }
}

/// Stat tiles in rows of two. Both tiles of a row get the height of the taller
/// one.
class StatGrid extends StatelessWidget {
  const StatGrid(this.tiles, {super.key});
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 10));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}
