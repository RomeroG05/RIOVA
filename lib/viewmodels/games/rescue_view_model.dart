import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../content_view_model.dart';
import 'game_session.dart';

enum RescuePhase { intro, playing, over }

/// Algo que baja flotando por el río (basura o un animalito).
@immutable
class RescueItem {
  const RescueItem({
    required this.id,
    required this.emoji,
    required this.trash,
    required this.baseX,
    required this.speed,
    required this.phase,
    this.y = -40,
    this.x = 0,
    this.pop,
  });

  final int id;
  final String emoji;
  final bool trash;
  final double baseX;
  final double speed;
  final double phase;

  /// Posición: `y` en píxeles desde arriba, `x` como fracción del ancho.
  final double y;
  final double x;

  /// `null` mientras flota; 0→1 durante la animación de recogida.
  final double? pop;

  RescueItem moved({double? y, double? x, double? pop}) => RescueItem(
    id: id,
    emoji: emoji,
    trash: trash,
    baseX: baseX,
    speed: speed,
    phase: phase,
    y: y ?? this.y,
    x: x ?? this.x,
    pop: pop ?? this.pop,
  );
}

/// Estado de "Rescata el Río".
@immutable
class RescueState {
  const RescueState({
    this.phase = RescuePhase.intro,
    this.paused = false,
    this.time = RescueViewModel.duration,
    this.clock = 0,
    this.collected = 0,
    this.missed = 0,
    this.lives = RescueViewModel.lives,
    this.hurt = 0,
    this.items = const [],
    this.result,
  });

  final RescuePhase phase;
  final bool paused;

  /// Segundos que quedan y segundos jugados.
  final double time;
  final double clock;
  final int collected;
  final int missed;
  final int lives;

  /// Veces que se tocó un animalito (para sacudir el marcador).
  final int hurt;
  final List<RescueItem> items;
  final GameResult? result;

  bool get playing => phase == RescuePhase.playing;

  /// Qué tan limpio se ve el río (0–1).
  double get cleanliness =>
      (collected / RescueViewModel.goal - missed * 0.04).clamp(0.0, 1.0);

  RescueState copyWith({
    RescuePhase? phase,
    bool? paused,
    double? time,
    double? clock,
    int? collected,
    int? missed,
    int? lives,
    int? hurt,
    List<RescueItem>? items,
    GameResult? result,
  }) => RescueState(
    phase: phase ?? this.phase,
    paused: paused ?? this.paused,
    time: time ?? this.time,
    clock: clock ?? this.clock,
    collected: collected ?? this.collected,
    missed: missed ?? this.missed,
    lives: lives ?? this.lives,
    hurt: hurt ?? this.hurt,
    items: items ?? this.items,
    result: result ?? this.result,
  );
}

class RescueViewModel extends Notifier<RescueState> {
  static const duration = 60.0;
  static const goal = 20;
  static const lives = 3;

  double _spawnIn = 0.4;
  int _nextId = 0;

  @override
  RescueState build() => const RescueState();

  void start() {
    _spawnIn = 0.4;
    state = const RescueState(phase: RescuePhase.playing);
  }

  void setPaused(bool paused) {
    if (state.playing) state = state.copyWith(paused: paused);
  }

  void togglePause() => setPaused(!state.paused);

  RescueItem _spawn(double clock) {
    final rand = ref.read(gameRandomProvider);
    final decks = ref.read(catalogProvider).decks;
    final trash = rand.nextDouble() < 0.74;
    final list = trash ? decks.rescueTrash : decks.rescueAnimals;
    // A más tiempo, más rápido fluye el río.
    final speedUp = 1 + (clock / duration) * 0.8;
    return RescueItem(
      id: _nextId++,
      emoji: list[rand.nextInt(list.length)],
      trash: trash,
      baseX: 0.22 + rand.nextDouble() * 0.56,
      speed: (70 + rand.nextDouble() * 60) * speedUp,
      phase: rand.nextDouble() * math.pi * 2,
    );
  }

  /// Avanza la simulación [dt] segundos. [height] es el alto del río en
  /// pantalla (lo que cae más abajo se pierde).
  void tick(double dt, double height) {
    if (state.paused || !state.playing || height <= 0) return;
    final clock = state.clock + dt;
    final time = state.time - dt;
    var missed = state.missed;
    final items = <RescueItem>[];
    for (final it in state.items) {
      if (it.pop != null) {
        final pop = it.pop! + dt * 3.2;
        if (pop < 1) items.add(it.moved(pop: pop));
        continue;
      }
      final y = it.y + it.speed * dt;
      if (y > height + 30) {
        if (it.trash) missed++;
        continue;
      }
      items.add(
        it.moved(y: y, x: it.baseX + math.sin(it.phase + clock * 1.8) * 0.035),
      );
    }
    _spawnIn -= dt;
    if (_spawnIn <= 0) {
      items.add(_spawn(clock));
      _spawnIn = math.max(0.5, 1.1 - clock / duration * 0.6);
    }
    state = state.copyWith(
      clock: clock,
      time: time,
      missed: missed,
      items: items,
    );
    if (time <= 0 || state.collected >= goal) _end();
  }

  /// Toca un objeto. Devuelve `true` si era basura, `false` si era un
  /// animalito, `null` si no aplica.
  bool? tap(int id) {
    if (state.paused || !state.playing) return null;
    final i = state.items.indexWhere((it) => it.id == id);
    if (i < 0 || state.items[i].pop != null) return null;
    final it = state.items[i];
    final items = [...state.items]..[i] = it.moved(pop: 0);
    if (it.trash) {
      state = state.copyWith(items: items, collected: state.collected + 1);
    } else {
      state = state.copyWith(
        items: items,
        lives: state.lives - 1,
        hurt: state.hurt + 1,
      );
      if (state.lives <= 0) _end();
    }
    return it.trash;
  }

  void _end() {
    if (state.phase == RescuePhase.over) return;
    final collected = state.collected;
    final won = collected >= goal;
    state = state.copyWith(
      phase: RescuePhase.over,
      result: GameResult(
        won: won,
        score: collected,
        // Menos golpes a los animalitos = más estrellas.
        stars: !won
            ? 0
            : state.hurt == 0
            ? 3
            : state.hurt == 1
            ? 2
            : 1,
        summary: won
            ? 'Recogiste $collected residuos y el río Malacatos vuelve a brillar.'
            : 'Recogiste $collected de $goal residuos. ¡Cuidado con los animalitos!',
      ),
    );
  }
}

final rescueProvider =
    NotifierProvider.autoDispose<RescueViewModel, RescueState>(
      RescueViewModel.new,
    );
