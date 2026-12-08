import 'dart:convert';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PaintDrawScreen extends StatefulWidget {
  final String? initialData;

  const PaintDrawScreen({super.key, this.initialData});

  @override
  State<PaintDrawScreen> createState() => _PaintDrawScreenState();
}

class _PaintDrawScreenState extends State<PaintDrawScreen> {
  final List<DrawingPoint?> _points = [];
  Color _selectedColor = AppColors.primary;
  double _strokeWidth = 4;
  bool _isEraser = false;

  final List<Color> _palette = const [
    Color(0xFF000000),
    Color(0xFF3B82F6),
    Color(0xFFEF4444),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialDrawing();
  }

  void _loadInitialDrawing() {
    final raw = widget.initialData;
    if (raw == null || raw.trim().isEmpty) return;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;

      for (final item in decoded) {
        if (item == null) {
          _points.add(null);
          continue;
        }
        if (item is! Map) continue;

        final map = Map<String, dynamic>.from(item);
        final x = (map['x'] as num?)?.toDouble();
        final y = (map['y'] as num?)?.toDouble();
        if (x == null || y == null) continue;

        final colorValue = (map['color'] as num?)?.toInt() ??
            AppColors.primary.value;
        final width = (map['width'] as num?)?.toDouble() ?? 4;
        _points.add(
          DrawingPoint(
            point: Offset(x, y),
            paint: Paint()
              ..color = Color(colorValue)
              ..isAntiAlias = true
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..style = PaintingStyle.stroke,
          ),
        );
      }
    } catch (_) {
      _points.clear();
    }
  }

  String _encodeDrawing() {
    return jsonEncode(
      _points.map((point) {
        if (point == null) return null;
        return {
          'x': point.point.dx,
          'y': point.point.dy,
          'color': point.paint.color.value,
          'width': point.paint.strokeWidth,
        };
      }).toList(),
    );
  }

  void _saveDrawing() {
    Navigator.pop(context, _encodeDrawing());
  }

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Draw Note'),
        actions: [
          IconButton(
            tooltip: 'Undo last stroke',
            icon: const Icon(Icons.undo),
            onPressed: _points.isEmpty
                ? null
                : () {
              setState(() {
                _points.removeLast();
                if (_points.isNotEmpty && _points.last == null) {
                  _points.removeLast();
                }
              });
            },
          ),
          IconButton(
            tooltip: 'Clear drawing',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(_points.clear),
          ),
          TextButton(onPressed: _saveDrawing, child: const Text('Save')),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: background,
              width: double.infinity,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (details) {
                  setState(() {
                    _points.add(
                      DrawingPoint(
                        point: details.localPosition,
                        paint: _currentPaint(background),
                      ),
                    );
                  });
                },
                onPanUpdate: (details) {
                  setState(() {
                    _points.add(
                      DrawingPoint(
                        point: details.localPosition,
                        paint: _currentPaint(background),
                      ),
                    );
                  });
                },
                onPanEnd: (_) => setState(() => _points.add(null)),
                child: CustomPaint(
                  painter: CanvasPainter(points: _points),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).dividerColor.withOpacity(0.15),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      _buildStrokeBtn('Thin 2px', 2),
                      _buildStrokeBtn('Med 4px', 4),
                      _buildStrokeBtn('Thick 8px', 8),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      ..._palette.map(
                            (color) => GestureDetector(
                          onTap: () => setState(() {
                            _selectedColor = color;
                            _isEraser = false;
                          }),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _selectedColor == color && !_isEraser
                                    ? AppColors.primary
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Eraser',
                        icon: Icon(
                          Icons.auto_fix_high,
                          color: _isEraser
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                        onPressed: () => setState(() => _isEraser = !_isEraser),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveDrawing,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Save Drawing to Note'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Paint _currentPaint(Color background) {
    return Paint()
      ..color = _isEraser ? background : _selectedColor
      ..isAntiAlias = true
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
  }

  Widget _buildStrokeBtn(String label, double width) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: _strokeWidth == width,
      onSelected: (_) => setState(() => _strokeWidth = width),
    );
  }
}

class DrawingPoint {
  final Offset point;
  final Paint paint;

  DrawingPoint({required this.point, required this.paint});
}

class CanvasPainter extends CustomPainter {
  final List<DrawingPoint?> points;

  CanvasPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < points.length - 1; index++) {
      final current = points[index];
      final next = points[index + 1];
      if (current != null && next != null) {
        canvas.drawLine(current.point, next.point, current.paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CanvasPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.points.length != points.length;
}
