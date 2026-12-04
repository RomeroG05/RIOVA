import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riova/data/models/app_content.dart';
import 'package:riova/data/models/river_reading.dart';
import 'package:riova/data/remote/codecs/content_codec.dart';
import 'package:riova/data/repositories/content_repository.dart';
import 'package:riova/data/repositories/sensor_repository.dart';
import 'package:riova/viewmodels/content_view_model.dart';
import 'package:riova/viewmodels/explorer_view_model.dart';
import 'package:riova/viewmodels/sensor_view_model.dart';

import 'support/test_app.dart';

/// Sensores "reales" de prueba.
class _FakeSensors implements SensorRepository {
  _FakeSensors(this.docs);
  final Map<String, SensorDoc> docs;

  @override
  Stream<Map<String, SensorDoc>> watch() => Stream.value(docs);
}

/// Contenido que cambia mientras la app está abierta (edición en consola).
class _LiveContent implements ContentRepository {
  final controller = StreamController<AppContent>();

  @override
  Stream<AppContent> watch() => controller.stream;
}

String _json(Object? o) => jsonEncode(o);

void main() {
  group('ContentCodec (Firestore ⇄ modelos)', () {
    test('ida y vuelta conserva todo el sector', () {
      for (final p in seedContent.places) {
        final back = ContentCodec.placeFromMap(
          p.id,
          jsonDecode(_json(ContentCodec.placeToMap(p))) as Map<String, Object?>,
        );
        expect(back, isNotNull, reason: p.id);
        expect(
          _json(ContentCodec.placeToMap(back!)),
          _json(ContentCodec.placeToMap(p)),
          reason: p.id,
        );
      }
    });

    test('un documento inválido se descarta sin romper los demás', () {
      final good = ContentCodec.placeToMap(seedContent.placeById('tebaida')!);
      expect(
        ContentCodec.placeFromMap('roto', {...good, 'lat': 'no es número'}),
        isNull,
      );
      expect(
        ContentCodec.quizFromMap({
          'question': '¿?',
          'options': ['solo una'],
          'answer': 0,
        }),
        isNull,
      );
      expect(ContentCodec.placeFromMap('tebaida', good), isNotNull);
    });

    test('sin sectores en Firestore el contenido no es válido', () {
      expect(
        () => ContentCodec.contentFromDocs(const {}),
        throwsA(isA<ContentException>()),
      );
    });
  });

  group('Contenido en tiempo real', () {
    test('una edición en la consola llega a las pantallas', () async {
      final live = _LiveContent();
      final deps = TestDeps(contentRepository: live);
      final c = ProviderContainer(overrides: deps.overrides);
      addTearDown(c.dispose);
      c.listen(contentProvider, (_, _) {});
      c.listen(explorerProvider, (_, _) {});
      live.controller.add(seedContent);
      await c.read(explorerProvider.future);
      expect(c.read(catalogProvider).places, hasLength(13));

      // Se retira un sector: el contador "x de 13" se ajusta solo.
      final fewer = AppContent(
        places: seedContent.places.skip(1).toList(),
        quizBank: seedContent.quizBank,
        games: seedContent.games,
        medals: seedContent.medals,
        missions: seedContent.missions,
        hats: seedContent.hats,
        banners: seedContent.banners,
        levels: seedContent.levels,
        economy: seedContent.economy,
        riverMap: seedContent.riverMap,
        guardianActions: seedContent.guardianActions,
        credit: seedContent.credit,
        welcomeFacts: seedContent.welcomeFacts,
        stories: seedContent.stories,
        decks: seedContent.decks,
        sensors: seedContent.sensors,
      );
      live.controller.add(fewer);
      await pumpEventQueue();
      expect(c.read(catalogProvider).places, hasLength(12));
      expect(c.read(explorerStateProvider).content.places, hasLength(12));
    });
  });

  group('Sensores desde Firestore', () {
    test('una lectura IoT reciente reemplaza la simulación', () async {
      final docs = {
        'jipiro': ContentCodec.sensorFromMap('jipiro', {
          'baseline': {'quality': 50},
          'live': {'quality': 42, 'level': 1.8, 'temperature': 13, 'ph': 6.5},
          'liveAt': DateTime.now(),
        }),
        'tebaida': ContentCodec.sensorFromMap('tebaida', {
          'live': {'quality': 10},
          'liveAt': DateTime.now().subtract(const Duration(hours: 2)),
        }),
      };
      final deps = TestDeps(sensorRepository: _FakeSensors(docs));
      final c = ProviderContainer(overrides: deps.overrides);
      addTearDown(c.dispose);
      await TestDeps.load(c);
      c.listen(sensorNetworkProvider, (_, _) {});
      await pumpEventQueue();
      final jipiro = c.read(placeReadingProvider('jipiro'))!;
      expect(jipiro.live, isTrue);
      expect(jipiro.quality, 42);
      expect(jipiro.levelLabel, 'Crecida');
      final tebaida = c.read(placeReadingProvider('tebaida'))!;
      expect(tebaida.live, isFalse, reason: 'lectura de hace 2 h = vieja');
      expect(tebaida.quality, greaterThan(70));
      expect(c.read(networkSummaryProvider), isNotNull);
    });
  });
}
