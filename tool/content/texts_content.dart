import 'package:riova/data/models/app_content.dart';
import 'package:riova/data/models/scene_spec.dart';

// Textos generales de la app (`meta/app` y `stories/{sNN}`).

LibraryStory _story(
  String emoji,
  String title,
  String kind,
  String summary,
  String body,
  SceneSpec scene,
) => LibraryStory(
  emoji: emoji,
  title: title,
  kind: kind,
  summary: summary,
  body: body,
  scene: scene,
);

/// Relatos de la Biblioteca del Agua.
final libraryStories = <LibraryStory>[
  _story(
    '🌊',
    'Lo que el río se llevó',
    'Cuento',
    'Una historia del periódico del Taller UA II sobre el futuro del río.',
    'En Loja, la ciudad crecía y crecía. “Debemos encerrar al río entre muros, será lo mejor”, dijeron. Y el río quedó atrapado en paredes de hormigón, sin su cauce natural. '
        'Una noche de lluvia, el río decidió hacerse escuchar: “Debo tomar lo que una vez fue mío por naturaleza, lo siento”. El agua salió y llegó a casas y negocios. '
        'Entonces las personas entendieron. Las autoridades decidieron devolverle al río su cauce natural y acercarlo de nuevo a la gente. '
        'Desde ese día, el río y la ciudad aprendieron a vivir juntos.',
    SceneSpec.river,
  ),
  _story(
    '⛈️',
    'El día que el río se cobró la ciudad',
    'Historia real',
    'Lo que pasó el 10 de marzo de 2025 en el centro de Loja.',
    'El lunes 10 de marzo de 2025 cayó sobre Loja un aguacero récord: 76,6 litros de agua por metro cuadrado en solo 24 horas. '
        'El río Malacatos, que había perdido espacio por las construcciones y estaba lleno de basura, no pudo llevarse tanta agua y se desbordó. '
        'Las calles del centro se llenaron de lodo, varios negocios se arruinaron y el puente de la calle Imbabura se derrumbó. '
        'Ese día aprendimos que el río necesita espacio, árboles en sus orillas y que nadie tire basura en él.',
    SceneSpec.storm,
  ),
  _story(
    '💧',
    'El viaje de una gota',
    'Cuento',
    'Gotita nace en las montañas y viaja hasta la Amazonía.',
    'Gotita cayó de una nube sobre el bosque de Podocarpus. Las raíces y el musgo la guardaron unos días, como una esponja. '
        'Luego bajó por una quebrada fría hasta el río Malacatos, saludó a las truchas y pasó junto a los sauces de La Tebaida. '
        'En el norte de Loja se unió al río Zamora y siguió su viaje, muy lejos, hasta la Amazonía. '
        'Gotita aprendió algo importante: todo lo que pasa en la ciudad llega al río.',
    SceneSpec.nature,
  ),
  _story(
    '🌳',
    '¿Por qué los sauces "lloran"?',
    'Dato curioso',
    'Sus ramas cuelgan hacia el agua por una buena razón.',
    'Los sauces llorones tienen ramas largas y flexibles que cuelgan hacia el agua. Son flexibles para no romperse con el viento ni con las crecidas. '
        'Sus raíces forman una red que sujeta la tierra de la orilla. Por eso, plantar sauces es una de las mejores maneras de proteger a la ciudad de la erosión.',
    SceneSpec.park,
  ),
  _story(
    '🐟',
    'La trucha exigente',
    'Fauna',
    'Solo vive donde el agua está fría y limpia.',
    'La trucha necesita agua fría y con mucho oxígeno. Si el río se calienta o se ensucia con basura y grasas, la trucha se va o enferma. '
        'Por eso, ver truchas en un río es una señal de que el agua está sana.',
    SceneSpec.river,
  ),
  _story(
    '🐻',
    'El oso de anteojos',
    'Fauna',
    'El guardián de los bosques que cuidan el agua.',
    'El oso de anteojos es el único oso de Sudamérica. Tiene manchas claras alrededor de los ojos que parecen gafas. '
        'Vive en los bosques andinos, los mismos que guardan el agua que luego llega a los ríos. Cuidar su hogar es cuidar nuestra agua.',
    SceneSpec.nature,
  ),
  _story(
    '🌧️',
    'Lluvias andinas',
    'Ciencia',
    'Por qué el río puede crecer en pocas horas.',
    'En las montañas que rodean Loja puede llover mucho en poco tiempo. Toda esa agua baja por las laderas y llega al río a la vez. '
        'Si el cauce está lleno de basura o sedimentos, el agua no cabe y se desborda. Por eso nunca hay que acercarse a la orilla durante lluvias fuertes.',
    SceneSpec.storm,
  ),
  _story(
    '🏞️',
    'Podocarpus: fábrica de agua',
    'Lugar',
    'Un parque nacional que alimenta los ríos de Loja.',
    'Cerca de Loja está el Parque Nacional Podocarpus. Sus bosques y páramos atrapan la humedad de las nubes y la convierten en pequeñas quebradas. '
        'Muchas de esas aguas llegan a la ciudad. Proteger el parque es proteger el agua que tomamos.',
    SceneSpec.valley,
  ),
];

/// "¿Sabías que…?" de la pantalla de bienvenida.
const welcomeFacts = <String>[
  '¿Sabías que los sauces nativos en el Río Malacatos actúan como esponjas gigantes protegiendo a Loja? 🌱💧',
  '¿Sabías que los ríos Malacatos y Zamora se unen en el norte de Loja y viajan hasta la Amazonía? 🌊',
  '¿Sabías que una sola botella en el río puede tardar cientos de años en desaparecer? ♻️',
  '¿Sabías que las truchas solo viven en aguas frías y limpias? 🐟',
  '¿Sabías que el bosque de Podocarpus guarda el agua que llega a Loja? 🌳',
];
