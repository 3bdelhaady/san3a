import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';

/// Chat tab: threads with at least one message.
class ChatsListScreen extends StatelessWidget {
  const ChatsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final threads = state.myThreads;
    return Scaffold(
      appBar: AppBar(title: const Text('المحادثات')),
      body: threads.isEmpty
          ? const EmptyState(
              icon: Icons.chat_bubble_outline,
              text: 'مفيش محادثات لسه.\nتقدر تبدأ محادثة من أي عرض.',
            )
          : ListView.separated(
              itemCount: threads.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) {
                final o = threads[i];
                final last = state.thread(o.id).last;
                final req = state.request(o.requestId);
                final title = state.role == Role.craftsman
                    ? req.userName
                    : state.craftsman(o.craftsmanId).name;
                // A plain row instead of ListTile: it keeps working when the
                // text is large and the name is long.
                return InkWell(
                  key: Key('thread-${o.id}'),
                  onTap: () => context.push(Routes.chat(o.id)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppColors.black,
                          foregroundColor: AppColors.white,
                          child: Icon(Icons.person_outline),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${state.specialtyName(req.specialtyId)} · ${last.text}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.gray700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                timeAgo(last.sentAt),
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.gray500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// Chat shell for one offer: messages and an input. Text only for now.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.offerId});
  final String offerId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send(AppState state) {
    final t = _controller.text.trim();
    if (t.isEmpty) return;
    state.sendMessage(widget.offerId, t);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final offer = state.offer(widget.offerId);
    final req = state.request(offer.requestId);
    final isCraftsman = state.role == Role.craftsman;
    final title = isCraftsman
        ? req.userName
        : state.craftsman(offer.craftsmanId).name;
    final msgs = state.thread(offer.id);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              '${state.specialtyName(req.specialtyId)} · ${money(offer.price)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.gray700,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: msgs.isEmpty
                ? const EmptyState(
                    icon: Icons.chat_bubble_outline,
                    text: 'ابدأ المحادثة واتفق على التفاصيل.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    reverse: true,
                    itemCount: msgs.length,
                    itemBuilder: (context, i) {
                      final m = msgs[msgs.length - 1 - i];
                      final mine = m.fromRole == state.role;
                      return _Bubble(message: m, mine: mine);
                    },
                  ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.gray300)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chat-input'),
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(state),
                      decoration: const InputDecoration(
                        hintText: 'اكتب رسالة',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('chat-send'),
                    onPressed: () => _send(state),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.black,
                      foregroundColor: AppColors.white,
                      fixedSize: const Size(48, 48),
                    ),
                    // The send icon mirrors itself in RTL.
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});
  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      // `start` is the right side in RTL: own messages on the start side.
      alignment: mine
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: mine ? AppColors.black : AppColors.gray100,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: mine ? AppColors.white : AppColors.black,
                height: 1.5,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              timeAgo(message.sentAt),
              style: TextStyle(
                fontSize: 11,
                color: mine ? AppColors.gray300 : AppColors.gray500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
