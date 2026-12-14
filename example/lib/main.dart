import 'dart:math' as math;

import 'package:flutter_fractal/flutter_fractal.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Fractal',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // (color, rainbow). The first entry uses the theme ink.
  static const _palette = <(Color?, bool)>[
    (null, false),
    (Color(0xFF8B5CF6), false),
    (Color(0xFF38BDF8), false),
    (Color(0xFF34D399), false),
    (Color(0xFFF59E0B), false),
    (null, true),
  ];

  double _speed = 1;
  bool _paused = false;
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: RomanticColor.rainbowColorList(20),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            title: const Text('Flutter Fractal'),
          ),
        ),
      ),
      // One gate stops every animation below it: the pause button, reduced
      // motion and the app going to the background all close it.
      body: MotionGate(
        enabled: !_paused,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              const _Label('FractalOrb'),
              _controls(),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final state in FractalOrbState.values)
                    _OrbCard(
                      state: state,
                      color: _palette[_selected].$1,
                      rainbow: _palette[_selected].$2,
                      speed: _speed,
                      paused: _paused,
                    ),
                ],
              ),
              const _Label('ChakraLoadingIndicator'),
              const Center(child: ChakraLoadingIndicator()),
              const _Label('SlinkyLoadingIndicator'),
              const Center(child: SlinkyLoadingIndicator()),
              const _Label('FractalCurve (L-system)'),
              const _CurveGallery(),
              const _Label('FractalPoints (IFS, attractors, phyllotaxis)'),
              const _PointsGallery(),
              const _Label('FractalBlocks (carpet, Vicsek, Cantor)'),
              const _BlocksGallery(),
              const _Label('FractalSetView (Mandelbrot, Julia, Newton)'),
              const _SetGallery(),
              const _Label('TurtleGraphicsPainter studio'),
              const _TurtleStudio(),
              const _Label('TurtleGraphicsPainter'),
              const Center(child: _CustomArt()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls() {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              color: Colors.white,
              icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
              onPressed: () => setState(() => _paused = !_paused),
            ),
            Expanded(
              child: Slider(
                value: _speed,
                min: 0.25,
                max: 3,
                divisions: 11,
                label: '${_speed.toStringAsFixed(2)}x',
                onChanged: (v) => setState(() => _speed = v),
              ),
            ),
            Text(
              '${_speed.toStringAsFixed(2)}x',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(width: 16),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: [
            for (final (i, entry) in _palette.indexed)
              GestureDetector(
                onTap: () => setState(() => _selected = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: _selected == i ? 28 : 24,
                  height: _selected == i ? 28 : 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: entry.$2 ? null : entry.$1 ?? Colors.white,
                    gradient: entry.$2
                        ? SweepGradient(
                            colors: RomanticColor.rainbowColorList(12),
                          )
                        : null,
                    border: Border.all(
                      color: _selected == i ? Colors.white : Colors.white24,
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _OrbCard extends StatelessWidget {
  const _OrbCard({
    required this.state,
    required this.color,
    required this.rainbow,
    required this.speed,
    required this.paused,
  });

  final FractalOrbState state;
  final Color? color;
  final bool rainbow;
  final double speed;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF09090B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF27272A)),
      ),
      child: Column(
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              FractalOrb(
                state: state,
                color: color,
                rainbow: rainbow,
                speed: speed,
                paused: paused,
              ),
              FractalOrb(
                state: state,
                size: 20,
                color: color,
                rainbow: rainbow,
                speed: speed,
                paused: paused,
              ),
            ],
          ),
          Text(
            state.name,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 20),
      ),
    );
  }
}

/// A custom art drawn with [TurtleGraphicsPainter].
class _CustomArt extends StatelessWidget {
  const _CustomArt();

  void _drawing(TurtleGraphicsPainter painter, Canvas canvas, Size size) {
    final colors = RomanticColor.rainbowColorList(36);
    var i = 0;
    painter.moveToPoint(size.center(Offset.zero));
    painter.drawSpiralByRadius(
      alpha: 10,
      radius: 4,
      count: 36,
      deltaRadius: 1.2,
      deltaAlpha: 0.5,
      drawDot: (canvas, size) {
        painter.drawPoint(
          canvas,
          Paint()..color = colors[i++ % colors.length],
          painter.currentPoint,
          3,
        );
      },
      canvas: canvas,
      size: size,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(120),
      painter: TurtleGraphicsPainter(onDrawing: _drawing),
    );
  }
}

class _CurveGallery extends StatefulWidget {
  const _CurveGallery();

  @override
  State<_CurveGallery> createState() => _CurveGalleryState();
}

class _CurveGalleryState extends State<_CurveGallery> {
  static const _presets = <String, (LSystem, int)>{
    'Hilbert': (LSystem.hilbert, 5),
    'Peano': (LSystem.peano, 3),
    'Dragon': (LSystem.dragon, 11),
    'Gosper': (LSystem.gosper, 4),
    'Levy C': (LSystem.levyC, 12),
    'Koch snowflake': (LSystem.kochSnowflake, 4),
    'Sierpinski triangle': (LSystem.sierpinskiTriangle, 6),
    'Sierpinski arrowhead': (LSystem.sierpinskiArrowhead, 6),
    'Plant': (LSystem.plant, 5),
  };

  String _name = 'Hilbert';
  int _iterations = 5;

  @override
  Widget build(BuildContext context) {
    final preset = _presets[_name]!;
    return Column(
      spacing: 12,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final name in _presets.keys)
              ChoiceChip(
                label: Text(name),
                selected: name == _name,
                onSelected: (_) => setState(() {
                  _name = name;
                  _iterations = _presets[name]!.$2;
                }),
              ),
          ],
        ),
        Row(
          children: [
            const SizedBox(width: 16),
            const Text('Iterations', style: TextStyle(color: Colors.white70)),
            Expanded(
              child: Slider(
                value: _iterations.toDouble(),
                min: 1,
                max: (preset.$2 + 1).toDouble(),
                divisions: preset.$2,
                label: '$_iterations',
                onChanged: (v) => setState(() => _iterations = v.round()),
              ),
            ),
            Text('$_iterations', style: const TextStyle(color: Colors.white70)),
            const SizedBox(width: 16),
          ],
        ),
        FractalCurve(
          system: preset.$1,
          iterations: _iterations,
          size: 300,
          rainbow: true,
          color: Colors.white,
        ),
      ],
    );
  }
}

Widget _chips<T>(
  Map<String, T> items,
  String selected,
  void Function(String) onSelected,
) => Wrap(
  alignment: WrapAlignment.center,
  spacing: 8,
  children: [
    for (final name in items.keys)
      ChoiceChip(
        label: Text(name),
        selected: name == selected,
        onSelected: (_) => onSelected(name),
      ),
  ],
);

class _PointsGallery extends StatefulWidget {
  const _PointsGallery();

  @override
  State<_PointsGallery> createState() => _PointsGalleryState();
}

class _PointsGalleryState extends State<_PointsGallery> {
  static final _sources = <String, PointCloud Function()>{
    'Fern': () => Ifs.fern.generate(),
    'Sierpinski': () => Ifs.sierpinskiTriangle.generate(),
    'Carpet (IFS)': () => Ifs.sierpinskiCarpet.generate(),
    'Vicsek (IFS)': () => Ifs.vicsek.generate(),
    'Koch (IFS)': () => Ifs.koch.generate(),
    'Dragon (IFS)': () => Ifs.dragon.generate(),
    'Henon': () => StrangeAttractor.henon.generate(),
    'Clifford': () => StrangeAttractor.clifford.generate(),
    'De Jong': () => StrangeAttractor.deJong.generate(),
    'Ikeda': () => StrangeAttractor.ikeda.generate(),
    'Lorenz': () => StrangeAttractor.lorenz.generate(),
    'Sunflower': () => PointCloud.phyllotaxis(4000),
  };

  String _name = 'Fern';
  late PointCloud _cloud = _sources[_name]!();

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 12,
      children: [
        _chips(_sources, _name, (n) {
          setState(() {
            _name = n;
            _cloud = _sources[n]!();
          });
        }),
        FractalPoints(cloud: _cloud, size: 300, rainbow: true),
      ],
    );
  }
}

class _BlocksGallery extends StatefulWidget {
  const _BlocksGallery();

  @override
  State<_BlocksGallery> createState() => _BlocksGalleryState();
}

class _BlocksGalleryState extends State<_BlocksGallery> {
  static const _kinds = <String, int>{
    'Sierpinski carpet': 4,
    'Vicsek': 5,
    'Cantor set': 7,
  };

  String _name = 'Sierpinski carpet';
  int _level = 3;

  BlockSet get _blocks => switch (_name) {
    'Vicsek' => BlockSet.vicsek(_level),
    'Cantor set' => BlockSet.cantor(_level),
    _ => BlockSet.sierpinskiCarpet(_level),
  };

  @override
  Widget build(BuildContext context) {
    final max = _kinds[_name]!;
    return Column(
      spacing: 12,
      children: [
        _chips(_kinds, _name, (n) {
          setState(() {
            _name = n;
            _level = (_level).clamp(0, _kinds[n]!);
          });
        }),
        Row(
          children: [
            const SizedBox(width: 16),
            const Text('Level', style: TextStyle(color: Colors.white70)),
            Expanded(
              child: Slider(
                value: _level.toDouble(),
                min: 0,
                max: max.toDouble(),
                divisions: max,
                label: '$_level',
                onChanged: (v) => setState(() => _level = v.round()),
              ),
            ),
            Text('$_level', style: const TextStyle(color: Colors.white70)),
            const SizedBox(width: 16),
          ],
        ),
        FractalBlocks(blocks: _blocks, size: 300, rainbow: true),
      ],
    );
  }
}

class _SetGallery extends StatefulWidget {
  const _SetGallery();

  @override
  State<_SetGallery> createState() => _SetGalleryState();
}

class _SetGalleryState extends State<_SetGallery> {
  static const _types = <String, EscapeTimeType>{
    'Mandelbrot': EscapeTimeType.mandelbrot,
    'Julia': EscapeTimeType.julia,
    'Burning Ship': EscapeTimeType.burningShip,
    'Tricorn': EscapeTimeType.tricorn,
    'Newton': EscapeTimeType.newton,
  };

  String _name = 'Mandelbrot';
  double _iterations = 120;
  double _zoom = 1;

  @override
  Widget build(BuildContext context) {
    final fractal = EscapeTimeFractal(
      _types[_name]!,
      maxIterations: _iterations.round(),
    );
    final (cx, cy, width) = fractal.defaultView;
    return Column(
      spacing: 12,
      children: [
        _chips(_types, _name, (n) => setState(() => _name = n)),
        Row(
          children: [
            const SizedBox(width: 16),
            const Text('Iterations', style: TextStyle(color: Colors.white70)),
            Expanded(
              child: Slider(
                value: _iterations,
                min: 20,
                max: 500,
                label: '${_iterations.round()}',
                onChanged: (v) => setState(() => _iterations = v),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
        Row(
          children: [
            const SizedBox(width: 16),
            const Text('Zoom', style: TextStyle(color: Colors.white70)),
            Expanded(
              child: Slider(
                value: _zoom,
                min: 1,
                max: 20,
                label: '${_zoom.toStringAsFixed(1)}x',
                onChanged: (v) => setState(() => _zoom = v),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
        FractalSetView(
          fractal: fractal,
          size: 300,
          centerX: cx,
          centerY: cy,
          viewWidth: width / _zoom,
        ),
      ],
    );
  }
}

/// Four arts built only from the turtle commands: `forward`, `turnLeft`,
/// `turnRight`, `save` and `restore`. Each one reuses a single [Paint].
class _TurtleStudio extends StatefulWidget {
  const _TurtleStudio();

  @override
  State<_TurtleStudio> createState() => _TurtleStudioState();
}

enum _Art { tree, snowflake, star, fern }

class _TurtleStudioState extends State<_TurtleStudio>
    with SingleTickerProviderStateMixin, MotionGateAwareState<_TurtleStudio> {
  static const _names = {
    _Art.tree: 'Swaying tree',
    _Art.snowflake: 'Koch snowflake',
    _Art.star: 'Turning star',
    _Art.fern: 'Fern',
  };
  static const _maxDepth = {
    _Art.tree: 11,
    _Art.snowflake: 5,
    _Art.star: 12,
    _Art.fern: 7,
  };
  static const _defaultDepth = {
    _Art.tree: 9,
    _Art.snowflake: 4,
    _Art.star: 8,
    _Art.fern: 6,
  };

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  final _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  _Art _art = _Art.tree;
  int _depth = 9;
  int _lines = 0;

  int get _lineCount => switch (_art) {
    _Art.tree => math.pow(2, _depth).toInt() - 1,
    _Art.snowflake => 3 * math.pow(4, _depth).toInt(),
    _Art.star => 60 * _depth,
    _Art.fern => (math.pow(3, _depth).toInt() - 1) ~/ 2,
  };

  bool get _animated => _art == _Art.tree || _art == _Art.star;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void onMotionGateChanged(MotionGateState previous, MotionGateState current) {
    _sync();
  }

  void _sync() {
    if (_animated && isMotionActive) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _hue(double t) =>
      HSVColor.fromAHSV(1, (t * 360) % 360, 0.75, 1).toColor();

  void _draw(TurtleGraphicsPainter p, Canvas canvas, Size size) {
    _lines = 0;
    switch (_art) {
      case _Art.tree:
        _tree(p, canvas, size);
      case _Art.snowflake:
        _snowflake(p, canvas, size);
      case _Art.star:
        _star(p, canvas, size);
      case _Art.fern:
        _fern(p, canvas, size);
    }
  }

  void _line(TurtleGraphicsPainter p, Canvas canvas, double length) {
    p.drawLineForward(canvas, _paint, length);
    _lines++;
  }

  // A binary tree. The branch angle sways with time, the color follows depth.
  void _tree(TurtleGraphicsPainter p, Canvas canvas, Size size) {
    final sway = math.sin(_controller.value * 2 * math.pi) * 6;
    void branch(double length, int depth) {
      if (depth == 0) return;
      final t = depth / _depth;
      _paint
        ..strokeWidth = 0.6 + t * 4
        ..color = Color.lerp(
          const Color(0xFF7CFC8A),
          const Color(0xFF8B5A2B),
          t,
        )!;
      _line(p, canvas, length);
      p.save();
      p.turnLeft(24 + sway);
      branch(length * 0.78, depth - 1);
      p.restore();
      p.save();
      p.turnRight(24 - sway);
      branch(length * 0.78, depth - 1);
      p.restore();
    }

    p
      ..moveTo(size.width / 2, size.height - 8)
      ..setAngle(-90);
    branch(size.height * 0.2, _depth);
  }

  // The Koch curve on each side of a triangle, one hue per segment.
  void _snowflake(TurtleGraphicsPainter p, Canvas canvas, Size size) {
    final total = 3 * math.pow(4, _depth);
    _paint.strokeWidth = 1.6;
    void koch(double length, int depth) {
      if (depth == 0) {
        _paint.color = _hue(_lines / total);
        _line(p, canvas, length);
        return;
      }
      koch(length / 3, depth - 1);
      p.turnLeft(60);
      koch(length / 3, depth - 1);
      p.turnRight(120);
      koch(length / 3, depth - 1);
      p.turnLeft(60);
      koch(length / 3, depth - 1);
    }

    final side = size.width * 0.72;
    p
      ..moveTo(size.width * 0.14, size.height * 0.68)
      ..setAngle(0);
    for (var i = 0; i < 3; i++) {
      koch(side, _depth);
      p.turnRight(120);
    }
  }

  // Growing sides and a turn that drifts with time draw a rotating star.
  void _star(TurtleGraphicsPainter p, Canvas canvas, Size size) {
    final count = 60 * _depth;
    final turn = 144 + math.sin(_controller.value * 2 * math.pi) * 3;
    _paint.strokeWidth = 1.2;
    p
      ..moveTo(size.width / 2, size.height / 2)
      ..setAngle(0);
    final step = size.shortestSide / 2 / count * 2.2;
    for (var i = 0; i < count; i++) {
      _paint.color = _hue(i / count);
      _line(p, canvas, step * i);
      p.turnRight(turn);
    }
  }

  // Three branches per frond, bracketed with save and restore.
  void _fern(TurtleGraphicsPainter p, Canvas canvas, Size size) {
    void frond(double length, int depth) {
      if (depth == 0) return;
      final t = depth / _depth;
      _paint
        ..strokeWidth = 0.5 + t * 2
        ..color = Color.lerp(
          const Color(0xFFB6FF6B),
          const Color(0xFF1E8E4E),
          t,
        )!;
      _line(p, canvas, length);
      p.save();
      p.turnLeft(28);
      frond(length * 0.55, depth - 1);
      p.restore();
      p.save();
      p.turnRight(28);
      frond(length * 0.55, depth - 1);
      p.restore();
      frond(length * 0.82, depth - 1);
    }

    p
      ..moveTo(size.width / 2, size.height - 8)
      ..setAngle(-90);
    frond(size.height * 0.2, _depth);
  }

  @override
  Widget build(BuildContext context) {
    final max = _maxDepth[_art]!;
    return Column(
      spacing: 12,
      children: [
        _chips({for (final n in _names.values) n: n}, _names[_art]!, (n) {
          setState(() {
            _art = _names.entries.firstWhere((e) => e.value == n).key;
            _depth = _defaultDepth[_art]!;
            _sync();
          });
        }),
        Row(
          children: [
            const SizedBox(width: 16),
            const Text('Depth', style: TextStyle(color: Colors.white70)),
            Expanded(
              child: Slider(
                value: _depth.toDouble(),
                min: 1,
                max: max.toDouble(),
                divisions: max - 1,
                label: '$_depth',
                onChanged: (v) => setState(() => _depth = v.round()),
              ),
            ),
            Text('$_depth', style: const TextStyle(color: Colors.white70)),
            const SizedBox(width: 16),
          ],
        ),
        RepaintBoundary(
          child: CustomPaint(
            size: const Size.square(320),
            painter: TurtleGraphicsPainter(
              onDrawing: _draw,
              repaint: _animated ? _controller : null,
            ),
          ),
        ),
        Text(
          '$_lineCount lines per frame',
          style: const TextStyle(color: Colors.white54),
        ),
      ],
    );
  }
}
