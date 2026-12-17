import 'package:riova/data/models/game_decks.dart';

// Contenido de los minijuegos (`gameDecks/{gameId}`).

/// "Mitos y Verdades" (`gameDecks/mitos`).
const mythDeck = <MythCard>[
  MythCard(
    '🌳',
    'La vegetación de la orilla ayuda a proteger el río.',
    true,
    'Las raíces sujetan la tierra y frenan la fuerza del agua.',
  ),
  MythCard(
    '🙅',
    'El río no necesita que las personas lo cuiden.',
    false,
    'Todo lo que tiramos en la ciudad termina en el río: cuidarlo es tarea de todos.',
  ),
  MythCard(
    '🤝',
    'Todos somos responsables de conservar el río Zamora.',
    true,
    'Vecinos, escuelas y autoridades: cada uno puede ayudar.',
  ),
  MythCard(
    '🧱',
    'Encerrar el río entre muros evita todas las inundaciones.',
    false,
    'Los muros le quitan espacio al río; con lluvias fuertes el agua sale con más fuerza.',
  ),
  MythCard(
    '🌉',
    'La basura que se atora bajo los puentes puede hacer que el río se desborde.',
    true,
    'Forma tapones, como pequeñas represas: el famoso “efecto represa”.',
  ),
  MythCard(
    '🐟',
    'Las truchas pueden vivir felices en agua sucia y caliente.',
    false,
    'Las truchas necesitan agua fría, limpia y con mucho oxígeno.',
  ),
  MythCard(
    '🔀',
    'El Malacatos y el Zamora Huayco se unen junto a la Puerta de la Ciudad.',
    true,
    'De esa unión nace el río Zamora, que sigue hacia el norte.',
  ),
  MythCard(
    '🏙️',
    'El cemento de las calles absorbe la lluvia igual que la tierra.',
    false,
    'El cemento no absorbe agua: la lluvia corre rápido hacia el río.',
  ),
  MythCard(
    '🌧️',
    'Entre marzo y mayo llueve más y el Malacatos puede crecer.',
    true,
    'Por eso hay que alejarse de la orilla cuando llueve fuerte.',
  ),
  MythCard(
    '🧴',
    'Si tiro una botella al río, desaparece en unos días.',
    false,
    'Un plástico puede tardar cientos de años en desaparecer.',
  ),
  MythCard(
    '🦆',
    'La laguna del Parque Jipiro es refugio de aves.',
    true,
    'Por eso no se les da comida chatarra: les hace daño y ensucia el agua.',
  ),
  MythCard(
    '🏭',
    'Todas las aguas sucias de Loja se limpian antes de llegar al río.',
    false,
    'Gran parte todavía llega sin tratar; la planta de Sauces Norte no alcanza para todo.',
  ),
  MythCard(
    '🌊',
    'Las aguas del río Zamora llegan hasta la Amazonía.',
    true,
    'Forma parte de la gran cuenca del río Amazonas.',
  ),
  MythCard(
    '🌵',
    'Cortar los árboles de la orilla hace que el río sea más limpio.',
    false,
    'Sin árboles la orilla se erosiona y llegan más sedimentos y basura al agua.',
  ),
];

/// "Recicla en la Orilla" (`gameDecks/recicla`).
const wastePool = <Waste>[
  Waste('🍌', 'Cáscara de guineo', WasteBin.organico),
  Waste('🍎', 'Manzana mordida', WasteBin.organico),
  Waste('🍂', 'Hojas secas', WasteBin.organico),
  Waste('🥚', 'Cáscaras de huevo', WasteBin.organico),
  Waste('🌽', 'Tusa de choclo', WasteBin.organico),
  Waste('🥤', 'Vaso plástico', WasteBin.plastico),
  Waste('🧴', 'Botella de shampoo', WasteBin.plastico),
  Waste('🛍️', 'Funda plástica', WasteBin.plastico),
  Waste('🥡', 'Tarrina plástica', WasteBin.plastico),
  Waste('📰', 'Periódico', WasteBin.papel),
  Waste('📦', 'Caja de cartón', WasteBin.papel),
  Waste('📄', 'Hoja de cuaderno', WasteBin.papel),
  Waste('✉️', 'Sobre de papel', WasteBin.papel),
  Waste('🍾', 'Botella de vidrio', WasteBin.vidrio),
  Waste('🫙', 'Frasco de vidrio', WasteBin.vidrio),
  Waste('🥛', 'Vaso de vidrio', WasteBin.vidrio),
];

/// "Detective de Inundaciones" (`gameDecks/detective`).
const detectiveClues = <DetectiveClue>[
  DetectiveClue(
    spot: 'Alcantarilla',
    title: 'La Alcantarilla Tapada',
    tag: 'Drenaje urbano',
    question:
        '¿Por qué el agua de lluvia no se fue por la alcantarilla de la calle?',
    options: [
      'Estaba tapada con basura y hojas.',
      'La alcantarilla estaba dormida.',
      'El agua prefiere quedarse en la calle.',
    ],
    answer: 0,
    praise: '¡Exacto! Basura en la calle = alcantarilla tapada.',
    tool: ClueTool.escombros,
    x: 0.2,
    y: 0.3,
  ),
  DetectiveClue(
    spot: 'Sedimentos',
    title: 'El Fondo Lleno de Tierra',
    tag: 'Sedimentación',
    question:
        '¿Qué pasa cuando tierra y piedras se acumulan en el fondo del río?',
    options: [
      'El río se vuelve más profundo.',
      'El cauce pierde espacio y el agua se desborda más fácil.',
      'Los peces se comen la tierra.',
    ],
    answer: 1,
    praise: '¡Bien visto! Menos espacio en el cauce = más desbordes.',
    tool: ClueTool.escombros,
    x: 0.22,
    y: 0.74,
  ),
  DetectiveClue(
    spot: 'Orilla',
    title: 'La Orilla Desprotegida',
    tag: 'Erosión Ribereña',
    question: '¿Por qué el caudal del río Malacatos desgajó la tierra en esta curva e inundó el sendero peatonal?',
    options: [
      'Faltan sauces y árboles cuyas raíces tejen el suelo y frenan la fuerza del agua.',
      'Los peces nadaron demasiado rápido y sus aletazos empujaron el agua afuera.',
      'El puente de madera era de color oscuro y atrajo más agua de la cordillera.',
    ],
    answer: 0,
    praise: '¡Deducción brillante! Raíces = Red protectora.',
    tool: ClueTool.sauces,
    x: 0.5,
    y: 0.52,
  ),
  DetectiveClue(
    spot: 'Desagüe',
    title: 'El Desagüe Saturado',
    tag: 'Lluvias andinas',
    question:
        'Llovió muchísimo en las montañas. ¿Por qué el desagüe no alcanzó?',
    options: [
      'Porque el desagüe era nuevo.',
      'Porque la lluvia era de colores.',
      'Recibió más agua de la que podía llevar en poco tiempo.',
    ],
    answer: 2,
    praise: '¡Correcto! Mucha agua de golpe necesita otra salida.',
    tool: ClueTool.canal,
    x: 0.8,
    y: 0.28,
  ),
  DetectiveClue(
    spot: 'Crecida Alta',
    title: 'La Gran Crecida',
    tag: 'Caudal máximo',
    question: '¿Qué ayuda a que una crecida no inunde las casas cercanas?',
    options: [
      'Construir casas pegadas al río.',
      'Dar espacio al río con zonas verdes y canales de alivio.',
      'Tirar más tierra al cauce.',
    ],
    answer: 1,
    praise: '¡Eso es! El río también necesita su espacio.',
    tool: ClueTool.canal,
    x: 0.78,
    y: 0.72,
  ),
];

/// "Guardianes de la Naturaleza" (`gameDecks/guardianes`).
const natureCards = <NatureCard>[
  NatureCard(
    '🌳',
    'Sauce Llorón',
    'Sus raíces sujetan la tierra de las orillas y frenan las crecidas.',
  ),
  NatureCard(
    '🐦',
    'Colibrí',
    'Visita las flores junto al río para tomar néctar y las poliniza.',
  ),
  NatureCard(
    '🐟',
    'Trucha',
    'Solo vive en aguas frías, limpias y con mucho oxígeno.',
  ),
  NatureCard(
    '🐸',
    'Rana',
    'Si hay ranas, ¡el agua está sana! Son muy sensibles a la contaminación.',
  ),
  NatureCard(
    '🦋',
    'Mariposa',
    'Poliniza las plantas de la ribera mientras busca néctar.',
  ),
  NatureCard(
    '🌸',
    'Orquídea',
    'Los bosques húmedos de Loja guardan muchísimas especies de orquídeas.',
  ),
  NatureCard(
    '🦆',
    'Pato Andino',
    'Anida entre las plantas de las orillas tranquilas.',
  ),
  NatureCard(
    '🐻',
    'Oso de Anteojos',
    'Vive en los bosques andinos que protegen los nacimientos de agua.',
  ),
];

/// "Encuentra Palabras" (`gameDecks/palabras`).
const wordSets = <List<String>>[
  ['TEBAIDA', 'TALUDES', 'MEMORIA', 'URBANO', 'SAUCE', 'LLUVIA'],
  ['RIBERA', 'ALISO', 'CAUCE', 'PUENTES', 'LIMPIEZA', 'ZAMORA'],
  ['AGUA', 'SAUCE', 'ZAMORA', 'TRUCHA', 'LLUVIA', 'ORILLA'],
];

/// "Rescata el Río" (`gameDecks/rescata`).
const rescueTrash = <String>['🥤', '🛍️', '🥫', '🧃', '👟', '🍾', '📦'];
const rescueAnimals = <String>['🐟', '🦆', '🐸', '🐢'];
