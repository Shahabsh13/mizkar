import 'package:flutter/material.dart';

/// بوم دست‌نویس سبک برای کروکی و امضا.
///
/// نقاط به‌صورت `[[x1,y1,x2,y2,...], ...]` ذخیره می‌شوند تا در JSON بلوک
/// قابل نگهداری باشند و طرح با همان اندازه در دستگاه‌های مختلف باز شود.
class SketchCanvas extends StatefulWidget {
  const SketchCanvas({
    super.key,
    required this.strokes,
    required this.onChanged,
    this.readOnly = false,
    this.height = 190,
  });

  final List<List<double>> strokes;
  final ValueChanged<List<List<double>>> onChanged;
  final bool readOnly;
  final double height;

  @override
  State<SketchCanvas> createState() => _SketchCanvasState();
}

class _SketchCanvasState extends State<SketchCanvas> {
  late List<List<double>> _strokes;
  List<double>? _current;

  @override
  void initState() {
    super.initState();
    _strokes = widget.strokes
        .map((stroke) => List<double>.from(stroke))
        .toList();
  }

  void _start(Offset point) {
    if (widget.readOnly) return;
    setState(() {
      _current = <double>[point.dx, point.dy];
    });
  }

  void _extend(Offset point) {
    if (widget.readOnly || _current == null) return;
    setState(() {
      _current = <double>[..._current!, point.dx, point.dy];
    });
  }

  void _end() {
    if (widget.readOnly || _current == null) return;
    final stroke = _current!;
    setState(() {
      if (stroke.length >= 4) _strokes.add(stroke);
      _current = null;
    });
    widget.onChanged(_strokes);
  }

  void _clear() {
    setState(() => _strokes = <List<double>>[]);
    widget.onChanged(_strokes);
  }

  @override
  Widget build(BuildContext context) {
    final visible = <List<double>>[
      ..._strokes,
      if (_current != null) _current!,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDEBE5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: GestureDetector(
            onPanStart: (details) => _start(details.localPosition),
            onPanUpdate: (details) => _extend(details.localPosition),
            onPanEnd: (_) => _end(),
            child: CustomPaint(
              painter: _SketchPainter(strokes: visible),
              size: Size.infinite,
            ),
          ),
        ),
        if (!widget.readOnly)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(
                  _strokes.isEmpty ? 'با انگشت بکشید' : '${_strokes.length} خط',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _clear,
                  icon: const Icon(Icons.undo, size: 16),
                  label: const Text('پاک کردن'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SketchPainter extends CustomPainter {
  const _SketchPainter({required this.strokes});

  final List<List<double>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1B1D24)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 4) continue;
      final path = Path()..moveTo(stroke[0], stroke[1]);
      for (var i = 2; i + 1 < stroke.length; i += 2) {
        path.lineTo(stroke[i], stroke[i + 1]);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SketchPainter oldDelegate) => true;
}
