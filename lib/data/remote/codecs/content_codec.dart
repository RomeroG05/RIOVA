import 'package:latlong2/latlong.dart';

import '../../models/app_content.dart';
import '../../models/catalog.dart';
import '../../models/game.dart';
import '../../models/game_decks.dart';
import '../../models/level.dart';
import '../../models/medal.dart';
import '../../models/place.dart';
import '../../models/river_reading.dart';
import '../../models/scene_spec.dart';

/// Documentos de una colección: id → datos.
typedef Docs = Map<String, Map<String, Object?>>;

/// Colecciones de contenido de Firestore (proyecto `appriova`).
abstract final class ContentCol {
  static const sectors = 'sectors';
  static const quizBank = 'quizBank';
  static const games = 'games';
  static const medals = 'medals';
  static const missions = 'missions';
  static const hats = 'hats';
  static const banners = 'banners';
  static const levels = 'levels';
  static const config = 'config';
  static const meta = 'meta';
  static const stories = 'stories';
  static const gameDecks = 'gameDecks';
  static const sensors = 'sensors';

  /// Todas las que forman un [AppContent].
  static const all = [
    sectors,
    quizBank,
    games,
    medals,
    missions,
    hats,
    banners,
    levels,
    config,
    meta,
    stories,
    gameDecks,
    sensors,
  ];
}

/// El contenido de Firestore está incompleto o mal formado.
class ContentException implements Exception {
  const ContentException(this.message, {this.offline = false});
  final String message;

  /// `true` si el problema es que nunca hubo conexión para descargarlo.
  final bool offline;

  @override
  String toString() => 'ContentException: $message';
}

/// Conversión entre los modelos de contenido y documentos de Firestore.
///
/// Lectura tolerante: un elemento mal escrito en la consola se descarta (no
/// rompe la app); si falta algo imprescindible, [contentFromDocs] lanza
/// [ContentException] y la app muestra "Reintentar".
abstract final class ContentCodec {
  // ═════════════ Lectura ═════════════

  static AppContent contentFromDocs(Map<String, Docs> cols) {
    Docs col(String name) => cols[name] ?? const {};
    Map<String, Object?> doc(String c, String id) => col(c)[id] ?? const {};

    final places = _parseAll(col(ContentCol.sectors), placeFromMap);
    final quiz = _ordered(col(ContentCol.quizBank), byId: true)
        .map((e) => e.value)
        .where((d) => d['active'] != false)
        .map(quizFromMap)
        .nonNulls
        .toList();
    final games = _parseOrdered(col(ContentCol.games), gameFromMap);
    final medals = _parseOrdered(col(ContentCol.medals), medalFromMap);
    final missions = _parseOrdered(
      col(ContentCol.missions),
      missionFromMap,
      byId: true,
    );
    final hats = _parseOrdered(col(ContentCol.hats), shopItemFromMap);
    final banners = _parseOrdered(col(ContentCol.banners), shopItemFromMap);
    final levels = _parseAll(col(ContentCol.levels), levelFromMap)
      ..sort((a, b) => a.threshold.compareTo(b.threshold));
    final stories = _parseOrdered(col(ContentCol.stories), storyFromMap);
    final app = doc(ContentCol.meta, 'app');
    final welcomeFacts = _strings(app['welcomeFacts']);
    final decks = decksFromDocs(col(ContentCol.gameDecks));

    void need(bool ok, String what) {
      if (!ok) throw ContentException('Falta contenido en Firestore: $what');
    }

    need(places.isNotEmpty, 'sectors');
    need(quiz.length >= 8, 'quizBank (mínimo 8 preguntas activas)');
    need(games.isNotEmpty, 'games');
    need(levels.isNotEmpty && levels.first.threshold == 0, 'levels');
    need(missions.isNotEmpty, 'missions');
    need(hats.isNotEmpty && banners.isNotEmpty, 'hats / banners');
    need(welcomeFacts.isNotEmpty, 'meta/app.welcomeFacts');
    need(
      decks.myths.isNotEmpty &&
          decks.wastes.isNotEmpty &&
          decks.clues.isNotEmpty &&
          decks.nature.length >= 6 &&
          decks.wordSets.isNotEmpty &&
          decks.rescueTrash.isNotEmpty &&
          decks.rescueAnimals.isNotEmpty,
      'gameDecks',
    );
    final map = riverMapFromMap(doc(ContentCol.meta, 'map'));
    need(map != null, 'meta/map');

    return AppContent(
      places: places,
      quizBank: quiz,
      games: games,
      medals: medals,
      missions: missions,
      hats: hats,
      banners: banners,
      levels: levels,
      economy: economyFromMap(doc(ContentCol.config, 'economy')),
      riverMap: map!,
      guardianActions: _list(app['guardianActions'], (m) {
        final e = m['emoji'], t = m['text'];
        return e is String && t is String ? GuardianAction(e, t) : null;
      }),
      credit: _str(app['credit']) ?? '',
      welcomeFacts: welcomeFacts,
      stories: stories,
      decks: decks,
      sensors: {
        for (final MapEntry(:key, :value) in col(ContentCol.sensors).entries)
          key: ?baselineFromMap(value['baseline']),
      },
    );
  }

  // ───── Sectores ─────

  static Place? placeFromMap(String id, Map<String, Object?> d) {
    final zone = Zone.values.asNameMap()[d['zone']];
    final river = River.values.asNameMap()[d['river']];
    final lat = d['lat'], lng = d['lng'], totem = d['totem'];
    final quiz = quizFromMap(d['quiz']);
    final photos = _list(d['photos'], (m) {
      final asset = m['asset'], caption = m['caption'];
      return asset is String && caption is String
          ? PlacePhoto(asset, caption, drawing: m['drawing'] == true)
          : null;
    });
    if (zone == null ||
        river == null ||
        lat is! num ||
        lng is! num ||
        lat.abs() > 90 ||
        lng.abs() > 180 ||
        totem is! num ||
        quiz == null ||
        photos.isEmpty ||
        _str(d['name']) == null) {
      return null;
    }
    return Place(
      id: id,
      code: _str(d['code']) ?? '',
      name: _str(d['name'])!,
      shortName: _str(d['shortName']) ?? _str(d['name'])!,
      zone: zone,
      river: river,
      position: LatLng(lat.toDouble(), lng.toDouble()),
      totem: totem.toInt(),
      landmark: d['landmark'] == true,
      headline: _str(d['headline']) ?? '',
      tagline: _str(d['tagline']) ?? '',
      description: _str(d['description']) ?? '',
      story: _strings(d['story']),
      fact: _str(d['fact']) ?? '',
      factTags: _strings(d['factTags']),
      scene: SceneSpec.fromMap(d['scene']),
      photos: photos,
      voices: _list(d['voices'], (m) {
        final who = m['who'], quote = m['quote'];
        return who is String && quote is String && quote.trim().isNotEmpty
            ? Voice(who, quote)
            : null;
      }),
      problems: _list(d['problems'], (m) {
        final kind = ProblemKind.values.asNameMap()[m['kind']];
        final summary = m['summary'], detail = m['detail'];
        return kind != null && summary is String && detail is String
            ? RiverProblem(kind: kind, summary: summary, detail: detail)
            : null;
      }),
      timeline: _list(d['timeline'], (m) {
        final title = m['title'], text = m['text'];
        return title is String && text is String
            ? TimelineStep(title, text)
            : null;
      }),
      species: _list(d['species'], (m) {
        final name = m['name'], text = m['text'];
        if (name is! String || text is! String) return null;
        return Species(
          name: name,
          emoji: _str(m['emoji']) ?? '🌿',
          tag: m['tag'] is String ? m['tag']! as String : '',
          text: text,
          isFauna: m['fauna'] == true,
        );
      }),
      quiz: quiz,
    );
  }

  static QuizQuestion? quizFromMap(Object? raw) {
    if (raw is! Map) return null;
    final q = raw['question'], opts = raw['options'], ans = raw['answer'];
    if (q is! String || opts is! List || ans is! num) return null;
    final options = opts.whereType<String>().toList();
    if (options.length < 2 || ans < 0 || ans >= options.length) return null;
    return QuizQuestion(
      question: q,
      options: options,
      answer: ans.toInt(),
      explanation: raw['explanation'] is String
          ? raw['explanation']! as String
          : '',
    );
  }

  // ───── Catálogo ─────

  static GameInfo? gameFromMap(String id, Map<String, Object?> d) {
    final gameId = GameId.fromName(id);
    final title = _str(d['title']), reward = d['reward'];
    if (gameId == null || title == null || reward is! num) return null;
    final u = d['unlock'];
    final unlock = u is Map && u['open'] != true
        ? UnlockRule(
            level: (u['level'] as num?)?.toInt(),
            zone: Zone.values.asNameMap()[u['zone']],
            scans: (u['scans'] as num?)?.toInt(),
          )
        : const UnlockRule.open();
    return GameInfo(
      id: gameId,
      title: title,
      description: _str(d['description']) ?? '',
      easy: d['easy'] is bool ? d['easy']! as bool : d['difficulty'] == 'Fácil',
      reward: reward.toInt(),
      cta: _str(d['cta']) ?? '¡Jugar!',
      unlock: unlock,
      isNew: d['isNew'] == true,
    );
  }

  static Medal? medalFromMap(String id, Map<String, Object?> d) {
    final title = _str(d['title']);
    final r = d['rule'];
    if (title == null || r is! Map) return null;
    final kind = MedalKind.values.asNameMap()[r['kind']];
    if (kind == null) return null;
    final rule = MedalRule(
      kind: kind,
      target: (r['target'] as num?)?.toInt(),
      zone: Zone.values.asNameMap()[r['zone']],
      river: River.values.asNameMap()[r['river']],
      placeId: _str(r['placeId']),
    );
    final valid = switch (kind) {
      MedalKind.scans => true,
      MedalKind.level => rule.target != null,
      MedalKind.zone => rule.zone != null,
      MedalKind.river => rule.river != null,
      MedalKind.place => rule.placeId != null,
    };
    if (!valid) return null;
    return Medal(
      id: id,
      title: title,
      howTo: _str(d['howTo']) ?? '',
      secret: _str(d['secret']) ?? '',
      rule: rule,
    );
  }

  static DailyMission? missionFromMap(String id, Map<String, Object?> d) {
    final game = GameId.fromName(d['game']);
    final title = _str(d['title']), reward = d['reward'];
    if (game == null || title == null || reward is! num) return null;
    return DailyMission(
      title: title,
      description: _str(d['description']) ?? '',
      game: game,
      reward: reward.toInt(),
      emoji: _str(d['emoji']) ?? '🌊',
    );
  }

  static ShopItem? shopItemFromMap(String id, Map<String, Object?> d) {
    final name = _str(d['name']), price = d['price'];
    if (name == null || price is! num || price < 0) return null;
    return ShopItem(
      id: id,
      name: name,
      price: price.toInt(),
      description: _str(d['description']) ?? '',
      minLevel: (d['minLevel'] as num?)?.toInt() ?? 1,
    );
  }

  static LevelInfo? levelFromMap(String id, Map<String, Object?> d) {
    final level = d['level'], threshold = d['threshold'];
    final title = _str(d['title']);
    if (level is! num || threshold is! num || title == null) return null;
    return LevelInfo(level.toInt(), title, threshold.toInt());
  }

  static Economy economyFromMap(Map<String, Object?> d) {
    const base = Economy();
    int n(String k, int f) => d[k] is num ? (d[k]! as num).toInt() : f;
    return Economy(
      visit: n('visit', base.visit),
      quizFirstTry: n('quizFirstTry', base.quizFirstTry),
      quizRetry: n('quizRetry', base.quizRetry),
      checklist: n('checklist', base.checklist),
      replay: n('replay', base.replay),
      replayDailyCap: n('replayDailyCap', base.replayDailyCap),
      missionBonus: n('missionBonus', base.missionBonus),
    );
  }

  static RiverMap? riverMapFromMap(Map<String, Object?> d) {
    final center = _latLng(d['center']), confluence = _latLng(d['confluence']);
    final malacatos = _list(d['malacatos'], _latLng);
    final zamora = _list(d['zamora'], _latLng);
    if (center == null ||
        confluence == null ||
        malacatos.length < 2 ||
        zamora.length < 2) {
      return null;
    }
    return RiverMap(
      center: center,
      confluence: confluence,
      malacatos: malacatos,
      zamora: zamora,
    );
  }

  static LibraryStory? storyFromMap(String id, Map<String, Object?> d) {
    final title = _str(d['title']), body = _str(d['body']);
    if (title == null || body == null) return null;
    return LibraryStory(
      emoji: _str(d['emoji']) ?? '📖',
      title: title,
      kind: _str(d['kind']) ?? '',
      summary: _str(d['summary']) ?? '',
      body: body,
      scene: SceneSpec.fromMap(d['scene']),
    );
  }

  static GameDecks decksFromDocs(Docs docs) {
    Map<String, Object?> deck(GameId id) => docs[id.name] ?? const {};
    return GameDecks(
      myths: _list(deck(GameId.mitos)['cards'], (m) {
        final e = m['emoji'], t = m['text'], ok = m['isTrue'], w = m['why'];
        return e is String && t is String && ok is bool && w is String
            ? MythCard(e, t, ok, w)
            : null;
      }),
      wastes: _list(deck(GameId.recicla)['items'], (m) {
        final e = m['emoji'], n = m['name'];
        final bin = WasteBin.values.asNameMap()[m['bin']];
        return e is String && n is String && bin != null
            ? Waste(e, n, bin)
            : null;
      }),
      clues: _list(deck(GameId.detective)['clues'], (m) {
        final tool = ClueTool.values.asNameMap()[m['tool']];
        final options = _strings(m['options']);
        final answer = m['answer'], x = m['x'], y = m['y'];
        if (tool == null ||
            answer is! num ||
            answer < 0 ||
            answer >= options.length ||
            x is! num ||
            y is! num) {
          return null;
        }
        return DetectiveClue(
          spot: _str(m['spot']) ?? '',
          title: _str(m['title']) ?? '',
          tag: _str(m['tag']) ?? '',
          question: _str(m['question']) ?? '',
          options: options,
          answer: answer.toInt(),
          praise: _str(m['praise']) ?? '',
          tool: tool,
          x: x.toDouble(),
          y: y.toDouble(),
        );
      }),
      nature: _list(deck(GameId.guardianes)['cards'], (m) {
        final e = m['emoji'], n = m['name'], f = m['fact'];
        return e is String && n is String && f is String
            ? NatureCard(e, n, f)
            : null;
      }),
      wordSets: _list(deck(GameId.palabras)['sets'], (m) {
        final words = _strings(m['words']).map((w) => w.toUpperCase());
        return words.isEmpty ? null : words.toList();
      }),
      rescueTrash: _strings(deck(GameId.rescata)['trash']),
      rescueAnimals: _strings(deck(GameId.rescata)['animals']),
    );
  }

  static SensorBaseline? baselineFromMap(Object? raw) {
    if (raw is! Map) return null;
    final q = raw['quality'], l = raw['level'];
    final t = raw['temperature'], ph = raw['ph'];
    if (q is! num || l is! num || t is! num || ph is! num) return null;
    return SensorBaseline(
      quality: q.toDouble().clamp(0, 100),
      level: l.toDouble(),
      temperature: t.toDouble(),
      ph: ph.toDouble(),
    );
  }

  /// `sensors/{id}` (con `liveAt` ya convertido a [DateTime]).
  static SensorDoc sensorFromMap(String id, Map<String, Object?> d) {
    final live = d['live'], at = d['liveAt'];
    RiverReading? reading;
    if (live is Map && at is DateTime) {
      double? n(String k) =>
          live[k] is num ? (live[k] as num).toDouble() : null;
      final q = n('quality'), l = n('level'), t = n('temperature');
      final ph = n('ph');
      if (q != null && l != null && t != null && ph != null) {
        reading = RiverReading(
          quality: q.clamp(0, 100),
          level: l,
          temperature: t,
          ph: ph,
          at: at,
          live: true,
        );
      }
    }
    return SensorDoc(
      placeId: id,
      baseline: baselineFromMap(d['baseline']),
      live: reading,
    );
  }

  // ═════════════ Escritura (tool/export_content_test.dart) ═════════════

  static Map<String, Object?> placeToMap(Place p) => {
    'id': p.id,
    'code': p.code,
    'order': p.totem,
    'name': p.name,
    'shortName': p.shortName,
    'zone': p.zone.name,
    'river': p.river.name,
    'lat': p.position.latitude,
    'lng': p.position.longitude,
    'totem': p.totem,
    'qr': p.qrPayload,
    'landmark': p.landmark,
    'headline': p.headline,
    'tagline': p.tagline,
    'description': p.description,
    'story': p.story,
    'fact': p.fact,
    'factTags': p.factTags,
    'scene': p.scene.toMap(),
    'photos': [
      for (final ph in p.photos)
        {'asset': ph.asset, 'caption': ph.caption, 'drawing': ph.drawing},
    ],
    'voices': [
      for (final v in p.voices) {'who': v.who, 'quote': v.quote},
    ],
    'problems': [
      for (final pr in p.problems)
        {'kind': pr.kind.name, 'summary': pr.summary, 'detail': pr.detail},
    ],
    'timeline': [
      for (final t in p.timeline) {'title': t.title, 'text': t.text},
    ],
    'species': [
      for (final s in p.species)
        {
          'name': s.name,
          'emoji': s.emoji,
          'tag': s.tag,
          'text': s.text,
          'fauna': s.isFauna,
        },
    ],
    'quiz': quizToMap(p.quiz),
  };

  static Map<String, Object?> quizToMap(QuizQuestion q) => {
    'question': q.question,
    'options': q.options,
    'answer': q.answer,
    'explanation': q.explanation,
  };

  static Map<String, Object?> gameToMap(GameInfo g, int order) => {
    'order': order,
    'title': g.title,
    'description': g.description,
    'easy': g.easy,
    'difficulty': g.difficulty,
    'reward': g.reward,
    'cta': g.cta,
    'isNew': g.isNew,
    'unlock': {
      'open': g.unlock.isOpen,
      if (g.unlock.level != null) 'level': g.unlock.level,
      if (g.unlock.zone != null) 'zone': g.unlock.zone!.name,
      if (g.unlock.scans != null) 'scans': g.unlock.scans,
      'label': g.unlock.label,
    },
  };

  static Map<String, Object?> medalToMap(Medal m, int order) => {
    'order': order,
    'title': m.title,
    'howTo': m.howTo,
    'secret': m.secret,
    'type': m.byLevel ? 'nivel' : 'qr',
    'rule': {
      'kind': m.rule.kind.name,
      if (m.rule.target != null) 'target': m.rule.target,
      if (m.rule.zone != null) 'zone': m.rule.zone!.name,
      if (m.rule.river != null) 'river': m.rule.river!.name,
      if (m.rule.placeId != null) 'placeId': m.rule.placeId,
    },
  };

  static Map<String, Object?> missionToMap(DailyMission m, int order) => {
    'order': order,
    'title': m.title,
    'description': m.description,
    'game': m.game.name,
    'reward': m.reward,
    'emoji': m.emoji,
  };

  static Map<String, Object?> shopItemToMap(ShopItem i, int order) => {
    'order': order,
    'name': i.name,
    'price': i.price,
    'description': i.description,
    'minLevel': i.minLevel,
  };

  static Map<String, Object?> levelToMap(LevelInfo l) => {
    'level': l.level,
    'title': l.title,
    'threshold': l.threshold,
  };

  static Map<String, Object?> economyToMap(Economy e) => {
    'visit': e.visit,
    'quizFirstTry': e.quizFirstTry,
    'quizRetry': e.quizRetry,
    'checklist': e.checklist,
    'replay': e.replay,
    'replayDailyCap': e.replayDailyCap,
    'missionBonus': e.missionBonus,
  };

  static Map<String, Object?> riverMapToMap(RiverMap m) => {
    'center': _latLngToMap(m.center),
    'confluence': _latLngToMap(m.confluence),
    'malacatos': m.malacatos.map(_latLngToMap).toList(),
    'zamora': m.zamora.map(_latLngToMap).toList(),
  };

  static Map<String, Object?> storyToMap(LibraryStory s, int order) => {
    'order': order,
    'emoji': s.emoji,
    'title': s.title,
    'kind': s.kind,
    'summary': s.summary,
    'body': s.body,
    'scene': s.scene.toMap(),
  };

  static Map<String, Map<String, Object?>> decksToDocs(GameDecks d) => {
    GameId.mitos.name: {
      'cards': [
        for (final c in d.myths)
          {'emoji': c.emoji, 'text': c.text, 'isTrue': c.isTrue, 'why': c.why},
      ],
    },
    GameId.recicla.name: {
      'items': [
        for (final w in d.wastes)
          {'emoji': w.emoji, 'name': w.name, 'bin': w.bin.name},
      ],
    },
    GameId.detective.name: {
      'clues': [
        for (final c in d.clues)
          {
            'spot': c.spot,
            'title': c.title,
            'tag': c.tag,
            'question': c.question,
            'options': c.options,
            'answer': c.answer,
            'praise': c.praise,
            'tool': c.tool.name,
            'x': c.x,
            'y': c.y,
          },
      ],
    },
    GameId.guardianes.name: {
      'cards': [
        for (final c in d.nature)
          {'emoji': c.emoji, 'name': c.name, 'fact': c.fact},
      ],
    },
    GameId.palabras.name: {
      'sets': [
        for (final s in d.wordSets) {'words': s},
      ],
    },
    GameId.rescata.name: {'trash': d.rescueTrash, 'animals': d.rescueAnimals},
  };

  static Map<String, Object?> baselineToMap(SensorBaseline b) => {
    'quality': b.quality,
    'level': b.level,
    'temperature': b.temperature,
    'ph': b.ph,
  };

  // ═════════════ Utilidades ═════════════

  static String? _str(Object? v) =>
      v is String && v.trim().isNotEmpty ? v : null;

  static List<String> _strings(Object? v) => v is List
      ? v.whereType<String>().where((s) => s.trim().isNotEmpty).toList()
      : const [];

  static List<T> _list<T>(Object? v, T? Function(Map<String, Object?>) parse) {
    if (v is! List) return const [];
    return [
      for (final item in v)
        if (item is Map) ?parse(item.cast<String, Object?>()),
    ];
  }

  static LatLng? _latLng(Object? raw) {
    if (raw is! Map) return null;
    final lat = raw['lat'], lng = raw['lng'];
    return lat is num && lng is num
        ? LatLng(lat.toDouble(), lng.toDouble())
        : null;
  }

  static Map<String, Object?> _latLngToMap(LatLng p) => {
    'lat': p.latitude,
    'lng': p.longitude,
  };

  /// Documentos en orden: por el campo `order` o, con [byId], por id.
  static List<MapEntry<String, Map<String, Object?>>> _ordered(
    Docs docs, {
    bool byId = false,
  }) {
    final entries = docs.entries.toList()
      ..sort((a, b) {
        if (!byId) {
          final oa = a.value['order'], ob = b.value['order'];
          if (oa is num && ob is num && oa != ob) return oa.compareTo(ob);
        }
        return a.key.compareTo(b.key);
      });
    return entries;
  }

  static List<T> _parseAll<T>(
    Docs docs,
    T? Function(String id, Map<String, Object?> d) parse,
  ) => [
    for (final MapEntry(:key, :value) in docs.entries) ?parse(key, value),
  ];

  static List<T> _parseOrdered<T>(
    Docs docs,
    T? Function(String id, Map<String, Object?> d) parse, {
    bool byId = false,
  }) => [
    for (final MapEntry(:key, :value) in _ordered(docs, byId: byId))
      ?parse(key, value),
  ];
}
