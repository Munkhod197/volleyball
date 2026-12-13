import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'athletic_schedule.dart';
import 'athletic_theme.dart';
import 'club_api.dart';

class ClubConversation extends StatefulWidget {
  const ClubConversation({
    required this.api,
    required this.conversationId,
    required this.title,
    required this.userId,
    required this.onUnauthorized,
    super.key,
  });
  final ClubApi api;
  final int conversationId;
  final String title;
  final int userId;
  final VoidCallback onUnauthorized;

  @override
  State<ClubConversation> createState() => _ClubConversationState();
}

class _ClubConversationState extends State<ClubConversation> {
  final _cancel = CancelToken();
  final _input = TextEditingController();
  final _messages = <Map<String, dynamic>>[];
  int _page = 0;
  int _lastPage = 1;
  bool _busy = false;
  String? _error;

  String get _path => '/conversations/${widget.conversationId}/messages';

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  @override
  void dispose() {
    _cancel.cancel();
    _input.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on DioException catch (error) {
      if (!mounted || CancelToken.isCancel(error)) return;
      if (error.response?.statusCode == 401) {
        widget.onUnauthorized();
        Navigator.pop(context);
        return;
      }
      final body = error.response?.data;
      _error = body is Map && body['message'] is String
          ? body['message'] as String
          : 'Сервертэй холбогдож чадсангүй.';
    } catch (_) {
      if (mounted) _error = 'Хүсэлтийг гүйцэтгэж чадсангүй.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load(int page) => _run(() async {
    final result =
        await widget.api.request('GET', _path, _cancel, page: page)
            as Map<String, dynamic>;
    if (!mounted) return;
    final rows = (result['data'] as List).cast<Map<String, dynamic>>();
    if (page == 1) _messages.clear();
    final ids = _messages.map((message) => message['id']).toSet();
    _messages.addAll(rows.where((row) => !ids.contains(row['id'])));
    _page = page;
    _lastPage = result['last_page'] as int;
  });

  Future<void> _send() => _run(() async {
    final body = _input.text.trim();
    if (body.isEmpty) return;
    final message =
        await widget.api.request('POST', _path, _cancel, data: {'body': body})
            as Map<String, dynamic>;
    if (!mounted) return;
    if (_input.text.trim() == body) _input.clear();
    _messages.insert(0, message);
  });

  Future<void> _report(int id) async {
    var comment = '';
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Зурвас мэдээлэх'),
        content: TextField(
          autofocus: true,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Шалтгаан'),
          onChanged: (value) => comment = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () {
              if (comment.trim().isNotEmpty) {
                Navigator.pop(dialogContext, comment.trim());
              }
            },
            child: const Text('Мэдээлэх'),
          ),
        ],
      ),
    );
    if (!mounted || reason == null) return;
    await _run(() async {
      await widget.api.request(
        'POST',
        '$_path/$id/report',
        _cancel,
        data: {'reason': reason},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Зурвасын гомдлыг хүлээн авлаа.')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Зурвас шинэчлэх',
            onPressed: _busy ? null : () => _load(1),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                if (_error != null)
                  Semantics(
                    liveRegion: true,
                    child: ListTile(
                      tileColor: colors.errorContainer,
                      leading: Icon(
                        Icons.error_outline,
                        color: colors.onErrorContainer,
                      ),
                      title: Text(
                        _error!,
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                      trailing: TextButton(
                        onPressed: _busy ? null : () => _load(1),
                        child: const Text('Шинэчлэх'),
                      ),
                    ),
                  ),
                Expanded(
                  child: _messages.isEmpty && _busy
                      ? const Padding(
                          padding: EdgeInsets.all(ClubSpace.lg),
                          child: ClubSkeleton(),
                        )
                      : _messages.isEmpty
                      ? const Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: EdgeInsets.all(ClubSpace.lg),
                            child: ClubEmpty(
                              icon: Icons.chat_bubble_outline,
                              message: 'Одоогоор зурвас алга.',
                            ),
                          ),
                        )
                      : ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.all(ClubSpace.lg),
                          itemCount:
                              _messages.length +
                              (_page < _lastPage && _page > 0 ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == _messages.length) {
                              return Center(
                                child: TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _load(_page + 1),
                                  child: const Text('Өмнөх зурвасууд'),
                                ),
                              );
                            }
                            final message = _messages[index];
                            final own = message['sender_id'] == widget.userId;
                            final date = clubDate(message['created_at']);
                            final older = index + 1 < _messages.length
                                ? _messages[index + 1]
                                : null;
                            final newer = index > 0
                                ? _messages[index - 1]
                                : null;
                            final olderDate = clubDate(older?['created_at']);
                            final grouped =
                                older?['sender_id'] == message['sender_id'] &&
                                DateUtils.isSameDay(date, olderDate);
                            final continued =
                                newer?['sender_id'] == message['sender_id'] &&
                                DateUtils.isSameDay(
                                  date,
                                  clubDate(newer?['created_at']),
                                );
                            return Column(
                              children: [
                                if (date != null &&
                                    !DateUtils.isSameDay(date, olderDate))
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: ClubSpace.md,
                                    ),
                                    child: ClubStatus(
                                      clubDay(date),
                                      tone: colors.onSurfaceVariant,
                                    ),
                                  ),
                                Align(
                                  alignment: own
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      maxWidth: 480,
                                    ),
                                    margin: EdgeInsets.only(
                                      left: own ? ClubSpace.xl : 0,
                                      right: own ? 0 : ClubSpace.xl,
                                      bottom: continued
                                          ? ClubSpace.xs
                                          : ClubSpace.md,
                                    ),
                                    padding: const EdgeInsets.fromLTRB(
                                      ClubSpace.md,
                                      ClubSpace.sm,
                                      ClubSpace.sm,
                                      ClubSpace.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: own
                                          ? colors.primaryContainer
                                          : colors.surface,
                                      border: Border.all(
                                        color: colors.outlineVariant,
                                      ),
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(
                                          ClubRadius.lg,
                                        ),
                                        topRight: const Radius.circular(
                                          ClubRadius.lg,
                                        ),
                                        bottomLeft: Radius.circular(
                                          own || continued
                                              ? ClubRadius.lg
                                              : ClubRadius.sm,
                                        ),
                                        bottomRight: Radius.circular(
                                          !own || continued
                                              ? ClubRadius.lg
                                              : ClubRadius.sm,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (!own &&
                                            !grouped &&
                                            message['sender_name'] is String)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 3,
                                            ),
                                            child: Text(
                                              message['sender_name'] as String,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelMedium
                                                  ?.copyWith(
                                                    color:
                                                        colors.onSurfaceVariant,
                                                  ),
                                            ),
                                          ),
                                        Text(message['body'] as String),
                                        if (date != null || !own)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (date != null)
                                                Flexible(
                                                  child: Text(
                                                    '${clubDay(date)} · ${clubTime(date)}',
                                                    style: TextStyle(
                                                      color: colors
                                                          .onSurfaceVariant,
                                                      fontSize: 11,
                                                      fontFeatures:
                                                          AthleticTheme.numbers,
                                                    ),
                                                  ),
                                                ),
                                              if (!own)
                                                IconButton(
                                                  tooltip: 'Зурвас мэдээлэх',
                                                  onPressed: _busy
                                                      ? null
                                                      : () => _report(
                                                          message['id'] as int,
                                                        ),
                                                  icon: const Icon(
                                                    Icons.flag_outlined,
                                                    size: 16,
                                                  ),
                                                ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ClubSpace.lg,
                      ClubSpace.md,
                      ClubSpace.lg,
                      ClubSpace.sm,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 2000,
                            decoration: const InputDecoration(
                              labelText: 'Зурвас бичих',
                            ),
                          ),
                        ),
                        const SizedBox(width: ClubSpace.sm),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _input,
                          builder: (context, value, _) => IconButton.filled(
                            tooltip: 'Илгээх',
                            onPressed: _busy || value.text.trim().isEmpty
                                ? null
                                : _send,
                            icon: const Icon(Icons.send_outlined),
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(ClubSpace.touch),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
