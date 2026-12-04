// Genera firebase/seed.json a partir del contenido de autoría de
// tool/content/ (la app NO trae contenido empaquetado: lo lee de Firestore).
//
//   flutter test tool/export_content_test.dart   # genera firebase/seed.json
//   python tool/seed_firestore.py                # lo sube a Firestore
//
// Además comprueba que el seed se pueda leer con el mismo codec que usa la
// app, así nunca se sube contenido que la app no entienda.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riova/data/models/game.dart';
import 'package:riova/data/remote/codecs/content_codec.dart';

import 'content/banner_content.dart';
import 'content/decks_content.dart';
import 'content/game_content.dart';
import 'content/hat_content.dart';
import 'content/places_content.dart';
import 'content/quiz_content.dart';
import 'content/sectors_content.dart';
import 'content/sensors_content.dart';
import 'content/texts_content.dart';
import 'package:riova/data/models/game_decks.dart';

/// Documentos de cada colección: colección → id → datos.
Map<String, Docs> buildSeed() {
  String two(int n) => n.toString().padLeft(2, '0');
  return {
    ContentCol.sectors: {
      for (final p in bundledPlaces) p.id: ContentCodec.placeToMap(p),
    },
    ContentCol.quizBank: {
      for (final (i, q) in bundledQuizBank.indexed)
        'q${two(i + 1)}': {...ContentCodec.quizToMap(q), 'active': true},
    },
    ContentCol.games: {
      for (final (i, g) in games.indexed)
        g.id.name: ContentCodec.gameToMap(g, i + 1),
    },
    ContentCol.medals: {
      for (final (i, m) in medals.indexed)
        m.id: ContentCodec.medalToMap(m, i + 1),
    },
    ContentCol.missions: {
      for (final (i, m) in dailyMissions.indexed)
        'm${two(i + 1)}': ContentCodec.missionToMap(m, i + 1),
    },
    ContentCol.hats: {
      for (final (i, h) in hats.indexed)
        h.id: ContentCodec.shopItemToMap(h, i + 1),
    },
    ContentCol.banners: {
      for (final (i, b) in banners.indexed)
        b.id: ContentCodec.shopItemToMap(b, i + 1),
    },
    ContentCol.levels: {
      for (final l in levels) '${l.level}': ContentCodec.levelToMap(l),
    },
    ContentCol.config: {'economy': ContentCodec.economyToMap(economy)},
    ContentCol.meta: {
      'map': ContentCodec.riverMapToMap(riverMap),
      'app': {
        'credit': periodicalCredit,
        'welcomeFacts': welcomeFacts,
        'guardianActions': [
          for (final a in guardianActions) {'emoji': a.emoji, 'text': a.text},
        ],
      },
      'content': {
        'sectors': bundledPlaces.length,
        'quizQuestions': bundledQuizBank.length,
        'games': games.length,
        'medals': medals.length,
      },
    },
    ContentCol.stories: {
      for (final (i, s) in libraryStories.indexed)
        's${two(i + 1)}': ContentCodec.storyToMap(s, i + 1),
    },
    ContentCol.gameDecks: ContentCodec.decksToDocs(
      const GameDecks(
        myths: mythDeck,
        wastes: wastePool,
        clues: detectiveClues,
        nature: natureCards,
        wordSets: wordSets,
        rescueTrash: rescueTrash,
        rescueAnimals: rescueAnimals,
      ),
    ),
    ContentCol.sensors: {
      for (final p in bundledPlaces)
        p.id: {
          'placeId': p.id,
          'name': p.name,
          'source': 'simulado',
          'baseline': ContentCodec.baselineToMap(defaultBaseline(p)),
        },
    },
  };
}

void main() {
  test('exportar contenido a firebase/seed.json', () {
    final seed = buildSeed();
    // Ida y vuelta por JSON, como cuando la app lo lee de Firestore.
    final json = const JsonEncoder.withIndent('  ').convert(seed);
    final decoded = (jsonDecode(json) as Map<String, Object?>).map(
      (col, docs) => MapEntry(
        col,
        (docs! as Map<String, Object?>).map(
          (id, d) => MapEntry(id, (d! as Map).cast<String, Object?>()),
        ),
      ),
    );
    final content = ContentCodec.contentFromDocs(decoded);

    expect(content.places, hasLength(13));
    expect(content.quizBank, hasLength(bundledQuizBank.length));
    expect(content.games.map((g) => g.id), GameId.values);
    expect(content.medals, hasLength(14));
    expect(content.missions, hasLength(9));
    expect(content.levels, hasLength(8));
    expect(content.hats, hasLength(hats.length));
    expect(content.banners, hasLength(banners.length));
    expect(content.stories, hasLength(libraryStories.length));
    expect(content.welcomeFacts, hasLength(welcomeFacts.length));
    expect(content.decks.myths, hasLength(mythDeck.length));
    expect(content.decks.wastes, hasLength(wastePool.length));
    expect(content.decks.clues, hasLength(detectiveClues.length));
    expect(content.decks.nature, hasLength(natureCards.length));
    expect(content.decks.wordSets, hasLength(wordSets.length));
    expect(content.sensors.keys.toSet(), {
      for (final p in bundledPlaces) p.id,
    });

    File('firebase/seed.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(json);
  });
}
