import 'package:riova/data/models/catalog.dart';
import 'package:riova/data/models/game.dart';
import 'package:riova/data/models/level.dart';
import 'package:riova/data/models/medal.dart';
import 'package:riova/data/models/place.dart';

import 'sectors_content.dart';

/// Economía de gotitas (`config/economy`).
///
/// Contenido de una sola vez ≈ 13×30 + 250 (juegos) + 13×10 + 13×5 ≈ 835.
/// Lo diario ≈ misión (30) + repeticiones (tope 40) ≈ 70.
/// Sombreros en total = 2770 → la colección completa toma semanas.
const economy = Economy();

/// Niveles (`levels/{n}`): el umbral es el total de gotitas necesario.
const levels = <LevelInfo>[
  LevelInfo(1, 'Gotita Curiosa', 0),
  LevelInfo(2, 'Explorador', 100),
  LevelInfo(3, 'Aprendiz del Agua', 260),
  LevelInfo(4, 'Guardián del Río', 480),
  LevelInfo(5, 'Protector Fluvial', 760),
  LevelInfo(6, 'Héroe de Loja', 1100),
  LevelInfo(7, 'Leyenda del Agua', 1550),
  LevelInfo(8, 'Gran Guardián', 2200),
];

/// Catálogo de minijuegos (`games/{id}`), en el orden de la pantalla.
const games = <GameInfo>[
  // ── Abiertos desde el inicio (Zona Sur) ──
  GameInfo(
    id: GameId.rescata,
    title: 'Rescata el Río',
    description: 'Recoge la basura y devuelve la vida al río Malacatos.',
    easy: true,
    reward: 25,
    cta: '¡Jugar!',
  ),
  GameInfo(
    id: GameId.quiz,
    title: '¿Cuánto sabes de Loja?',
    description: 'Responde preguntas y demuestra cuánto sabes sobre los ríos.',
    easy: true,
    reward: 20,
    cta: '¡Responder!',
  ),
  // ── Zona Centro: Nivel 2 o tótem del Centro ──
  GameInfo(
    id: GameId.detective,
    title: 'Detective de Inundaciones',
    description:
        'Investiga qué provoca las inundaciones y encuentra las causas.',
    easy: false,
    reward: 35,
    cta: '¡Investigar!',
    unlock: UnlockRule(level: 2, zone: Zone.centro),
  ),
  GameInfo(
    id: GameId.palabras,
    title: 'Encuentra Palabras',
    description:
        'Encuentra las palabras escondidas antes de completar el desafío.',
    easy: false,
    reward: 25,
    cta: '¡Buscar!',
    unlock: UnlockRule(level: 2, zone: Zone.centro),
  ),
  // ── Zona Norte: Nivel 3 o tótem del Norte ──
  GameInfo(
    id: GameId.camino,
    title: 'El Camino del Agua',
    description:
        'Guía el agua por el camino correcto hasta llegar al río Zamora.',
    easy: true,
    reward: 25,
    cta: '¡Comenzar!',
    unlock: UnlockRule(level: 3, zone: Zone.norte),
  ),
  GameInfo(
    id: GameId.guardianes,
    title: 'Guardianes Naturaleza',
    description:
        'Descubre las plantas y animales que viven junto a nuestros ríos.',
    easy: false,
    reward: 30,
    cta: '¡Descubrir!',
    unlock: UnlockRule(level: 3, zone: Zone.norte),
  ),
  // ── Nuevos minijuegos extra ──
  GameInfo(
    id: GameId.mitos,
    title: 'Mitos y Verdades',
    description:
        'Desliza cada tarjeta: ¿verdadero o falso? Descubre los mitos del río.',
    easy: true,
    reward: 25,
    cta: '¡Deslizar!',
    unlock: UnlockRule(level: 4, zone: Zone.sur),
    isNew: true,
  ),
  GameInfo(
    id: GameId.recicla,
    title: 'Recicla en la Orilla',
    description:
        'Arrastra cada residuo al tacho correcto antes de que llegue al río.',
    easy: false,
    reward: 30,
    cta: '¡Reciclar!',
    unlock: UnlockRule(level: 5, scans: 3),
    isNew: true,
  ),
  GameInfo(
    id: GameId.rompecabezas,
    title: 'Rompecabezas del Río',
    description:
        'Ordena las piezas y descubre fotos reales de los sectores de Loja.',
    easy: false,
    reward: 35,
    cta: '¡Armar!',
    unlock: UnlockRule(level: 6, scans: 6),
    isNew: true,
  ),
];

// ───────────── Medallas (`medals/{id}`) ─────────────
//
// Las medallas se ganan ÚNICAMENTE subiendo de nivel o escaneando los QR de
// los tótems del recorrido. El texto "cómo se gana" se calcula aquí con el
// número real de tótems de cada zona o río.

int _count(bool Function(Place) test) => bundledPlaces.where(test).length;

Medal _levelMedal(String id, int level, String title, String secret) => Medal(
  id: id,
  title: title,
  howTo: 'Llega al Nivel $level (${levels[level - 1].title}).',
  secret: secret,
  rule: MedalRule(kind: MedalKind.level, target: level),
);

final medals = <Medal>[
  // ── Por escanear tótems QR ──
  const Medal(
    id: 'primera_huella',
    title: 'Primera Huella',
    howTo: 'Escanea el QR de tu primer tótem.',
    secret: 'Todo gran guardián empezó con un solo paso junto al río.',
    rule: MedalRule(kind: MedalKind.scans, target: 1),
  ),
  Medal(
    id: 'guardian_sur',
    title: 'Guardián del Sur',
    howTo:
        'Escanea los ${_count((pl) => pl.zone == Zone.sur)} tótems de la Zona Sur.',
    secret: 'Por el sur, el Malacatos entra a Loja entre huertos y montañas.',
    rule: const MedalRule(kind: MedalKind.zone, zone: Zone.sur),
  ),
  Medal(
    id: 'corazon_loja',
    title: 'Corazón de Loja',
    howTo:
        'Escanea los ${_count((pl) => pl.zone == Zone.centro)} tótems del Centro.',
    secret:
        'El 10 de marzo de 2025 una lluvia récord desbordó el Malacatos en el centro.',
    rule: const MedalRule(kind: MedalKind.zone, zone: Zone.centro),
  ),
  Medal(
    id: 'ruta_natural',
    title: 'Ruta Natural',
    howTo:
        'Escanea los ${_count((pl) => pl.zone == Zone.norte)} tótems de la Zona Norte.',
    secret: 'Por el norte, el Zamora busca su salida hacia la Amazonía.',
    rule: const MedalRule(kind: MedalKind.zone, zone: Zone.norte),
  ),
  const Medal(
    id: 'guardian_malacatos',
    title: 'Guardián Malacatos',
    howTo: 'Escanea todos los tótems del río Malacatos.',
    secret:
        'El Malacatos cruza Loja por el oeste y se une al Zamora Huayco en la Puerta de la Ciudad.',
    rule: MedalRule(kind: MedalKind.river, river: River.malacatos),
  ),
  const Medal(
    id: 'explorador_zamora',
    title: 'Explorador Zamora',
    howTo: 'Escanea todos los tótems del río Zamora.',
    secret:
        'El Zamora recibe al Malacatos y lleva sus aguas hasta la Amazonía.',
    rule: MedalRule(kind: MedalKind.river, river: River.zamora),
  ),
  const Medal(
    id: 'confluencia',
    title: 'Donde los Ríos se Abrazan',
    howTo: 'Escanea el tótem de la Puerta de la Ciudad.',
    secret:
        'Junto a la Puerta de la Ciudad, el Malacatos y el Zamora Huayco forman el río Zamora.',
    rule: MedalRule(kind: MedalKind.place, placeId: 'puerta'),
  ),
  Medal(
    id: 'gran_recorrido',
    title: 'Gran Recorrido',
    howTo: 'Escanea los ${bundledPlaces.length} tótems de Loja.',
    secret:
        '¡Recorriste los ríos de Loja de sur a norte! Eres su gran guardián.',
    rule: const MedalRule(kind: MedalKind.scans),
  ),
  // ── Por subir de nivel ──
  _levelMedal(
    'nivel_2',
    2,
    'Brote del Río',
    'Las raíces de los sauces sujetan la tierra de las orillas.',
  ),
  _levelMedal(
    'nivel_3',
    3,
    'Aprendiz del Agua',
    'Los bosques guardan la lluvia y la sueltan poco a poco al río.',
  ),
  _levelMedal(
    'nivel_4',
    4,
    'Guardián del Río',
    'La basura bajo los puentes forma tapones que desbordan el río.',
  ),
  _levelMedal(
    'nivel_5',
    5,
    'Protector Fluvial',
    'Una planta de tratamiento limpia el agua sucia antes de volver al río.',
  ),
  _levelMedal(
    'nivel_6',
    6,
    'Héroe de Loja',
    'Cuidar el río es proteger la vida y la identidad de Loja.',
  ),
  _levelMedal(
    'nivel_8',
    8,
    'Gran Guardián',
    'Llegaste a la cima: ¡ahora enseña a otros a cuidar los ríos!',
  ),
];

// ───────────── Misiones del día (`missions/{mNN}`) ─────────────

final dailyMissions = <DailyMission>[
  DailyMission(
    title: 'Rescata La Tebaida',
    description: 'Recoge residuos a orillas del río en Rescata el Río.',
    game: GameId.rescata,
    reward: economy.missionBonus,
    emoji: '🧹',
  ),
  DailyMission(
    title: 'Caso Malacatos',
    description:
        'Descubre por qué subió el nivel del río en Detective de Inundaciones.',
    game: GameId.detective,
    reward: economy.missionBonus,
    emoji: '🔎',
  ),
  DailyMission(
    title: 'Ruta hasta el Zamora',
    description:
        'Conecta los canales para llevar el agua limpia al río Zamora.',
    game: GameId.camino,
    reward: economy.missionBonus,
    emoji: '🚰',
  ),
  DailyMission(
    title: 'Amigos de la ribera',
    description: 'Encuentra todas las parejas de flora y fauna del río.',
    game: GameId.guardianes,
    reward: economy.missionBonus,
    emoji: '🌿',
  ),
  DailyMission(
    title: 'Sabio de Loja',
    description: 'Gana el reto de preguntas sobre los ríos de Loja.',
    game: GameId.quiz,
    reward: economy.missionBonus,
    emoji: '🧠',
  ),
  DailyMission(
    title: 'Palabras del agua',
    description:
        'Encuentra todas las palabras escondidas en la sopa de letras.',
    game: GameId.palabras,
    reward: economy.missionBonus,
    emoji: '🔤',
  ),
  DailyMission(
    title: 'Cazamitos',
    description: 'Separa los mitos de las verdades sobre el río Zamora.',
    game: GameId.mitos,
    reward: economy.missionBonus,
    emoji: '🃏',
  ),
  DailyMission(
    title: 'Orilla limpia',
    description:
        'Clasifica los residuos en el tacho correcto antes de que lleguen al río.',
    game: GameId.recicla,
    reward: economy.missionBonus,
    emoji: '♻️',
  ),
  DailyMission(
    title: 'Foto perdida',
    description: 'Arma el rompecabezas de un sector de Loja.',
    game: GameId.rompecabezas,
    reward: economy.missionBonus,
    emoji: '🧩',
  ),
];
