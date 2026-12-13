import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'athletic_theme.dart';

class AttendanceScanner extends StatefulWidget {
  const AttendanceScanner({super.key});

  static const history = 'attendance-history';
  static const manual = 'attendance-manual';
  static bool get supported =>
      kIsWeb ||
      const [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      ].contains(defaultTargetPlatform);

  @override
  State<AttendanceScanner> createState() => _AttendanceScannerState();
}

class _AttendanceScannerState extends State<AttendanceScanner> {
  final _camera = MobileScannerController(formats: [BarcodeFormat.qrCode]);
  bool _completed = false;
  bool _invalid = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _detected(BarcodeCapture capture) {
    if (_completed || !mounted) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && RegExp(r'^[a-f0-9]{64}$').hasMatch(value)) {
        _completed = true;
        Navigator.pop(context, value);
        return;
      }
    }
    if (!_invalid) setState(() => _invalid = true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AthleticTheme.courtNavy,
    appBar: AppBar(
      backgroundColor: AthleticTheme.courtNavy,
      title: const Text('Ирцийн QR уншуулах'),
      actions: [
        ValueListenableBuilder<MobileScannerState>(
          valueListenable: _camera,
          builder: (context, state, _) => IconButton(
            tooltip: 'Гар чийдэн',
            onPressed:
                state.isRunning && state.torchState != TorchState.unavailable
                ? _camera.toggleTorch
                : null,
            icon: Icon(
              state.torchState == TorchState.on
                  ? Icons.flash_on_outlined
                  : Icons.flash_off_outlined,
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              ClubSpace.lg,
              ClubSpace.lg,
              ClubSpace.lg,
              ClubSpace.xl,
            ),
            children: [
              Text(
                'Дасгалжуулагчийн QR кодыг хүрээнд тааруулна уу.',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: ClubSpace.md),
              Card(
                clipBehavior: Clip.antiAlias,
                color: AthleticTheme.navy,
                child: AspectRatio(
                  aspectRatio: .91,
                  child: MobileScanner(
                    controller: _camera,
                    onDetect: _detected,
                    placeholderBuilder: (_) => const Center(
                      child: CircularProgressIndicator(
                        color: AthleticTheme.ice,
                        semanticsLabel: 'Камер ачаалж байна',
                      ),
                    ),
                    errorBuilder: (_, _) => const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'Камер нээгдсэнгүй. Камераа шалгах эсвэл гараар код оруулна уу.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                    overlayBuilder: (context, bounds) =>
                        _ScannerOverlay(invalid: _invalid),
                  ),
                ),
              ),
              if (_invalid) ...[
                const SizedBox(height: ClubSpace.sm),
                Semantics(
                  liveRegion: true,
                  child: ClubEmpty(
                    icon: Icons.error_outline,
                    message: 'Энэ нь ирцийн QR код биш байна.',
                  ),
                ),
              ],
              const SizedBox(height: 14),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xff859ab1)),
                ),
                onPressed: () =>
                    Navigator.pop(context, AttendanceScanner.manual),
                label: const Text('Код оруулах'),
                icon: const Icon(Icons.keyboard_outlined),
              ),
              const SizedBox(height: ClubSpace.sm),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  trailing: const Icon(Icons.chevron_right),
                  title: const Text('Ирцийн түүх'),
                  onTap: () =>
                      Navigator.pop(context, AttendanceScanner.history),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ScannerOverlay extends StatefulWidget {
  const _ScannerOverlay({required this.invalid});

  final bool invalid;

  @override
  State<_ScannerOverlay> createState() => _ScannerOverlayState();
}

class _ScannerOverlayState extends State<_ScannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanLine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _scanLine.stop();
      _scanLine.value = .5;
    } else if (!_scanLine.isAnimating) {
      _scanLine.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _scanLine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox.expand(
      child: CustomPaint(painter: _ScannerShade(_scanLine, widget.invalid)),
    ),
  );
}

class _ScannerShade extends CustomPainter {
  _ScannerShade(this.line, this.invalid) : super(repaint: line);

  final Animation<double> line;
  final bool invalid;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = (size.shortestSide * .64).clamp(0.0, 242.0);
    final frame = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: edge,
      height: edge,
    );
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(
        RRect.fromRectAndRadius(frame, const Radius.circular(ClubRadius.md)),
      );
    canvas.drawPath(shade, Paint()..color = const Color(0xb0081527));
    canvas.save();
    canvas.translate(frame.left, frame.top);
    ScanFramePainter(
      color: invalid ? const Color(0xffffb2bb) : const Color(0xff82ddff),
    ).paint(canvas, frame.size);
    if (edge > ClubSpace.xxl) {
      final y = ClubSpace.lg + line.value * (edge - ClubSpace.xxl);
      canvas.drawLine(
        Offset(ClubSpace.md, y),
        Offset(edge - ClubSpace.md, y),
        Paint()
          ..color = AthleticTheme.ice
          ..strokeWidth = 2,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScannerShade oldDelegate) =>
      oldDelegate.line != line || oldDelegate.invalid != invalid;
}

class ScanFramePainter extends CustomPainter {
  const ScanFramePainter({this.color = Colors.white});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final edge = size.shortestSide;
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1.0, 1.0),
      (edge, 0.0, -1.0, 1.0),
      (0.0, edge, 1.0, -1.0),
      (edge, edge, -1.0, -1.0),
    ]) {
      final path = Path()
        ..moveTo(x, y + dy * 25)
        ..lineTo(x, y + dy * 9)
        ..quadraticBezierTo(x, y, x + dx * 9, y)
        ..lineTo(x + dx * 25, y);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(ScanFramePainter oldDelegate) =>
      color != oldDelegate.color;
}

Future<void> showAttendanceQr(BuildContext context, String code) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Ирцийн QR код'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(data: code, size: 200, backgroundColor: Colors.white),
            const SizedBox(height: ClubSpace.sm),
            const Text('Код дээд тал нь 60 секунд хүчинтэй.'),
            const SizedBox(height: ClubSpace.xs),
            SelectableText(code),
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
