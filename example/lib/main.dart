import 'package:flutter_fractal/flutter_fractal.dart';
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

class HomePage extends StatelessWidget {
  const HomePage({super.key});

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
      body: const SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [
            _Label('ChakraLoadingIndicator'),
            Center(child: ChakraLoadingIndicator()),
            _Label('SlinkyLoadingIndicator'),
            Center(child: SlinkyLoadingIndicator()),
            _Label('TurtleGraphicsPainter'),
            Center(child: _CustomArt()),
          ],
        ),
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
