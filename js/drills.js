// Guía de ejercicios: explicación detallada de cada ejercicio y cómo leer una sesión.
// Cada serie se enlaza automáticamente con los ejercicios que menciona (o con el id que
// ponga el coach en "ejercicio").

export const EJERCICIOS = [
  {
    id: 'calentamiento',
    nombre: 'Calentamiento suave',
    detecta: (t) => /calentamiento|estilo libre a elecci/.test(t),
    para_que:
      'Subir las pulsaciones poco a poco, soltar los hombros y "encontrar" el agua antes de trabajar. Nadar fuerte en frío aumenta el riesgo de lesión de hombro y hace que el resto de la sesión salga peor.',
    como_se_hace: [
      'Empieza nadando crol muy despacio, como si pudieras seguir así una hora. "Estilo libre a elección" significa que puedes usar el estilo que quieras: si te apetece, mete algún largo de espalda o de braza.',
      'Mientras tienes la cara en el agua, suelta el aire de forma continua por la nariz y la boca (haz burbujas). Así, cuando giras la cabeza para respirar, solo tienes que coger aire, no soltar y coger a la vez.',
      'Haz brazadas largas y tranquilas, sin tirones. No mires el reloj para ir rápido: fíjate en que vas cómodo.',
      'Si a mitad notas que te has acelerado o te falta el aire, para 10-15 segundos en la pared y sigue más despacio.',
    ],
    claves: ['RPE 2-3: podrías ir hablando', 'Burbujas continuas bajo el agua', 'Hombros sueltos, sin prisa'],
    errores: [
      ['Empezar rápido porque te sientes bien', 'Los primeros 100 m deberían parecerte casi demasiado lentos.'],
      ['Aguantar el aire con la cara en el agua', 'Provoca ahogo y prisa al respirar. Suelta el aire siempre que la cara esté dentro.'],
    ],
  },
  {
    id: 'patada-lateral',
    nombre: 'Patada lateral (side kick)',
    detecta: (t) => /patada lateral|side ?kick/.test(t),
    para_que:
      'En crol el cuerpo no va plano: rota a un lado y a otro en cada brazada. Este ejercicio te enseña esa posición de lado, el equilibrio sobre un costado y a respirar girando la cabeza en vez de levantarla.',
    como_se_hace: [
      'Ponte las aletas. Empuja desde la pared y túmbate sobre tu costado derecho: el brazo derecho estirado hacia delante, por debajo de la superficie (unos 10-20 cm), con la palma mirando al fondo.',
      'El brazo izquierdo descansa pegado al cuerpo, con la mano sobre el muslo. El hombro izquierdo apunta al techo y queda fuera del agua.',
      'Apoya la cabeza sobre el brazo estirado, con la oreja derecha dentro del agua y la cara mirando al fondo de la piscina (no hacia delante). Tu cuerpo debe formar una línea recta desde la mano hasta los pies.',
      'Patalea con las piernas casi estiradas, moviéndolas desde la cadera, con un movimiento pequeño y continuo. Como estás de lado, la patada va hacia delante y hacia atrás respecto a tu tripa, no hacia arriba y abajo.',
      'Para respirar, gira la cabeza (y un poco el pecho) hacia el techo hasta que la boca salga del agua, coge aire y vuelve a mirar al fondo. No levantes la cabeza hacia delante.',
      'Al llegar a la pared cambia de lado: ahora tumbado sobre el costado izquierdo, con el brazo izquierdo estirado. "25 dcha + 25 izda" significa un largo con cada lado.',
    ],
    claves: ['Oreja dentro, apoyada en el brazo', 'Hombro de arriba fuera del agua', 'Patada pequeña desde la cadera'],
    errores: [
      ['La cadera y las piernas se hunden', 'Empuja suavemente el pecho y la axila del brazo estirado hacia el agua ("apoya el pecho"): las piernas suben solas.'],
      ['El brazo estirado va muy alto o fuera del agua', 'Debe ir sumergido, un poco por debajo de la cabeza, apuntando a la pared de enfrente.'],
      ['Doblar mucho las rodillas (patada de bicicleta)', 'Piernas largas y tobillos sueltos; la fuerza sale del muslo.'],
      ['Acabas tumbado boca abajo en vez de lado', 'Piensa en que el hombro de arriba apunte al techo todo el largo.'],
    ],
  },
  {
    id: 'catch-up',
    nombre: 'Catch-up (brazada de alcance)',
    detecta: (t) => /catch.?up|alcance/.test(t),
    para_que:
      'Alargar la brazada y aprender a que una mano espere delante mientras la otra tira. Mejora la extensión, el deslizamiento y el "agarre" del agua. Con snorkel no tienes que girar para respirar, así que te concentras solo en los brazos.',
    como_se_hace: [
      'Con el snorkel puesto, empuja desde la pared con los dos brazos estirados al frente, uno al lado del otro (separados el ancho de los hombros).',
      'Un brazo hace la brazada completa: tira hacia atrás por debajo del cuerpo hasta el muslo, sale del agua por encima y vuelve hacia delante. Mientras tanto, el otro brazo se queda quieto, estirado delante, esperando.',
      'Cuando la mano que vuelve llega delante y toca (o casi toca) la mano que esperaba, empieza a tirar la otra. Es como un relevo: una mano no sale hasta que llega la otra.',
      'Patada suave y continua todo el rato para que las piernas no se hundan durante la espera.',
      '"25 ejercicio + 25 nado": el primer largo lo haces de catch-up y el segundo nadando crol normal, intentando conservar la sensación de brazada larga.',
    ],
    claves: ['El brazo que espera, estirado y firme', 'Cabeza quieta, mirada al fondo', 'Cada mano entra en la línea de su hombro'],
    errores: [
      ['El brazo que espera se hunde', 'Mantenlo firme, unos 10-20 cm bajo la superficie, apuntando a la pared de enfrente.'],
      ['Las manos se cruzan por delante de la cabeza', 'Imagina dos raíles: cada mano entra delante de su propio hombro.'],
      ['Te paras y te hundes entre brazadas', 'No es una pausa larga: patea continuo y haz el relevo fluido.'],
    ],
  },
  {
    id: 'contar-brazadas',
    nombre: 'Nado contando brazadas',
    detecta: (t) => /contando brazadas|contar (las )?brazadas|cuenta (las )?brazadas/.test(t),
    para_que:
      'Medir tu eficiencia. Cuantas menos brazadas necesites para un largo sin ir más lento, más avanzas con cada una. Es el dato "Brazadas / largo" que apuntas en la app.',
    como_se_hace: [
      'Nada crol normal y cuenta cada vez que una mano entra en el agua: derecha = 1, izquierda = 2, derecha = 3… Cuenta desde la primera brazada después del impulso en la pared hasta que tocas la pared contraria.',
      'En el primer largo (25 m) nada normal y quédate con el número.',
      'En el segundo largo intenta hacer 1 o 2 brazadas menos: estira más el brazo delante antes de tirar, termina el empuje atrás hasta el muslo y deslízate un instante. No vale hacer trampa con un impulso más largo en la pared.',
      'Haz el impulso de pared igual en los dos largos para que la comparación sea justa.',
      'El número de un largo nadado con normalidad es el que apuntas en "Brazadas / largo" al registrar.',
    ],
    claves: ['Cuenta cada entrada de mano', 'Mismo impulso en la pared', 'Menos brazadas sin ir más lento'],
    errores: [
      ['Deslizar tanto que te paras', 'Menos brazadas no sirve si vas mucho más lento: busca el equilibrio.'],
      ['Patalear muy fuerte para compensar', 'Patada normal: lo que se trabaja es la brazada.'],
    ],
    extra:
      'Referencia orientativa en piscina de 25 m: principiante 22-28 brazadas, intermedio 17-21. Depende mucho de tu altura, así que compárate contigo mismo.',
  },
  {
    id: 'progresivos',
    nombre: 'Progresivos (suave → fuerte)',
    detecta: (t) => /progresiv/.test(t),
    para_que:
      'Activar el cuerpo antes de la serie principal subiendo la intensidad poco a poco, y aprender a cambiar de ritmo sin perder la técnica.',
    como_se_hace: [
      'En cada 50 m empieza muy suave y termina fuerte, acelerando poco a poco a lo largo de los dos largos.',
      'Como guía: primer largo de suave a medio (RPE 4-5); segundo largo de medio a fuerte, con los últimos 10-15 m rápidos pero controlados (RPE 7).',
      'Para acelerar, aumenta un poco la frecuencia de brazada y la patada, pero sin acortar la brazada ni levantar la cabeza.',
      'Descansa en la pared lo indicado (15") entre los dos 50.',
    ],
    claves: ['Suave → fuerte, sin saltos', 'Brazada igual de larga al ir rápido'],
    errores: [
      ['Ir fuerte desde el principio', 'Se tiene que notar la progresión: los primeros metros, suaves de verdad.'],
      ['Levantar la cabeza para respirar al acelerar', 'Respira girando, igual que en suave.'],
    ],
  },
  {
    id: 'serie-aerobica',
    nombre: 'Serie a ritmo constante (Z2, resistencia)',
    detecta: (t, s) => /ritmo constante/.test(t) || (/\bz2\b/.test(t) && s.distancia_m >= 200),
    para_que:
      'Es la parte más importante para el 70.3: aprender a nadar mucho rato seguido a un ritmo que puedes mantener. En carrera nadarás unos 40-45 minutos sin parar.',
    como_se_hace: [
      'Mira en la app el tiempo objetivo de cada repetición (por ejemplo, 6:54 – 7:06 para cada 300 m). Ese es tu rango: ni más rápido ni más lento.',
      'Sal de la pared tranquilo. El error típico es salir rápido en los primeros 100 m y llegar destrozado al final: los primeros 50 m tienen que parecerte fáciles.',
      'Nada con brazada larga y respiración regular. Mantén el mismo esfuerzo todo el rato: RPE 5-6, "cómodo pero trabajando". Podrías decir frases cortas.',
      'Ve contando largos: 300 m son 12 largos en piscina de 25 m. El Apple Watch los cuenta, pero conviene que lo lleves tú también.',
      'Al tocar la pared, mira el tiempo (en el reloj o en el reloj de la piscina) y recuérdalo. Descansa exactamente lo indicado (por ejemplo 30") y vuelve a salir.',
      'Intenta que todas las repeticiones salgan parecidas, con menos de 5-10 s de diferencia. Si la última sale igual o más rápida que la primera, lo has hecho perfecto.',
      'Al acabar la sesión, apunta los tiempos en la app → Registrar.',
    ],
    claves: ['Salir controlado', 'Todas las repeticiones iguales', 'RPE 5-6: frases cortas'],
    errores: [
      ['La primera repetición, demasiado rápida', 'Si vas por debajo del rango, frena: lo pagarás en la última.'],
      ['Alargar el descanso', 'El descanso corto es parte del entrenamiento de resistencia.'],
      ['Parar a mitad de una repetición', 'Si necesitas parar, baja el ritmo en vez de parar. Si aun así no llegas, el ritmo es demasiado alto: díselo al coach.'],
    ],
    extra:
      'Cómo medir el tiempo: con el Apple Watch en un entreno de "Natación en piscina", toca la pantalla al llegar a la pared para ver el tiempo. Otra opción es el reloj grande de la piscina: fíjate dónde está la aguja al salir y al llegar.',
  },
  {
    id: 'respiracion-bilateral',
    nombre: 'Respiración cada 3 (bilateral)',
    detecta: (t) => /cada 3|bilateral/.test(t),
    para_que:
      'Respirar alternando lados equilibra la brazada y la rotación. En el mar te permite respirar por el lado contrario a las olas o al sol, y ver a los otros nadadores. "Respirar cada 3 en el 2º" significa que en la segunda repetición respiras cada 3 brazadas.',
    como_se_hace: [
      'Cuenta las brazadas: 1 (derecha), 2 (izquierda), 3 (derecha) y respiras girando la cabeza hacia la derecha con esa tercera. Después 1, 2, 3 y respiras hacia la izquierda. Así vas alternando lados.',
      'Durante las dos brazadas sin respirar, suelta el aire de forma continua (burbujas por nariz y boca). Al girar solo tendrás que coger aire.',
      'Gira la cabeza junto con el cuerpo, con una oreja apoyada en el agua: una gafa dentro y otra fuera. La boca sale justo en el hueco que forma tu cabeza al avanzar. No la levantes.',
      'Vuelve a meter la cara en el agua antes de que el brazo que viene por encima entre delante.',
      'Si te ahogas, respira cada 2 en ese tramo y vuelve a intentarlo luego. Es normal que el lado "malo" cueste al principio.',
    ],
    claves: ['Suelta el aire bajo el agua', 'Una gafa dentro, otra fuera', 'Gira, no levantes la cabeza'],
    errores: [
      ['No te da tiempo a coger aire', 'Seguramente no soltaste antes. Burbujas continuas durante las brazadas sin respirar.'],
      ['Levantar la cabeza para respirar', 'Hunde las piernas y frena. Gira con el cuerpo.'],
      ['Respiración muy corta por el lado malo', 'Practica la patada lateral sobre ese lado: es la misma posición.'],
    ],
  },
  {
    id: 'pull',
    nombre: 'Pull (nadar con pull buoy)',
    detecta: (t, s) => /\bpull\b/.test(t) || (s.material.includes('pull-tabla') && !/patada/.test(t)),
    para_que:
      'Trabajar solo con los brazos. Fortalece la tracción y te hace sentir la posición del cuerpo con las piernas flotando, parecido a nadar con neopreno.',
    como_se_hace: [
      'Coloca el pull buoy (tu pull-tabla) entre los muslos, por encima de las rodillas, y apriétalo suavemente para que no se escape.',
      'No patalees: las piernas van juntas y relajadas, solo sujetando el pull.',
      'Nada crol centrándote en la brazada: la mano entra delante del hombro y se estira; después "agarra" el agua doblando el codo, que queda más alto que la mano, y empuja hacia atrás hasta el muslo.',
      'Gira el cuerpo desde la cadera en cada brazada. El pull te ayuda a notar si rotas o vas plano.',
      'Mantén la mirada al fondo. Si la cabeza sube, la cadera baja y el pull se va hacia la superficie.',
    ],
    claves: ['Pull entre los muslos, piernas quietas', 'Codo alto al agarrar el agua', 'Rotar desde la cadera'],
    errores: [
      ['Patalear con el pull puesto', 'Pierde el sentido del ejercicio: piernas quietas.'],
      ['La cadera serpentea de lado a lado', 'Aprieta un poco el abdomen y mete cada mano en la línea de su hombro.'],
    ],
  },
  {
    id: 'palas',
    nombre: 'Nadar con palas',
    detecta: (t, s) => /palas/.test(t) || s.material.includes('palas'),
    para_que:
      'Las palas aumentan la superficie de la mano: más fuerza en la tracción y una sensación muy clara de si "agarras" bien el agua. Úsalas con prudencia, porque cargan mucho el hombro.',
    como_se_hace: [
      'Mete los dedos en la goma central (normalmente índice y corazón, o solo el corazón) y, si la tiene, la muñeca en la goma de atrás. La pala debe quedar alineada con la mano.',
      'Entra en el agua suave, con la punta de los dedos primero, delante del hombro. No golpees el agua con la pala plana.',
      'Estira el brazo y empieza a tirar doblando el codo, manteniéndolo alto, para que la pala empuje el agua hacia atrás (no hacia abajo).',
      'Empuja hasta el muslo y saca la mano de canto, con el meñique hacia arriba.',
      'Brazada tranquila y sin forzar: con palas avanzas más sin apretar más.',
    ],
    claves: ['Entrada suave, punta de los dedos primero', 'Codo alto, empuja hacia atrás', 'Sin forzar'],
    errores: [
      ['Entrar con la pala plana o cruzando la línea del cuerpo', 'Es lo que más carga el hombro. Entrada delante del hombro, con la punta.'],
      ['Tirar hacia abajo con el brazo recto', 'Dobla el codo y empuja hacia atrás.'],
    ],
    seguridad:
      'Si notas un pinchazo o molestia en el hombro, quítate las palas y termina sin ellas. Apúntalo en el registro: la app vigila las molestias en las sesiones con palas. Empieza con pocos metros (100-200 por sesión) y aumenta poco a poco.',
  },
  {
    id: 'avistamiento',
    nombre: 'Avistamiento (sighting)',
    detecta: (t) => /avistamiento|sighting/.test(t),
    para_que:
      'En el mar no hay línea en el fondo: tienes que levantar la vista para ver la boya y no desviarte. Hacerlo bien te ahorra metros y energía en Cascais.',
    como_se_hace: [
      'Elige un objetivo al final de la calle que haga de boya: una botella en el borde, el reloj de la piscina o una bandera.',
      'Cada 6-8 brazadas, justo cuando un brazo empieza a tirar hacia atrás (te da apoyo), levanta la cabeza hacia delante lo mínimo para que solo los ojos salgan del agua: "ojos de cocodrilo". La boca sigue dentro.',
      'Mira al frente un instante, medio segundo, y localiza el objetivo.',
      'En vez de volver a bajar la cabeza al centro, gírala hacia un lado y respira normal en esa misma brazada. Así mirar y respirar son un solo movimiento.',
      'Sigue nadando normal. Si no has visto bien el objetivo, vuelve a mirar en el siguiente avistamiento, pero no levantes más la cabeza.',
      'Patea un poco más fuerte en el momento de mirar para que las piernas no se hundan.',
    ],
    claves: ['Solo los ojos fuera del agua', 'Mira al tirar, respira al girar', 'Rápido: medio segundo'],
    errores: [
      ['Levantar toda la cabeza y respirar mirando al frente', 'Las piernas se hunden y cansa muchísimo. Primero mira y después gira para respirar.'],
      ['Parar la brazada para mirar', 'El brazo sigue trabajando mientras miras.'],
      ['Mirar demasiado a menudo', 'Cada 6-8 brazadas basta en la piscina. En el mar, según lo recto que vayas.'],
    ],
  },
  {
    id: 'espalda',
    nombre: 'Espalda',
    detecta: (t) => /espalda/.test(t),
    para_que: 'Descansar el cuello y mover los hombros en sentido contrario al crol. Va muy bien para soltar al final de la sesión.',
    como_se_hace: [
      'Túmbate boca arriba con las orejas dentro del agua y la mirada al techo. Lleva la cadera alta, cerca de la superficie, como si estuvieras tumbado en la cama.',
      'Patada continua y suave desde la cadera, con las rodillas sin salir del agua.',
      'Brazos alternos: un brazo sale del agua recto junto al muslo (primero el pulgar), pasa por encima de ti y entra detrás de su hombro con el meñique primero. Bajo el agua empuja hacia los pies.',
      'Gira un poco los hombros con cada brazada.',
      'Cuidado con la pared: en casi todas las piscinas hay banderines a 5 m del final. Cuando los veas, cuenta las brazadas que te quedan (suelen ser 3-5) para no darte con la cabeza.',
    ],
    claves: ['Orejas dentro, mirada al techo', 'Cadera arriba', 'Banderines = 5 m a la pared'],
    errores: [
      ['Ir "sentado", con la cadera baja', 'Saca un poco la tripa hacia el techo.'],
      ['Levantar la cabeza para mirar adelante', 'Hunde las piernas. Usa los banderines como referencia.'],
    ],
  },
  {
    id: 'vuelta-calma',
    nombre: 'Vuelta a la calma',
    detecta: (t) => /vuelta a la calma|enfriamiento|\bcalma\b/.test(t),
    para_que: 'Bajar pulsaciones y soltar los músculos después del trabajo. Ayuda a llegar mejor a la siguiente sesión.',
    como_se_hace: [
      'Nada muy suave, RPE 2-3, sin mirar el reloj. Es lo más suave de toda la sesión.',
      'Brazada larga y relajada. Respira cuando te apetezca: cada 2 está bien.',
      '"Alternando 25 espalda / 25 libre": un largo de espalda, otro de crol, y así hasta completar la distancia.',
      'Al salir del agua, estira suavemente hombros, pecho y espalda durante 2-3 minutos.',
    ],
    claves: ['Lo más suave de la sesión', 'Soltar los hombros'],
    errores: [['Aprovechar para meter metros rápidos', 'Aquí no se gana nada yendo rápido.']],
  },
  {
    id: 'patada-tabla',
    nombre: 'Patada con tabla',
    detecta: (t, s) => /patada/.test(t) && !/lateral/.test(t) && (/tabla/.test(t) || s.material.some((m) => /tabla/.test(m))),
    para_que:
      'Fortalecer la patada y mejorar la flexibilidad del tobillo. En triatlón la patada importa menos (guardas piernas para la bici y el neopreno te hace flotar), por eso el coach la reduce.',
    como_se_hace: [
      'Sujeta la tabla por el extremo más alejado con los brazos estirados, o apoya los antebrazos encima.',
      'Mete la cara en el agua mirando al fondo y respira levantando la barbilla o girando la cabeza a un lado. Ir con la cabeza siempre fuera carga el cuello y hunde la cadera.',
      'Patalea desde la cadera con las piernas casi rectas y los tobillos sueltos, con las puntas de los pies estiradas. Los pies apenas rompen la superficie.',
      'Patada pequeña y rápida, no grande y lenta.',
    ],
    claves: ['La fuerza sale del muslo', 'Tobillos sueltos, puntas estiradas', 'Patada pequeña'],
    errores: [
      ['Patada de bicicleta, con las rodillas muy dobladas', 'Piernas largas: la rodilla se dobla solo un poco.'],
      ['Cabeza fuera todo el rato', 'Hunde la cadera y carga el cuello. Cara dentro y sácala solo para respirar.'],
    ],
  },
  {
    id: 'aletas',
    nombre: 'Uso de aletas',
    detecta: (t, s) => s.material.includes('aletas') || /aletas/.test(t),
    para_que: 'Dan propulsión y elevan las piernas para que puedas concentrarte en la técnica durante los ejercicios.',
    como_se_hace: [
      'Mójate los pies y las aletas antes de ponértelas: entran mejor y rozan menos.',
      'Patalea igual que sin aletas: desde la cadera, rodillas casi rectas y tobillos sueltos. No hagas una patada grande y lenta.',
      'Con aletas vas más rápido: no te dejes llevar por la velocidad, el objetivo es la técnica del ejercicio.',
    ],
    claves: ['Patada desde la cadera', 'La velocidad no es el objetivo'],
    errores: [['Doblar mucho las rodillas', 'Con aletas se nota más: piernas largas.']],
  },
  {
    id: 'snorkel',
    nombre: 'Snorkel frontal',
    detecta: (t, s) => s.material.includes('snorkel') || /snorkel/.test(t),
    para_que: 'Te quita la necesidad de girar la cabeza para respirar, así que puedes concentrarte en los brazos, la posición del cuerpo y en mantener la cabeza quieta.',
    como_se_hace: [
      'Ajusta la goma para que, nadando con la mirada al fondo, el tubo quede vertical por delante de la frente.',
      'Muerde suavemente la boquilla y respira por la boca con calma: inspiraciones y espiraciones largas.',
      'Mantén la cabeza quieta mirando al fondo. Si la levantas o la giras, el tubo se inclina y entra agua.',
      'Si entra agua, sopla fuerte y corto por el tubo para expulsarla.',
      'En la pared, al principio para, gira y vuelve a salir: dar la voltereta con snorkel mete agua por el tubo.',
    ],
    claves: ['Cabeza quieta, mirada al fondo', 'Respira lento y largo'],
    errores: [['Levantar la cabeza', 'Entra agua por el tubo y pierdes la posición.']],
  },
  {
    id: 'series-umbral',
    nombre: 'Series de umbral (Z4, ritmo CSS)',
    detecta: (t) => /umbral|\bz4\b/.test(t) && !/z2-z4/.test(t),
    para_que:
      'Subir tu velocidad sostenible, el CSS. Son exigentes: es un ritmo que podrías mantener unos 20-30 minutos.',
    como_se_hace: [
      'Nada cada repetición (por ejemplo 100 m) al ritmo objetivo que te muestra la app, más o menos tu CSS.',
      'El descanso es corto (15-20") y no da para recuperar del todo. Es así a propósito.',
      'Intenta que todas las repeticiones salgan al mismo ritmo. Esfuerzo RPE 7-8: respiración fuerte, solo palabras sueltas.',
      'Si en dos repeticiones seguidas vas más de 3-4 s por encima del objetivo, añade 5" al descanso.',
    ],
    claves: ['Todas iguales', 'RPE 7-8', 'Descanso corto a propósito'],
    errores: [['Salir a tope en la primera', 'El ritmo objetivo es el techo, no el suelo.']],
  },
  {
    id: 'sprint',
    nombre: 'Velocidad (Z5)',
    detecta: (t) => /sprint|velocidad|\bz5\b/.test(t),
    para_que: 'Mejorar la potencia y la frecuencia de brazada. Ayuda para la salida de carrera y para coger un grupo.',
    como_se_hace: [
      'Distancias cortas (25-50 m) muy rápidas, RPE 9.',
      'Descanso largo: tienes que recuperar casi del todo antes de la siguiente.',
      'Brazada rápida pero completa: entra delante y termina atrás.',
      'Respira menos de lo normal, pero sin aguantar el aire.',
    ],
    claves: ['Rápido y completo', 'Recupera del todo'],
    errores: [['Brazadas cortas y caóticas', 'Velocidad con técnica, si no no sirve.']],
  },
  {
    id: 'flotacion',
    nombre: 'Flotación y deslizamiento (posición en flecha)',
    detecta: (t) => /flotaci|deslizamiento|flecha|streamline/.test(t),
    para_que: 'Aprender a ir horizontal y alineado en el agua. Es la base de todo: cuanto más plano y estirado vas, menos te frenas.',
    como_se_hace: [
      'De pie en la pared, coge aire, mete la cara y empuja con los dos pies.',
      'Brazos estirados por delante, una mano encima de la otra, con la cabeza entre los brazos (las orejas tapadas por los bíceps) y la mirada al fondo.',
      'Cuerpo largo y firme, piernas juntas y puntas de los pies estiradas. No muevas nada y deslízate hasta casi pararte.',
      'Suelta el aire poco a poco por la nariz. Fíjate en si las piernas se hunden: si es así, "apoya" un poco más el pecho en el agua.',
    ],
    claves: ['Cabeza entre los brazos', 'Cuerpo largo y firme', 'Apoya el pecho'],
    errores: [['Mirar hacia delante', 'Al levantar la cabeza bajan las piernas. Mira al fondo.']],
  },
  {
    id: 'dedos-arrastrados',
    nombre: 'Dedos arrastrados (fingertip drag)',
    detecta: (t) => /dedos arrastr|arrastrando (los )?dedos|fingertip|cremallera|zipper/.test(t),
    para_que: 'Aprender a recobrar el brazo con el codo alto y relajado, cerca del cuerpo, cargando menos el hombro.',
    como_se_hace: [
      'Nada crol y, en la fase en que el brazo vuelve por encima del agua, deja que las puntas de los dedos rocen la superficie todo el camino, desde la cadera hasta delante de la cabeza.',
      'El codo va alto, apuntando al techo, y la mano cuelga relajada debajo de él.',
      'Variante "cremallera": el pulgar sube rozando el costado del cuerpo, como si cerraras una cremallera desde la cadera hasta la axila.',
    ],
    claves: ['Codo alto, mano relajada', 'Brazo cerca del cuerpo'],
    errores: [['Brazo recto y lejos del cuerpo', 'Es lo contrario de lo que se busca: dobla el codo.']],
  },
  {
    id: 'punos',
    nombre: 'Nado con puños cerrados',
    detecta: (t) => /puño/.test(t),
    para_que: 'Al cerrar la mano tienes que usar el antebrazo para avanzar. Te enseña a agarrar el agua con todo el brazo, y al abrir la mano notarás mucho más apoyo.',
    como_se_hace: [
      'Nada crol con los puños cerrados (sin apretar fuerte).',
      'Dobla el codo pronto y empuja el agua hacia atrás con el antebrazo vertical, como si te apoyaras en un barril.',
      'Normalmente se hace 25 con puños y 25 con la mano abierta, para notar la diferencia.',
    ],
    claves: ['Antebrazo vertical', 'Codo alto'],
    errores: [['Brazo recto empujando hacia abajo', 'Dobla el codo y empuja hacia atrás.']],
  },
  {
    id: 'un-brazo',
    nombre: 'Crol a un brazo',
    detecta: (t) => /un brazo|single.?arm/.test(t),
    para_que: 'Aislar un brazo para trabajar la brazada, la rotación y la coordinación de la respiración con ese brazo.',
    como_se_hace: [
      'Un brazo se queda estirado delante (o pegado al costado, en la versión más difícil). El otro hace brazadas completas.',
      'Respira hacia el lado del brazo que trabaja, girando con la brazada.',
      'Rota el cuerpo con cada brazada aunque solo se mueva un brazo.',
      'Normalmente: 25 con el derecho y 25 con el izquierdo.',
    ],
    claves: ['Rotar aunque trabaje un brazo', 'Brazo quieto bien estirado'],
    errores: [['Ir plano sin rotar', 'La cadera gira con cada brazada.']],
  },
  {
    id: 'rotacion-636',
    nombre: 'Rotación 6-3-6',
    detecta: (t) => /6-3-6|6 patadas|rotaci/.test(t),
    para_que: 'Unir la patada lateral con la brazada: aprender a rotar de un lado al otro con cada brazada, que es como se nada el crol bien hecho.',
    como_se_hace: [
      'Empieza en posición de patada lateral sobre un costado (ver "Patada lateral") y da 6 patadas.',
      'Haz 3 brazadas de crol, cambiando de lado con cada una, y quédate de lado sobre el costado contrario.',
      'Da otras 6 patadas de lado, respira si lo necesitas, y repite.',
    ],
    claves: ['De lado en cada pausa', 'La rotación sale de la cadera'],
    errores: [['Quedarte boca abajo en las pausas', 'Hombro de arriba fuera del agua.']],
  },
  {
    id: 'remada',
    nombre: 'Remada (sculling)',
    detecta: (t) => /remada|scull/.test(t),
    para_que: 'Desarrollar la sensibilidad de las manos: notar la presión del agua, que es la base de un buen agarre.',
    como_se_hace: [
      'Boca abajo, con los brazos estirados delante y un pull buoy entre las piernas (o patada suave).',
      'Mueve las manos hacia fuera y hacia dentro (como si untaras mantequilla), dibujando un 8 tumbado, con las palmas cambiando de inclinación.',
      'Busca notar presión en las palmas: avanzarás despacio, y es normal.',
    ],
    claves: ['Notar presión en la palma', 'Movimiento pequeño'],
    errores: [['Movimientos grandes con los brazos', 'Solo se mueven antebrazos y manos.']],
  },
  {
    id: 'viraje',
    nombre: 'Viraje abierto (girar en la pared)',
    detecta: (t) => /viraje/.test(t),
    para_que: 'Girar en la pared rápido y sin perder el ritmo de la respiración. El viraje abierto es más sencillo que la voltereta y te deja respirar.',
    como_se_hace: [
      'Llega a la pared con el brazo estirado y toca con una mano.',
      'Encoge las rodillas hacia el pecho y gira el cuerpo de lado, llevando los pies a la pared.',
      'Respira mientras giras. La mano que tocó pasa por encima de la cabeza hacia delante y se une a la otra bajo el agua.',
      'Empuja con los pies de lado, en flecha, y ve girando hasta quedar boca abajo mientras te deslizas.',
      'Empieza a nadar cuando notes que pierdes velocidad.',
    ],
    claves: ['Rodillas al pecho', 'Empuja en flecha'],
    errores: [['Quedarte agarrado a la pared', 'El giro tiene que ser continuo.']],
  },
];

export const byId = (id) => EJERCICIOS.find((e) => e.id === id);

/** Ejercicios que corresponden a una serie: los que indique el coach o los detectados en el texto. */
export function drillsForSerie(serie, bloque) {
  if (serie.ejercicio) {
    const ids = Array.isArray(serie.ejercicio) ? serie.ejercicio : [serie.ejercicio];
    return ids.map(byId).filter(Boolean);
  }
  const text = `${bloque?.nombre || ''} ${serie.descripcion || ''} ${serie.zona || ''}`.toLowerCase();
  const found = EJERCICIOS.filter((e) => {
    try {
      return e.detecta(text, serie);
    } catch {
      return false;
    }
  });
  // El material va después de los ejercicios técnicos; el calentamiento solo si no hay otro ejercicio.
  const mat = ['aletas', 'snorkel'];
  const main = found.filter((e) => !mat.includes(e.id));
  const rest = found.filter((e) => mat.includes(e.id));
  const cleaned = main.length > 1 ? main.filter((e) => e.id !== 'calentamiento') : main;
  cleaned.sort((a, b) => (b.id === 'vuelta-calma') - (a.id === 'vuelta-calma'));
  return [...cleaned, ...rest];
}

/** Explicación propia del coach normalizada (objeto con listas). */
export function coachExplanation(serie) {
  const e = serie.explicacion;
  if (!e) return null;
  if (typeof e === 'string') return { como_se_hace: [e], claves: [], errores: [] };
  const list = (v) => (Array.isArray(v) ? v : v ? [v] : []);
  return {
    objetivo: e.objetivo || e.para_que || '',
    como_se_hace: list(e.como_se_hace || e.pasos),
    claves: list(e.claves),
    errores: list(e.errores).map((x) => (Array.isArray(x) ? x : typeof x === 'object' ? [x.error, x.correccion] : [x, ''])),
    notas: e.notas || '',
  };
}

// ---------- Cómo leer una sesión ----------

export const GLOSARIO = [
  ['Largo', 'Un recorrido de la piscina: 25 m. 50 m son ida y vuelta (2 largos), 100 m son 4 largos, 300 m son 12 largos.'],
  ['3 × 300', 'Tres repeticiones de 300 m, con el descanso indicado entre una y otra. Total: 900 m.'],
  ['Descanso 15"', 'Paras en la pared 15 segundos antes de empezar la siguiente repetición. " = segundos y \' = minutos.'],
  ['Ritmo /100', 'Lo que tardarías en nadar 100 m a ese ritmo. Por ejemplo, 2:20/100 equivale a 300 m en 7:00. La app ya te calcula el tiempo objetivo de cada repetición.'],
  ['Estilo libre', 'En la práctica, crol. "A elección" quiere decir que puedes usar el estilo que quieras.'],
  ['25 dcha + 25 izda', 'Un largo con el lado (o brazo) derecho y otro con el izquierdo.'],
  ['25 ejercicio + 25 nado', 'Un largo haciendo el ejercicio técnico y el siguiente nadando normal, intentando aplicar lo que has notado.'],
  ['Pull-tabla', 'Tu pull buoy 2 en 1: entre los muslos sirve para hacer pull (solo brazos) y, sujeto con las manos, como tabla de patada.'],
  ['Serie principal', 'La parte más importante de la sesión. Es la que tiene un recuadro azul en la app: apunta los tiempos de cada repetición.'],
  ['CSS', 'Critical Swim Speed: tu ritmo de umbral, el más rápido que podrías mantener unos 30 minutos. Sale del test 400 + 200 y la app calcula tus zonas a partir de él.'],
];

export const RPE_ESCALA = [
  ['1-2', 'Muy fácil', 'Podrías seguir indefinidamente. Respiración normal.'],
  ['3-4', 'Fácil', 'Respiración tranquila; podrías mantener una conversación.'],
  ['5-6', 'Moderado', 'Cómodo pero trabajando. Podrías decir frases cortas.'],
  ['7', 'Duro', 'Respiración fuerte. Solo palabras sueltas.'],
  ['8', 'Muy duro', 'Lo aguantas unos pocos minutos.'],
  ['9', 'Casi máximo', 'Solo unos segundos o un largo.'],
  ['10', 'Máximo', 'No podrías ir más rápido.'],
];

export const ZONA_SENSACION = {
  Z1: 'RPE 2-3. Muy suave, podrías ir hablando. Calentamiento, ejercicios técnicos y vuelta a la calma.',
  Z2: 'RPE 4-6. Cómodo pero trabajando; frases cortas. Es el ritmo de la resistencia y la base del plan.',
  Z3: 'RPE 6-7. Algo exigente y sostenido. Se parece al ritmo de carrera.',
  Z4: 'RPE 7-8. Duro, solo palabras sueltas. Tu umbral (CSS).',
  Z5: 'RPE 9. Muy rápido, solo para distancias cortas.',
};
