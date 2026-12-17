import 'package:riova/data/models/place.dart';

/// Preguntas de "¿Cuánto sabes de Loja?" (`quizBank/{qNN}`).
const bundledQuizBank = <QuizQuestion>[
  // Preguntas inspiradas en la sección "Aprendamos juntos" del periódico del
  // Taller UA II (2026).
  QuizQuestion(
    question: '¿Junto a qué lugar se unen el río Malacatos y el Zamora Huayco para formar el río Zamora?',
    options: [
      'Junto a la Puerta de la Ciudad',
      'En el Parque Jipiro',
      'En el aeropuerto',
      'En Vilcabamba',
    ],
    answer: 0,
    explanation: 'Junto a la Puerta de la Ciudad los dos ríos se juntan y, desde ahí, siguen como un solo río: el Zamora.',
  ),
  QuizQuestion(
    question: '¿Qué día de 2025 una lluvia récord desbordó el Malacatos y dañó el puente de la calle Imbabura?',
    options: [
      'El 1 de enero',
      'El 10 de marzo',
      'El 24 de diciembre',
      'El 31 de octubre',
    ],
    answer: 1,
    explanation: 'El 10 de marzo de 2025 cayeron 76,6 litros de lluvia por metro cuadrado en un solo día. ¡Fue un récord!',
  ),
  QuizQuestion(
    question:
        '¿Qué mercado está junto al río Zamora en el sector El Mayorista?',
    options: [
      'Mercado Gran Colombia',
      'Mercado del Mar',
      'Mercado Espacial',
      'Ninguno',
    ],
    answer: 0,
    explanation: 'El Mercado Mayorista Gran Colombia está junto a la avenida Orillas del Zamora. Antes, ahí había una plaza de ganado.',
  ),
  QuizQuestion(
    question: 'Verdadero o falso: “La vegetación ayuda a proteger el río”.',
    options: ['Verdadero', 'Falso'],
    answer: 0,
    explanation: 'Las plantas de la orilla sujetan la tierra con sus raíces y dan sombra y hogar a los animales.',
  ),
  QuizQuestion(
    question: 'Verdadero o falso: “El río no necesita cuidado humano”.',
    options: ['Verdadero', 'Falso'],
    answer: 1,
    explanation: 'El río necesita nuestro cuidado: si le tiramos basura, el agua se ensucia y los animales se enferman.',
  ),
  QuizQuestion(
    question: '¿Qué es el “desarenador” del Parque Lineal La Tebaida?',
    options: [
      'Una pequeña represa que ayuda a regular el caudal',
      'Un tobogán',
      'Una fábrica de arena',
      'Un puente colgante',
    ],
    answer: 0,
    explanation: 'El desarenador es una pequeña represa que ayuda a controlar cuánta agua pasa, aunque no frena las crecidas más fuertes.',
  ),
  QuizQuestion(
    question: '¿Qué pasa cuando la basura se atora debajo de los puentes?',
    options: [
      'Nada',
      'Forma un tapón y el río se desborda',
      'El río se limpia solo',
      'Los peces la reciclan',
    ],
    answer: 1,
    explanation: 'La basura forma un tapón bajo el puente: el agua ya no puede pasar y se sale por los lados.',
  ),
  QuizQuestion(
    question: '¿En qué meses llueve más en Loja y el Malacatos suele crecer?',
    options: [
      'De marzo a mayo',
      'Solo en agosto',
      'Nunca llueve',
      'Solo en Navidad',
    ],
    answer: 0,
    explanation: 'Entre marzo y mayo llueve más en Loja; por eso en esos meses el Malacatos crece y puede desbordarse.',
  ),
  QuizQuestion(
    question: '¿Qué dos ríos atraviesan la ciudad de Loja?',
    options: [
      'Malacatos y Zamora',
      'Guayas y Daule',
      'Napo y Pastaza',
      'Amazonas y Nilo',
    ],
    answer: 0,
    explanation: 'Los ríos Malacatos y Zamora atraviesan Loja y se juntan en el centro de la ciudad.',
  ),
  QuizQuestion(
    question: '¿En qué parque de Loja hay una laguna con réplicas de construcciones del mundo?',
    options: ['La Tebaida', 'Jipiro', 'Pucará', 'Las Pitas'],
    answer: 1,
    explanation: 'El Parque Jipiro tiene una laguna y réplicas de lugares del mundo, como una pagoda china y la catedral de San Basilio de Moscú.',
  ),
  QuizQuestion(
    question: '¿Qué árbol de las orillas sujeta la tierra con sus raíces?',
    options: ['Cactus', 'Sauce', 'Palmera de playa', 'Pino de plástico'],
    answer: 1,
    explanation: 'Las raíces del sauce agarran la tierra de la orilla y evitan que el agua se la lleve.',
  ),
  QuizQuestion(
    question: 'Cuando el Malacatos y el Zamora se unen, ¿qué río continúa?',
    options: ['El Malacatos', 'Ninguno', 'El Zamora', 'El Guayas'],
    answer: 2,
    explanation: 'Al unirse, el agua de los dos ríos sigue su camino con un solo nombre: río Zamora.',
  ),
  QuizQuestion(
    question: '¿A qué gran región llegan finalmente las aguas del río Zamora?',
    options: ['A la Amazonía', 'Al desierto', 'A Galápagos', 'A la Antártida'],
    answer: 0,
    explanation: 'El Zamora se une al río Santiago, el Santiago al Marañón, y el Marañón forma el gran río Amazonas.',
  ),
  QuizQuestion(
    question: '¿Qué hacemos con la basura cuando visitamos el río?',
    options: [
      'La dejamos en la orilla',
      'La llevamos a un basurero',
      'La lanzamos al agua',
      'La escondemos',
    ],
    answer: 1,
    explanation: 'La basura siempre va al basurero. Si no hay uno cerca, la guardamos y la llevamos a casa.',
  ),
  QuizQuestion(
    question: '¿Qué animal andino tiene manchas claras alrededor de los ojos?',
    options: ['Cóndor', 'Oso de anteojos', 'Llama', 'Colibrí'],
    answer: 1,
    explanation: 'El oso de anteojos tiene manchas claras alrededor de los ojos, ¡como si usara lentes! Es el único oso de Sudamérica.',
  ),
  QuizQuestion(
    question: 'Loja es conocida en Ecuador como la…',
    options: [
      'Capital musical',
      'Capital del mar',
      'Ciudad del desierto',
      'Ciudad de los volcanes',
    ],
    answer: 0,
    explanation: 'En Loja hay muchísimos músicos y compositores. ¡Su primera academia de música se fundó en 1844!',
  ),
  QuizQuestion(
    question: '¿Qué pasa si se cortan los árboles de las orillas?',
    options: [
      'El río se vuelve más limpio',
      'Nada',
      'La tierra se erosiona y el río se desborda más fácil',
      'Llueve menos',
    ],
    answer: 2,
    explanation: 'Sin raíces que la sujeten, el agua arrastra la tierra de la orilla. A eso se le llama erosión.',
  ),
  QuizQuestion(
    question: '¿Qué mide un sensor de pH en el río?',
    options: [
      'La velocidad del viento',
      'Si el agua es ácida o básica',
      'Cuántos peces hay',
      'La hora',
    ],
    answer: 1,
    explanation: 'El pH dice si el agua es ácida, como el limón, o básica, como el jabón. El agua sana está en el medio.',
  ),
  QuizQuestion(
    question: '¿Qué parque lineal del sur de Loja acompaña al río Malacatos?',
    options: ['Jipiro', 'La Tebaida', 'Orillas del Zamora', 'Pucará'],
    answer: 1,
    explanation: 'El Parque Lineal La Tebaida, en el sur de Loja, tiene senderos, canchas y sauces junto al río Malacatos.',
  ),
  QuizQuestion(
    question: '¿Qué ave gigante de los Andes es símbolo del Ecuador?',
    options: ['Cóndor andino', 'Pingüino', 'Loro', 'Gaviota'],
    answer: 0,
    explanation: 'El cóndor andino aparece en el escudo del Ecuador. Con las alas abiertas puede medir ¡hasta 3 metros!',
  ),
  QuizQuestion(
    question: '¿Qué es una cuenca hidrográfica?',
    options: [
      'Un recipiente de cocina',
      'El territorio donde la lluvia corre hacia un mismo río',
      'Un tipo de pez',
      'Una montaña sin agua',
    ],
    answer: 1,
    explanation: 'Una cuenca es todo el terreno donde la lluvia baja hacia el mismo río, como el agua en un embudo.',
  ),
  QuizQuestion(
    question: '¿Qué acción ayuda a cuidar el agua en casa?',
    options: [
      'Dejar la llave abierta',
      'Cerrar la llave mientras te cepillas',
      'Lavar el carro todos los días',
      'Tirar aceite al lavabo',
    ],
    answer: 1,
    explanation: 'Cerrar la llave mientras te cepillas los dientes ahorra muchos litros de agua cada día.',
  ),
];
