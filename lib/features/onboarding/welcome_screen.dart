import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/mascot/rio_mascot.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/chunky_button.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../viewmodels/explorer_view_model.dart';
import '../../viewmodels/content_view_model.dart';

/// Pantalla "Carga y bienvenida".
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _sky = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  /// Pulso del botón "Entrar": late suave cada pocos segundos.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  final _mascot = GlobalKey<RioMascotState>();
  Timer? _rotation;
  int _fact = 0;
  bool _talking = false;

  /// Tiempo de lectura una vez que la gotita terminó de "decir" el dato.
  static const _readTime = Duration(seconds: 6);

  static const _moods = [
    MascotMood.happy,
    MascotMood.wow,
    MascotMood.thinking,
    MascotMood.cheer,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _sky.stop();
      _pulse
        ..stop()
        ..value = 0;
    } else {
      if (!_sky.isAnimating) _sky.repeat();
      if (!_pulse.isAnimating) _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _rotation?.cancel();
    _sky.dispose();
    _pulse.dispose();
    super.dispose();
  }

  /// La gotita terminó de escribir el dato: se calla y, tras dar tiempo para
  /// leerlo, pasa sola al siguiente.
  void _onFactTyped(int fact) {
    // Ignora a la frase saliente si terminó de escribirse durante el cambio.
    if (!mounted || fact != _fact) return;
    setState(() => _talking = false);
    _rotation?.cancel();
    _rotation = Timer(_readTime, () => _nextFact(auto: true));
  }

  void _onFactStarted(int fact) {
    if (mounted && fact == _fact && !_talking) setState(() => _talking = true);
  }

  /// Pasa al siguiente dato (solo o al tocar la burbuja); la gota salta.
  void _nextFact({bool auto = false}) {
    if (!mounted) return;
    _rotation?.cancel();
    final total = ref.read(catalogProvider).welcomeFacts.length;
    if (total < 2) return;
    setState(() => _fact = (_fact + 1) % total);
    _mascot.currentState?.hop(strength: auto ? 4 : 7);
  }

  void _enter() {
    final hasProfile = ref.read(explorerStateProvider).profile != null;
    if (hasProfile) {
      ref.read(explorerProvider.notifier).markActiveToday();
      context.go(Routes.home);
    } else {
      context.push(Routes.create);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final name = ref.watch(
      explorerStateProvider.select((s) => s.profile?.name),
    );
    final facts = ref.watch(catalogProvider).welcomeFacts;
    final index = _fact % facts.length;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // De noche (modo oscuro) el cielo de Loja también oscurece.
            colors: AppColors.dark
                ? const [Color(0xFF0A1626), Color(0xFF123150)]
                : const [Color(0xFFE3F2FD), Color(0xFFC6E4FB)],
          ),
        ),
        child: Stack(
          children: [
            // Burbujas (o luciérnagas de noche) que suben por el fondo.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _sky,
                  builder: (context, _) =>
                      CustomPaint(painter: _BubblesPainter(_sky.value)),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: AnimatedBuilder(
                animation: _sky,
                builder: (context, _) =>
                    CustomPaint(painter: _SkyPainter(_sky.value)),
              ),
            ),
            // El río corre al pie de la pantalla, detrás del botón.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 190,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _sky,
                  builder: (context, _) =>
                      CustomPaint(painter: _RiverPainter(_sky.value)),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 48),
                    const EntranceFade(child: _Logo()),
                    const SizedBox(height: 10),
                    EntranceFade(
                      index: 1,
                      child: Text(
                        '¡Explora, juega y descubre los ríos de Loja!',
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    EntranceFade(index: 2, child: _Greeting(name: name)),
                    const Spacer(flex: 3),
                    EntranceFade(
                      index: 3,
                      child: _FactBubble(
                        text: facts[index],
                        index: index,
                        total: facts.length,
                        onTap: _nextFact,
                        onStarted: () => _onFactStarted(index),
                        onTyped: () => _onFactTyped(index),
                      ),
                    ),
                    const SizedBox(height: 14),
                    EntranceFade(
                      index: 4,
                      offset: 30,
                      child: SizedBox(
                        height: 170,
                        child: Center(
                          child: RioMascot(
                            key: _mascot,
                            size: 140,
                            mood: _moods[index % _moods.length],
                            talking: _talking,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 4),
                    EntranceFade(
                      index: 6,
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (context, child) => Transform.scale(
                          scale: 1 + 0.045 * _beat(_pulse.value),
                          child: child,
                        ),
                        child: ChunkyButton(
                          label: '¡Entrar a la Aventura!',
                          tone: ChunkyTone.green,
                          leading: Icons.explore_rounded,
                          trailing: Icons.rocket_launch_outlined,
                          height: 60,
                          onPressed: _enter,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dos latidos rápidos al inicio del ciclo y luego reposo.
  static double _beat(double v) {
    double bump(double start) {
      final x = (v - start) / 0.12;
      return x <= 0 || x >= 1 ? 0 : math.sin(x * math.pi);
    }

    return bump(0) + bump(0.16) * 0.6;
  }
}

/// Saludo según la hora del día (con el nombre si ya hay perfil).
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final (saludo, icon, color) = switch (hour) {
      >= 5 && < 12 => (
        'Buenos días',
        Icons.wb_sunny_rounded,
        const Color(0xFFFFB300),
      ),
      >= 12 && < 19 => (
        'Buenas tardes',
        Icons.wb_twilight_rounded,
        const Color(0xFFFF7043),
      ),
      _ => ('Buenas noches', Icons.nightlight_round, const Color(0xFF7E57C2)),
    };
    final who = name ?? 'explorador';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B3B66),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '¡$saludo, $who!',
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.teal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatefulWidget {
  const _Logo();

  @override
  State<_Logo> createState() => _LogoState();
}

class _LogoState extends State<_Logo> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AppMotion.reduced(context) && !_spin.isAnimating) _spin.repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: 'Quicksand',
      fontSize: 56,
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
      height: 1,
    );
    return Semantics(
      header: true,
      label: 'RÍOVA',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                style: style,
                children: [
                  TextSpan(
                    text: 'RÍ',
                    style: TextStyle(color: AppColors.teal),
                  ),
                  TextSpan(
                    text: 'O',
                    style: TextStyle(color: AppColors.cyan),
                  ),
                  TextSpan(
                    text: 'VA',
                    style: TextStyle(color: AppColors.teal),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: -30,
            top: -16,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.green,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.green.withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: RotationTransition(
                turns: _spin,
                child: Icon(
                  AppColors.dark
                      ? Icons.nightlight_round
                      : Icons.wb_sunny_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactBubble extends StatelessWidget {
  const _FactBubble({
    required this.text,
    required this.index,
    required this.total,
    required this.onTap,
    required this.onStarted,
    required this.onTyped,
  });

  final String text;
  final int index;
  final int total;
  final VoidCallback onTap;
  final VoidCallback onStarted;
  final VoidCallback onTyped;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final bg = AppColors.surface.withValues(alpha: 0.92);
    return Pressable(
      semanticLabel: 'Dato curioso ${index + 1} de $total. Toca para ver otro.',
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x100B3B66),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                // Primero se va la frase anterior y luego entra la nueva;
                // la nueva se "escribe" letra por letra.
                SequentialSwap(
                  child: _Typewriter(
                    key: ValueKey(text),
                    text: text,
                    onStarted: onStarted,
                    onDone: onTyped,
                    style: t.bodyLarge?.copyWith(
                      color: AppColors.inkSoft,
                      height: 1.4,
                    ),
                  ),
                ),
                if (total > 1) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < total; i++)
                        AnimatedContainer(
                          duration: AppMotion.of(
                            context,
                            const Duration(milliseconds: 280),
                          ),
                          curve: AppMotion.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == index ? 20 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == index
                                ? AppColors.cyan
                                : AppColors.inkSoft.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      const SizedBox(width: 10),
                      Icon(
                        Icons.touch_app_rounded,
                        size: 18,
                        color: AppColors.inkSoft.withValues(alpha: 0.6),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          // Colita de la burbuja
          Transform.translate(
            offset: const Offset(0, -6),
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(width: 18, height: 18, color: bg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Muestra [text] letra por letra, como un diálogo de videojuego. El texto
/// que falta se dibuja transparente para que la burbuja no cambie de alto
/// mientras se escribe. Con "Quitar animaciones" aparece completo.
class _Typewriter extends StatefulWidget {
  const _Typewriter({
    super.key,
    required this.text,
    required this.onStarted,
    required this.onDone,
    this.style,
  });

  final String text;
  final VoidCallback onStarted;
  final VoidCallback onDone;
  final TextStyle? style;

  @override
  State<_Typewriter> createState() => _TypewriterState();
}

class _TypewriterState extends State<_Typewriter> {
  static const _perChar = Duration(milliseconds: 38);

  // Por grafemas: así un emoji no se corta a la mitad.
  late final List<String> _chars = widget.text.characters.toList();
  Timer? _timer;
  int _shown = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _shown = _chars.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDone();
      });
      return;
    }
    // Espera a que la frase anterior termine de salir.
    _timer = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      widget.onStarted();
      _timer = Timer.periodic(_perChar, (timer) {
        if (!mounted) return timer.cancel();
        setState(() => _shown++);
        if (_shown >= _chars.length) {
          timer.cancel();
          widget.onDone();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            style: style,
            children: [
              TextSpan(text: _chars.take(_shown).join()),
              TextSpan(
                text: _chars.skip(_shown).join(),
                style: const TextStyle(color: Colors.transparent),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Río que corre al pie de la pantalla: orilla verde, olas, una hoja que
/// flota y un pez que salta de vez en cuando.
class _RiverPainter extends CustomPainter {
  _RiverPainter(this.t);

  /// Fase del ciclo de 40 s (0–1). Las frecuencias son enteras para que el
  /// ciclo empalme sin saltos.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final night = AppColors.dark;
    const tau = math.pi * 2;

    // Orilla de pasto con lomitas.
    final bank = Path()..moveTo(0, h);
    for (var x = 0.0; x <= w; x += 6) {
      bank.lineTo(x, h * 0.12 + math.sin(x / w * tau * 2 + 0.6) * 7);
    }
    bank
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bank,
      Paint()
        ..color = night ? const Color(0xFF1F4D3A) : const Color(0xFF8BD17C),
    );

    // Capas de agua: cada una más oscura y con su propio vaivén.
    Path wave(double base, double amp, int k, int speed, double shift) {
      final p = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += 4) {
        p.lineTo(
          x,
          base + math.sin(x / w * tau * k + t * tau * speed + shift) * amp,
        );
      }
      return p
        ..lineTo(w, h)
        ..close();
    }

    final layers = night
        ? const [Color(0xFF235B85), Color(0xFF1B4A6E), Color(0xFF133A59)]
        : const [Color(0xFF7FD6F5), Color(0xFF3FB8E8), Color(0xFF1E9AD0)];
    final back = wave(h * 0.3, 5, 3, 16, 0);
    canvas.drawPath(back, Paint()..color = layers[0]);

    // Hoja que viaja río abajo sobre la primera ola.
    final lx = ((t * 5) % 1) * (w + 60) - 30;
    final ly = h * 0.3 + math.sin(lx / w * tau * 3 + t * tau * 16) * 5 - 3;
    canvas.save();
    canvas.translate(lx, ly);
    canvas.rotate(math.sin(t * tau * 20) * 0.25);
    canvas.drawPath(
      Path()
        ..moveTo(-9, 0)
        ..quadraticBezierTo(0, -8, 9, 0)
        ..quadraticBezierTo(0, 6, -9, 0)
        ..close(),
      Paint()..color = AppColors.green,
    );
    canvas.restore();

    // Pez que salta: 4 saltos por ciclo, cada uno ocupa un tramo corto.
    final jumpPhase = (t * 4) % 1;
    if (jumpPhase < 0.18) {
      final p = jumpPhase / 0.18;
      final jumpIndex = (t * 4).floor() % 4;
      final startX = w * const [0.2, 0.62, 0.38, 0.78][jumpIndex];
      final fx = startX + p * 70;
      final fy = h * 0.46 - math.sin(p * math.pi) * 46;
      canvas.save();
      canvas.translate(fx, fy);
      canvas.rotate(-math.cos(p * math.pi) * 0.9);
      final fish = Paint()
        ..color = night ? const Color(0xFFFFA77A) : const Color(0xFFFF8A50);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 22, height: 11),
        fish,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-9, 0)
          ..lineTo(-17, -6)
          ..lineTo(-17, 6)
          ..close(),
        fish,
      );
      canvas.drawCircle(
        const Offset(5, -1.5),
        1.6,
        Paint()..color = const Color(0xFF0B2236),
      );
      canvas.restore();
    }

    canvas.drawPath(wave(h * 0.42, 6, 2, -12, 1.4), Paint()..color = layers[1]);
    canvas.drawPath(wave(h * 0.56, 7, 3, 20, 2.6), Paint()..color = layers[2]);

    // Destellos sobre el agua.
    final sparkle = Paint()
      ..color = Colors.white.withValues(alpha: night ? 0.18 : 0.45)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (final (x, y, s) in const [
      (0.12, 0.5, 0.0),
      (0.46, 0.64, 1.7),
      (0.8, 0.52, 3.1),
      (0.3, 0.78, 4.4),
      (0.66, 0.86, 5.2),
    ]) {
      final dx = ((x + t * 3) % 1) * w;
      final a = (math.sin(t * tau * 30 + s) + 1) / 2;
      canvas.drawLine(
        Offset(dx, h * y),
        Offset(dx + 10 + a * 8, h * y),
        sparkle
          ..color = sparkle.color.withValues(alpha: (night ? 0.18 : 0.45) * a),
      );
    }
  }

  @override
  bool shouldRepaint(_RiverPainter old) => old.t != t;
}

/// Burbujas de agua que suben despacio; de noche se vuelven luciérnagas.
class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.t);

  final double t;

  // (x inicial, desfase, radio, velocidad en vueltas por ciclo)
  static const _seeds = [
    (0.08, 0.10, 6.0, 3),
    (0.22, 0.55, 4.0, 4),
    (0.35, 0.30, 8.0, 2),
    (0.52, 0.80, 5.0, 3),
    (0.66, 0.15, 7.0, 2),
    (0.78, 0.62, 4.5, 4),
    (0.90, 0.40, 6.5, 3),
    (0.44, 0.95, 3.5, 5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final night = AppColors.dark;
    const tau = math.pi * 2;
    for (final (x, off, r, speed) in _seeds) {
      final p = (off + t * speed) % 1; // 0 abajo → 1 arriba
      final y = size.height * (1 - p);
      final dx = size.width * x + math.sin(p * tau * 2 + off * 10) * 14;
      // Aparecen y se desvanecen en los extremos.
      final fade = math.sin(p * math.pi);
      if (night) {
        canvas.drawCircle(
          Offset(dx, y),
          r * 0.9,
          Paint()
            ..color = const Color(0xFFFFF59D).withValues(alpha: 0.25 * fade)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(
          Offset(dx, y),
          r * 0.3,
          Paint()
            ..color = const Color(0xFFFFF59D).withValues(alpha: 0.8 * fade),
        );
      } else {
        canvas.drawCircle(
          Offset(dx, y),
          r,
          Paint()..color = Colors.white.withValues(alpha: 0.28 * fade),
        );
        canvas.drawCircle(
          Offset(dx, y),
          r,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.7 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(
          Offset(dx - r * 0.35, y - r * 0.35),
          r * 0.22,
          Paint()..color = Colors.white.withValues(alpha: 0.85 * fade),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BubblesPainter old) => old.t != t;
}

/// Montañas andinas y nubes que se desplazan lentamente.
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final back = Path()
      ..moveTo(0, h * 0.62)
      ..lineTo(w * 0.05, h * 0.55)
      ..lineTo(w * 0.47, h * 0.18)
      ..lineTo(w * 0.7, h * 0.56)
      ..lineTo(w * 0.92, h * 0.22)
      ..lineTo(w, h * 0.35)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final night = AppColors.dark;
    if (night) {
      final star = Paint()..color = Colors.white.withValues(alpha: 0.7);
      for (final (x, y, r) in const [
        (0.08, 0.08, 1.4),
        (0.22, 0.2, 1.0),
        (0.36, 0.06, 1.6),
        (0.58, 0.14, 1.1),
        (0.74, 0.05, 1.5),
        (0.88, 0.16, 1.0),
        (0.95, 0.04, 1.2),
      ]) {
        canvas.drawCircle(Offset(w * x, h * y), r * 1.6, star);
      }
    }
    canvas.drawPath(
      back,
      Paint()
        ..color = night ? const Color(0xFF173653) : const Color(0xFFB9E3F8),
    );
    final front = Path()
      ..moveTo(0, h * 0.82)
      ..lineTo(w * 0.12, h * 0.6)
      ..lineTo(w * 0.36, h * 0.85)
      ..lineTo(w * 0.58, h * 0.52)
      ..lineTo(w * 0.84, h * 0.8)
      ..lineTo(w, h * 0.66)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      front,
      Paint()
        ..color = night ? const Color(0xFF1E4A6E) : const Color(0xFF94DCF6),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.92, w, h * 0.08),
      Paint()
        ..color = night ? const Color(0xFF1A4263) : const Color(0xFFB0E0F6),
    );

    final cloud = Paint()
      ..color = Colors.white.withValues(alpha: night ? 0.12 : 0.75);
    void drawCloud(double x, double y, double s) {
      final dx = ((x + t * w * 1.4) % (w + 160)) - 80;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(dx, y, 110 * s, 38 * s),
          Radius.circular(20 * s),
        ),
        cloud,
      );
      canvas.drawCircle(Offset(dx + 40 * s, y + 6 * s), 22 * s, cloud);
      canvas.drawCircle(Offset(dx + 70 * s, y + 10 * s), 17 * s, cloud);
    }

    drawCloud(20, 30, 1);
    drawCloud(w * 0.65, 60, 0.85);
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t;
}
