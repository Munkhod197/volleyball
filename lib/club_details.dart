import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'athletic_schedule.dart';
import 'athletic_theme.dart';

const attendanceStatuses = {
  'present': 'Ирсэн',
  'late': 'Хоцорсон',
  'absent': 'Тасалсан',
  'excused': 'Чөлөөтэй',
};

Future<String?> selectAttendanceStatus(
  BuildContext context,
  Map<String, dynamic> row,
) => showDialog<String>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(row['name'] as String),
    children: [
      for (final status in attendanceStatuses.entries)
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, status.key),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            selected: row['status'] == status.key,
            title: Text(status.value),
            trailing: row['status'] == status.key
                ? const Icon(Icons.check)
                : null,
          ),
        ),
    ],
  ),
);

Future<void> showSessionDetails(
  BuildContext context,
  Map<String, dynamic> session, {
  Future<Map<String, dynamic>> Function(bool register)? changeRegistration,
}) {
  final starts = clubDate(session['starts_at']);
  final ends = clubDate(session['ends_at']);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text('Бэлтгэлийн дэлгэрэнгүй'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _detail(context, 'Байршил', session['location']),
          _detail(context, 'Бүлэг', session['group_name']),
          _detail(context, 'Дасгалжуулагч', session['coach_name']),
          if (starts != null)
            _detail(
              context,
              'Эхлэх',
              '${clubDay(starts)} · ${clubTime(starts)}',
            ),
          if (ends != null)
            _detail(context, 'Дуусах', '${clubDay(ends)} · ${clubTime(ends)}'),
          if (session['registration'] case final Map<String, dynamic> booking)
            if (booking['capacity'] != null && changeRegistration != null)
              _SessionBooking(initial: booking, change: changeRegistration),
          if (session['cancelled_at'] != null)
            ClubStatus('Цуцалсан', tone: Theme.of(context).colorScheme.error),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Хаах'),
        ),
      ],
    ),
  );
}

class _SessionBooking extends StatefulWidget {
  const _SessionBooking({required this.initial, required this.change});

  final Map<String, dynamic> initial;
  final Future<Map<String, dynamic>> Function(bool register) change;

  @override
  State<_SessionBooking> createState() => _SessionBookingState();
}

class _SessionBookingState extends State<_SessionBooking> {
  late var _booking = widget.initial;
  bool _busy = false;
  String? _message;

  Future<void> _change(bool register) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final booking = await widget.change(register);
      if (mounted) {
        setState(() {
          _booking = booking;
          _message = register ? 'Бэлтгэлд бүртгэгдлээ.' : 'Бүртгэл цуцлагдлаа.';
        });
      }
    } on DioException catch (error) {
      final response = error.response?.data;
      final message = response is Map ? response['message'] : null;
      if (mounted) {
        setState(
          () => _message = message is String
              ? message
              : 'Бүртгэлийг шинэчилж чадсангүй. Дахин оролдоно уу.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final registered = _booking['registered'] == true;
    final available = _booking['available'] as int? ?? 0;
    final open = _booking['open'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _detail(context, 'Сул суудал', '$available / ${_booking['capacity']}'),
        if (registered) const ClubStatus('Бүртгэлтэй'),
        if (!open) const Text('Бүртгэл хаалттай'),
        if (open && (registered || available > 0))
          FilledButton(
            onPressed: _busy ? null : () => _change(!registered),
            child: Text(registered ? 'Бүртгэл цуцлах' : 'Бэлтгэлд бүртгүүлэх'),
          ),
        if (_message case final message?)
          Semantics(liveRegion: true, child: Text(message)),
      ],
    );
  }
}

Future<void> showInvoiceDetails(
  BuildContext context,
  Map<String, dynamic> invoice, {
  required Future<Map<String, dynamic>> Function(bool create) load,
}) => showDialog<void>(
  context: context,
  builder: (context) => _InvoiceDialog(invoice: invoice, load: load),
);

class _InvoiceDialog extends StatefulWidget {
  const _InvoiceDialog({required this.invoice, required this.load});

  final Map<String, dynamic> invoice;
  final Future<Map<String, dynamic>> Function(bool create) load;

  @override
  State<_InvoiceDialog> createState() => _InvoiceDialogState();
}

class _InvoiceDialogState extends State<_InvoiceDialog> {
  late var _invoice = widget.invoice;
  bool _busy = false;
  bool _failed = false;
  bool _linkFailed = false;

  Future<void> _load({bool create = false}) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final result = await widget.load(create);
      if (mounted) setState(() => _invoice = result);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final paid = _invoice['status'] == 'paid';
    final qr = _invoice['qr_text'] as String?;
    final paymentUrl = Uri.tryParse(_invoice['payment_url'] as String? ?? '');
    final canOpenBank =
        paymentUrl?.scheme == 'https' &&
        paymentUrl?.host == 's.qpay.mn' &&
        paymentUrl?.userInfo.isEmpty == true &&
        paymentUrl?.hasPort == false;
    final enabled = _invoice['qpay_available'] == true;
    return AlertDialog(
      scrollable: true,
      title: Text('Нэхэмжлэл №${_invoice['id']}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(ClubSpace.lg),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(ClubRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Дүн', style: theme.textTheme.labelMedium),
                Text(
                  clubMoney(_invoice['amount_minor'] as int),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFeatures: AthleticTheme.numbers,
                  ),
                ),
                const SizedBox(height: ClubSpace.md),
                _detail(context, 'Төлөх огноо', _invoice['due_on']),
                Text('Төлөв', style: theme.textTheme.labelMedium),
                const SizedBox(height: ClubSpace.xs),
                ClubStatus(
                  paid ? 'Төлсөн' : 'Төлөгдөөгүй',
                  tone: paid
                      ? (theme.brightness == Brightness.dark
                            ? const Color(0xff87e8ac)
                            : const Color(0xff126c4b))
                      : colors.tertiary,
                ),
              ],
            ),
          ),
          const SizedBox(height: ClubSpace.md),
          if (!paid && qr != null) ...[
            Center(
              child: Semantics(
                image: true,
                label: 'QPay төлбөрийн QR код',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(ClubRadius.lg),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(ClubSpace.sm),
                    child: QrImageView(
                      data: qr,
                      size: 184,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text('Банкны апп-аар QR кодыг уншуулна уу.'),
            if (canOpenBank)
              TextButton.icon(
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Банкны апп нээх'),
                onPressed: () async {
                  try {
                    if (await launchUrl(paymentUrl!)) return;
                  } catch (_) {
                    // The saved QR is still usable when the platform cannot open the link.
                  }
                  if (mounted) setState(() => _linkFailed = true);
                },
              ),
            if (_linkFailed)
              const Text('Холбоос нээгдсэнгүй. QR кодыг уншуулна уу.'),
          ],
          if (!paid && !enabled)
            const Text('QPay төлбөр одоогоор идэвхгүй байна.'),
          if (_failed)
            Text(
              'Төлбөрийн үйлчилгээтэй холбогдож чадсангүй.',
              style: TextStyle(color: colors.error),
            ),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Хаах'),
        ),
        if (!paid && enabled && qr == null)
          FilledButton(
            onPressed: _busy ? null : () => _load(create: true),
            child: const Text('QPay QR авах'),
          ),
        if (!paid && qr != null)
          FilledButton(
            onPressed: _busy ? null : () => _load(),
            child: const Text('Төлөв шалгах'),
          ),
      ],
    );
  }
}

Widget _detail(BuildContext context, String label, Object? value) {
  if (value == null) return const SizedBox.shrink();
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.only(bottom: ClubSpace.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(value.toString(), style: theme.textTheme.bodyLarge),
      ],
    ),
  );
}
