// Auto-curated scientific exercise catalog expansion (zero generated images).
// Includes user's full calisthenics/home catalog + gym machines, cables, Smith,
// barbell, dumbbell, kettlebell, plyometric, cardio & mobility movements.
// MET values aligned to Ainsworth Compendium 2024.
import 'training_set.dart';

const List<Exercise> extraExercises = [
  Exercise(
    'Skip_Rope_Toes',
    'Salta soga o en puntas',
    Muscle.calves,
    'Calentamiento',
    [Muscle.quads, Muscle.core],
    [
      'Mantén codos pegados y muñecas sueltas.',
      'Rebota ligero sobre el metatarso sin golpear talones.',
    ],
  ),
  Exercise(
    'Towel_Shoulder_Rotations',
    'Rotaciones con toalla',
    Muscle.shoulders,
    'Calentamiento',
    [Muscle.upperBack, Muscle.chest],
    [
      'Sujeta una toalla tensa más ancha que los hombros.',
      'Lleva los brazos arriba y atrás con codos rectos.',
    ],
  ),
  Exercise(
    'Wall_Slides_Mobility',
    'Wall Slides en pared',
    Muscle.upperBack,
    'Calentamiento',
    [Muscle.shoulders, Muscle.traps],
    [
      'Apoya sacro, dorsal y nuca contra la pared.',
      'Desliza antebrazos hacia arriba sin despegar costillas.',
    ],
  ),
  Exercise(
    'Pushup_Plus_Serratus',
    'Push-Up Plus (serrato)',
    Muscle.chest,
    'Calentamiento',
    [Muscle.shoulders, Muscle.upperBack],
    [
      'Mantén brazos rectos en posición de plancha.',
      'Protrae las escápulas empujando el suelo al máximo.',
    ],
  ),
  Exercise(
    'Hip_Swings_Dynamic',
    'Balanceos de cadera',
    Muscle.glutes,
    'Calentamiento',
    [Muscle.hamstrings, Muscle.adductors],
    [
      'Apoya una mano y balancea la pierna adelante/atrás o lateral.',
      'Incrementa amplitud de forma progresiva sin dolor.',
    ],
  ),
  Exercise(
    'Ankle_Mobility_Wall',
    'Movilidad de tobillo en pared',
    Muscle.calves,
    'Calentamiento',
    [Muscle.quads],
    [
      'Coloca la punta del pie a 8–10 cm de la pared.',
      'Empuja la rodilla al frente sin despegar el talón.',
    ],
  ),
  Exercise(
    'Lunge_Squat_Mobility_Flow',
    'Zancada con sentadilla de movilidad',
    Muscle.quads,
    'Calentamiento',
    [Muscle.glutes, Muscle.hamstrings, Muscle.adductors],
    [
      'Da una zancada profunda abriendo la cadera y pasa a sentadilla profunda.',
      'Pausa 2 s abajo con pecho alto y talones apoyados.',
    ],
  ),
  Exercise(
    'Chair_Elevated_Pike_Pushup',
    'Flexiones en pica (pies en silla)',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.triceps, Muscle.traps, Muscle.upperBack],
    [
      'Apoya los pies en una silla firme formando una V invertida vertical.',
      'Baja la frente frente a las manos con codos a 45° y empuja recto.',
    ],
  ),
  Exercise(
    'Decline_Backpack_Pushup',
    'Flexiones declinadas (silla + mochila)',
    Muscle.chest,
    'Mochila',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Coloca una mochila ajustada en la espalda y pies en silla estable.',
      'Desciende controlado en 3 s hasta casi rozar el suelo.',
    ],
  ),
  Exercise(
    'Pseudo_Planche_Pushup',
    'Flexiones Pseudo-Planche en piso',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.chest, Muscle.biceps, Muscle.core],
    [
      'Rota las manos hacia afuera y lleva hombros por delante de las muñecas.',
      'Mantén escápulas protraídas y cuerpo recto durante todo el empuje.',
    ],
  ),
  Exercise(
    'Chair_Bodyweight_Skullcrusher',
    'Skullcrushers corporales en silla',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.core, Muscle.shoulders],
    [
      'Apoya las manos al ancho de hombros en el borde de una silla estable.',
      'Flexiona solo los codos bajando la frente hacia el asiento y extiende.',
    ],
  ),
  Exercise(
    'Chair_Dips_Backpack',
    'Fondos en silla con mochila',
    Muscle.triceps,
    'Mochila',
    [Muscle.chest, Muscle.shoulders],
    [
      'Coloca la mochila firme sobre los muslos y manos detrás en la silla.',
      'Baja verticalmente pegando la espalda al borde hasta 90° de codo.',
    ],
  ),
  Exercise(
    'Diamond_Pushup_Pause',
    'Flexiones Diamante (pausa 1 s)',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.chest, Muscle.shoulders],
    [
      'Une índices y pulgares bajo el esternón formando un diamante.',
      'Baja en 3 s, pausa 1 s sin apoyar el pecho y extiende completo.',
    ],
  ),
  Exercise(
    'Seated_Chair_Shoulder_Press',
    'Press militar sentado en silla',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps, Muscle.core],
    [
      'Espalda recta sin recostarte, abdomen duro y mancuernas a la altura del mentón.',
      'Empuja vertical hasta alinear bíceps junto a las orejas.',
    ],
  ),
  Exercise(
    'Band_Dumbbell_Lateral_Dropset',
    'Elevaciones laterales (banda/mancuernas)',
    Muscle.shoulders,
    'Ligas',
    [Muscle.traps],
    [
      'Eleva brazos en ligero plano escapular (30° adelante) hasta altura de hombros.',
      'Controla la bajada de 3 s manteniendo hombros lejos de las orejas.',
    ],
  ),
  Exercise(
    'Front_Raise_Loaded',
    'Elevaciones frontales (mancuerna/mochila)',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.chest],
    [
      'Mantén torso firme y eleva brazos rectos hasta altura de los ojos.',
      'Baja lento sin balanceo de cadera.',
    ],
  ),
  Exercise(
    'Band_Bar_Tricep_Pushdown',
    'Extensión de tríceps con banda en barra',
    Muscle.triceps,
    'Ligas',
    [],
    [
      'Fija la banda arriba y pega los codos a las costillas.',
      'Extiende por completo hacia abajo apretando 1 s.',
    ],
  ),
  Exercise(
    'Overhead_Goblet_Tricep_Ext',
    'Copa tríceps tras nuca',
    Muscle.triceps,
    'Mancuernas',
    [Muscle.core],
    [
      'Sujeta la mancuerna o mochila a dos manos detrás de la cabeza.',
      'Mantén codos cerrados y extiende hacia el techo apretando fuerte.',
    ],
  ),
  Exercise(
    'Archer_Floor_Pushup',
    'Flexiones Arquero en piso',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps, Muscle.core],
    [
      'Separa las manos bastante más allá de los hombros.',
      'Baja cargando el 80 % del peso en un brazo mientras el otro se estira.',
    ],
  ),
  Exercise(
    'Hindu_Dive_Bomber_Pushup',
    'Flexiones Hindú / Dive Bomber',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.chest, Muscle.triceps, Muscle.core, Muscle.lowerBack],
    [
      'Parte de V invertida, roza nariz y pecho bajando raso y extiende en cobra.',
      'Regresa invirtiendo el arco o manteniendo flujo continuo.',
    ],
  ),
  Exercise(
    'Wall_Handstand_Hold',
    'Wall Handstand / Pica contra pared',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.triceps, Muscle.traps, Muscle.core],
    [
      'Camina con pies por la pared manteniendo el abdomen duro y pelvis neutra.',
      'Empuja firme contra el suelo alargando los hombros hacia las orejas.',
    ],
  ),
  Exercise(
    'Tricep_Kickback_Band_DB',
    'Patada de tríceps (banda/mancuerna)',
    Muscle.triceps,
    'Mancuernas',
    [Muscle.shoulders],
    [
      'Inclina el torso a 45° con codo fijo por encima del costado.',
      'Extiende el antebrazo atrás sosteniendo 1–2 s en pico de contracción.',
    ],
  ),
  Exercise(
    'Explosive_Plyo_Pushup',
    'Flexiones pliométricas explosivas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps, Muscle.core],
    [
      'Desciende controlado y empuja con máxima aceleración despegando manos.',
      'Amortigua cayendo con codos suaves al aterrizar.',
    ],
  ),
  Exercise(
    'Tiger_Bend_Pushup',
    'Tiger Bend push-ups',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.shoulders, Muscle.chest, Muscle.core],
    [
      'Desde flexión diamante o pica, baja los antebrazos al suelo.',
      'Extiende simultáneamente volviendo a palmas sin mover la cadera.',
    ],
  ),
  Exercise(
    'Floor_Pike_Pushup',
    'Flexiones en pica en piso',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.triceps, Muscle.traps],
    [
      'Forma una V invertida alta con talones elevados y cabeza neutra.',
      'Baja la coronilla delante de las manos con codos a 45° y empuja.',
    ],
  ),
  Exercise(
    'Table_Inverted_Row_Pronated',
    'Remo invertido prono bajo mesa',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.biceps, Muscle.forearms],
    [
      'Sujeta el borde de una mesa firme en agarre prono más ancho que hombros.',
      'Sube el pecho al borde apretando escápulas y baja lento.',
    ],
  ),
  Exercise(
    'Table_Inverted_Row_Supinated',
    'Remo invertido supino bajo mesa',
    Muscle.lats,
    'Peso corporal',
    [Muscle.biceps, Muscle.upperBack, Muscle.forearms],
    [
      'Agarra el borde de la mesa con palmas mirando hacia ti.',
      'Tira con los codos pegados llevando el esternón hacia el borde.',
    ],
  ),
  Exercise(
    'Door_Towel_Row',
    'Remo con toalla en marco de puerta',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.biceps, Muscle.forearms],
    [
      'Asegura una toalla firme en un marco/picaporte resistente.',
      'Inclínate atrás con cuerpo recto y jala el pecho hasta las manos.',
    ],
  ),
  Exercise(
    'Floor_YWT_Raises',
    'Elevaciones Y-W-T en piso',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.traps, Muscle.shoulders],
    [
      'Boca abajo con frente neutra, forma Y, luego W y luego T con pulgares arriba.',
      'Aprieta omóplatos abajo y atrás sin levantar el cuello.',
    ],
  ),
  Exercise(
    'Towel_Stepped_Curl',
    'Curl con toalla pisada',
    Muscle.biceps,
    'Peso corporal',
    [Muscle.forearms],
    [
      'Pisa el centro de una toalla y sujeta ambos extremos con palmas arriba.',
      'Flexiona generando resistencia constante con los pies en todo el rango.',
    ],
  ),
  Exercise(
    'Backpack_DB_Shrugs',
    'Encogimientos de trapecio (mochila/mancuernas)',
    Muscle.traps,
    'Mochila',
    [Muscle.forearms],
    [
      'Mantén brazos extendidos y espalda erguida.',
      'Eleva hombros recto arriba con pausa de 2 s y baja estirando completo.',
    ],
  ),
  Exercise(
    'Band_Assisted_Pullups',
    'Dominadas pronas con banda',
    Muscle.lats,
    'Ligas',
    [Muscle.upperBack, Muscle.biceps, Muscle.core],
    [
      'Pisa o coloca la rodilla en la banda anclada a la barra.',
      'Inicia deprimiendo escápulas y sube hasta pasar la barbilla.',
    ],
  ),
  Exercise(
    'Negative_Pullups',
    'Dominadas negativas controladas',
    Muscle.lats,
    'Peso corporal',
    [Muscle.upperBack, Muscle.biceps, Muscle.forearms],
    [
      'Sube con ayuda de silla hasta la barbilla arriba de la barra.',
      'Desciende en 4–5 segundos continuos hasta extensión total.',
    ],
  ),
  Exercise(
    'Chair_One_Arm_Row',
    'Remo a 1 mano en silla',
    Muscle.lats,
    'Mancuernas',
    [Muscle.upperBack, Muscle.biceps, Muscle.core],
    [
      'Apoya mano y rodilla contraria en silla estable manteniendo columna neutra.',
      'Lleva el codo hacia la cadera sin rotar el tronco.',
    ],
  ),
  Exercise(
    'Band_Face_Pull_Home',
    'Face Pull con banda',
    Muscle.upperBack,
    'Ligas',
    [Muscle.shoulders, Muscle.traps],
    [
      'Ancla la banda a la altura de la cara y tira separando los extremos.',
      'Lleva pulgares atrás haciendo rotación externa con pausa de 2 s.',
    ],
  ),
  Exercise(
    'Hammer_Curl_DB',
    'Curl Martillo con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Palmas enfrentadas (agarre neutro) durante todo el recorrido.',
      'Flexiona manteniendo codos quietos para enfocar braquial y braquiorradial.',
    ],
  ),
  Exercise(
    'Zottman_Curl_DB',
    'Curl Zottman con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Sube en supinación (palmas arriba) y rota arriba a pronación.',
      'Desciende lento en 3 s con palmas abajo fortaleciendo el antebrazo.',
    ],
  ),
  Exercise(
    'Towel_Pronated_Curl',
    'Curl prono con toalla pisada (braquial)',
    Muscle.forearms,
    'Peso corporal',
    [Muscle.biceps],
    [
      'Sujeta la toalla con palmas hacia abajo y codos pegados al cuerpo.',
      'Resiste con el pie mientras subes y bajas despacio.',
    ],
  ),
  Exercise(
    'Seated_Concentration_Curl',
    'Curl concentrado en silla',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Apoya el tríceps en la cara interna del muslo con brazo extendido.',
      'Flexiona apretando el bíceps sin despegar el codo del muslo.',
    ],
  ),
  Exercise(
    'Elevated_Table_Inverted_Row',
    'Remo bajo mesa (pies en silla)',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.biceps, Muscle.core],
    [
      'Apoya talones en una silla dejando el cuerpo paralelo al piso.',
      'Tira con pecho hacia el borde manteniendo glúteos y abdomen firmes.',
    ],
  ),
  Exercise(
    'Floor_Towel_Pullup',
    'Floor Pull-Up con toalla en piso',
    Muscle.lats,
    'Peso corporal',
    [Muscle.upperBack, Muscle.biceps, Muscle.core],
    [
      'Acuéstate boca abajo sobre piso liso sosteniendo un apoyo o toalla.',
      'Desliza el pecho adelante jalando con codos pegados al costado.',
    ],
  ),
  Exercise(
    'Superman_Swimmers_Floor',
    'Superman Swimmers en piso',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lowerBack, Muscle.glutes, Muscle.shoulders],
    [
      'Boca abajo con pecho ligeramente elevado, lleva brazos desde frente hasta cadera.',
      'Aprieta escápulas atrás en cada brazada sin mirar hacia arriba.',
    ],
  ),
  Exercise(
    'Towel_Supinated_Curl',
    'Curl supino con toalla o mochila',
    Muscle.biceps,
    'Mochila',
    [Muscle.forearms],
    [
      'Agarre supino bajo la correa de mochila o extremos de toalla.',
      'Sube con pausa de 1 s arriba y desciende en 3 s.',
    ],
  ),
  Exercise(
    'Towel_Wring_Isometric',
    'Estrujado de toalla (agarre)',
    Muscle.forearms,
    'Peso corporal',
    [],
    [
      'Enrolla una toalla gruesa y aprieta en torsión máxima constante.',
      'Alterna el sentido de giro a mitad de serie.',
    ],
  ),
  Exercise(
    'Fist_Plank_Hold',
    'Plancha sobre puños',
    Muscle.forearms,
    'Peso corporal',
    [Muscle.core, Muscle.shoulders],
    [
      'Apoya los dos primeros nudillos con muñecas perfectamente rectas.',
      'Sostén retroversión pélvica y escápulas firmes durante el intervalo.',
    ],
  ),
  Exercise(
    'Band_Negative_Chinups',
    'Chin-Ups con banda o negativas',
    Muscle.lats,
    'Ligas',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Agarre supino al ancho de hombros usando banda o fase negativa lenta.',
      'Lleva el pecho alto hacia la barra apretando bíceps y dorsales.',
    ],
  ),
  Exercise(
    'Standing_Bent_Over_Backpack_Row',
    'Remo inclinado de pie (mochila/mancuernas)',
    Muscle.upperBack,
    'Mochila',
    [Muscle.lats, Muscle.lowerBack, Muscle.biceps],
    [
      'Bisagra de cadera a 45° con columna neutra.',
      'Tira hacia el ombligo juntando escápulas y controla la bajada.',
    ],
  ),
  Exercise(
    'Band_Straight_Arm_Pulldown',
    'Jalón dorsal recto con banda en barra',
    Muscle.lats,
    'Ligas',
    [Muscle.triceps, Muscle.core],
    [
      'Brazos casi rectos sujetando la banda anclada arriba.',
      'Lleva las manos hacia los muslos sintiendo el dorsal bajo.',
    ],
  ),
  Exercise(
    'Alternating_DB_Curl',
    'Curl alterno con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Alterna un brazo a la vez supinando la muñeca al subir.',
      'Mantén el codo pegado y sin balanceo de hombro.',
    ],
  ),
  Exercise(
    'Bar_Grip_Dead_Hang',
    'Colgado isométrico de agarre en barra',
    Muscle.forearms,
    'Peso corporal',
    [Muscle.lats, Muscle.shoulders],
    [
      'Cuelga en barra firme rodeando completo con el pulgar.',
      'Sostén hombros firmes sin soltar el agarre hasta completar el tiempo.',
    ],
  ),
  Exercise(
    'Supinated_Floor_Planche_Hold',
    'Planche supinado en piso',
    Muscle.biceps,
    'Peso corporal',
    [Muscle.shoulders, Muscle.core, Muscle.forearms],
    [
      'En plancha alta, gira las palmas mirando hacia los pies e inclina hombros adelante.',
      'Aprieta abdomen y glúteos manteniendo codos totalmente bloqueados.',
    ],
  ),
  Exercise(
    'Line_Hops_Timed',
    'Line Hops rápidos en piso',
    Muscle.calves,
    'Peso corporal',
    [Muscle.quads, Muscle.core],
    [
      'Salta de lado a lado sobre una línea imaginaria a máxima velocidad.',
      'Mantén mínimo tiempo de contacto con el suelo.',
    ],
  ),
  Exercise(
    'Pogo_Jumps',
    'Pogo Jumps (rebotes de tobillo)',
    Muscle.calves,
    'Peso corporal',
    [Muscle.quads],
    [
      'Cuerpo erguido y rodillas casi extendidas; rebota usando solo el tobillo.',
      'Busca altura y rigidez reactiva en cada salto.',
    ],
  ),
  Exercise(
    'Skater_Jumps_Single_Leg',
    'Skater Jumps laterales a 1 pie',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.quads, Muscle.adductors, Muscle.calves],
    [
      'Salta lateralmente de un pie a otro absorbiendo suave con cadera.',
      'Estabiliza 0,5 s antes de salir hacia el lado contrario.',
    ],
  ),
  Exercise(
    'Explosive_Chair_Step_Ups',
    'Step-Ups explosivos en silla + mochila',
    Muscle.quads,
    'Mochila',
    [Muscle.glutes, Muscle.calves],
    [
      'Apoya todo el pie en silla estable y empuja sin impulsarte con la pierna de atrás.',
      'Controla la bajada para cuidar rodilla y equilibrio.',
    ],
  ),
  Exercise(
    'Single_Leg_Glute_Bridge_Pause',
    'Puente de glúteo a 1 pie',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.hamstrings, Muscle.core],
    [
      'Una pierna extendida o flexionada al pecho; empuja firme con el talón de apoyo.',
      'Pausa 2 s arriba con pelvis nivelada sin arquear lumbar.',
    ],
  ),
  Exercise(
    'Single_Leg_Step_Calf_Raise',
    'Gemelos a 1 pie en escalón',
    Muscle.calves,
    'Peso corporal',
    [],
    [
      'Apoya metatarso en un escalón y baja talón bajo la línea horizontal.',
      'Sube hasta punta máxima sosteniendo 1 s arriba.',
    ],
  ),
  Exercise(
    'Russian_Twist_Backpack',
    'Giros rusos con mochila',
    Muscle.obliques,
    'Mochila',
    [Muscle.core],
    [
      'Inclina el torso 45° con columna neutra y gira los hombros completos.',
      'Mantén la mirada siguiendo las manos.',
    ],
  ),
  Exercise(
    'Slow_Bicycle_Crunch',
    'Bicicleta abdominal lenta',
    Muscle.core,
    'Peso corporal',
    [Muscle.obliques],
    [
      'Zona lumbar pegada al suelo y alterna hombros hacia rodilla contraria.',
      'Extiende por completo la otra pierna con ritmo lento y controlado.',
    ],
  ),
  Exercise(
    'Side_Plank_Timed',
    'Plancha lateral',
    Muscle.obliques,
    'Peso corporal',
    [Muscle.core, Muscle.glutes],
    [
      'Alinea codo bajo el hombro y cuerpo completamente recto en plano frontal.',
      'Eleva cadera manteniendo el cuello largo.',
    ],
  ),
  Exercise(
    'Bulgarian_Split_Squat_Chair',
    'Sentadilla Búlgara en silla',
    Muscle.quads,
    'Mochila',
    [Muscle.glutes, Muscle.hamstrings, Muscle.adductors],
    [
      'Empeine trasero apoyado en la silla y pie delantero firme.',
      'Baja vertical o con leve inclinación de torso para enfocar glúteo.',
    ],
  ),
  Exercise(
    'DB_Romanian_Deadlift_Home',
    'Peso muerto rumano (mancuerna/banda)',
    Muscle.hamstrings,
    'Mancuernas',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Empuja la cadera hacia atrás rozando los muslos con leve flexión de rodilla.',
      'Sube al sentir el estiramiento máximo de isquiotibiales.',
    ],
  ),
  Exercise(
    'Band_Woodchoppers',
    'Woodchoppers explosivos con banda',
    Muscle.obliques,
    'Ligas',
    [Muscle.core, Muscle.shoulders],
    [
      'Ancla la banda alta o baja y tracciona en diagonal rotando caderas y tórax.',
      'Controla el regreso sin perder postura.',
    ],
  ),
  Exercise(
    'Hanging_Straight_Leg_Raise',
    'Elevación de piernas colgado en barra',
    Muscle.core,
    'Peso corporal',
    [Muscle.forearms, Muscle.obliques],
    [
      'Cuelga firme y enrosca la pelvis hacia el pecho evitando columpiarte.',
      'Baja en 3 s manteniendo piernas rectas o controladas.',
    ],
  ),
  Exercise(
    'Ab_Crunch_Machine',
    'Máquina abdominal (crunch)',
    Muscle.core,
    'Máquina',
    [Muscle.obliques],
    [
      'Ajusta el eje de la máquina al centro de tu abdomen.',
      'Enrosca las costillas hacia la pelvis con pausa de 1 s abajo.',
    ],
  ),
  Exercise(
    'Depth_Jumps',
    'Depth Jumps desde escalón (30–40 cm)',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.calves],
    [
      'Déjate caer del cajón sin saltar; al tocar piso rebota lo más alto posible.',
      'Descansa bien entre repeticiones para máxima calidad neural.',
    ],
  ),
  Exercise(
    'Split_Jump_Lunges',
    'Split Jump Lunges (zancadas con salto)',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.hamstrings, Muscle.calves],
    [
      'Desde zancada profunda, impulsa vertical cambiando piernas en el aire.',
      'Aterriza suave en ángulo de 90° en ambas rodillas.',
    ],
  ),
  Exercise(
    'Burpees_Fast_Intervals',
    'Burpees / Escaleras rápidas',
    Muscle.quads,
    'Peso corporal',
    [Muscle.chest, Muscle.core, Muscle.shoulders, Muscle.calves],
    [
      'Baja a plancha, realiza flexión o apoyo rápido y salta arriba en vertical.',
      'Mantén ritmo sostenible durante los 45 s.',
    ],
  ),
  Exercise(
    'Hollow_Body_Hold_Core',
    'Hollow Body Hold',
    Muscle.core,
    'Peso corporal',
    [Muscle.quads, Muscle.obliques],
    [
      'Aplasta la zona lumbar contra el piso sin dejar ningún hueco.',
      'Estira brazos atrás y piernas bajas según tu control espinal.',
    ],
  ),
  Exercise(
    'V_Ups_Floor',
    'V-Ups en piso',
    Muscle.core,
    'Peso corporal',
    [Muscle.quads],
    [
      'Sube torso y piernas extendidas al mismo tiempo tocando empeines.',
      'Desciende controlado sin golpear los talones.',
    ],
  ),
  Exercise(
    'Mountain_Climbers_Fast',
    'Escaladores (Mountain Climbers)',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.quads],
    [
      'Hombros justo sobre muñecas y alterna rodillas al pecho rápido.',
      'Mantén la cadera baja en línea con el torso.',
    ],
  ),
  Exercise(
    'Plank_RKC_Hold',
    'Plancha RKC de máxima tensión',
    Muscle.core,
    'Peso corporal',
    [Muscle.glutes, Muscle.shoulders, Muscle.quads],
    [
      'En plancha de antebrazos, aprieta glúteos y empuja codos hacia los pies.',
      'Mantén tensión máxima durante toda la duración.',
    ],
  ),
  Exercise(
    'Stomach_Vacuum',
    'Vacío abdominal (Stomach Vacuum)',
    Muscle.core,
    'Peso corporal',
    [],
    [
      'Exhala completo y lleva el ombligo hacia adentro y arriba bajo las costillas.',
      'Sostén en apnea ligera cómoda sin tensionar el cuello.',
    ],
  ),
  Exercise(
    'Band_Explosive_Slam_Pull',
    'Remate explosivo con banda en barra',
    Muscle.lats,
    'Ligas',
    [Muscle.core, Muscle.triceps, Muscle.shoulders],
    [
      'Sujeta la banda alta y tira con velocidad diagonal activando abdomen y dorsal.',
      'Vuelve controlado a la extensión completa.',
    ],
  ),
  Exercise(
    'Floor_Leg_Raises',
    'Elevación de piernas en piso (Leg Raises)',
    Muscle.core,
    'Peso corporal',
    [Muscle.quads],
    [
      'Apoya manos bajo glúteos si necesitas y pega la lumbar al piso.',
      'Sube piernas juntas a 90° y baja lento sin arquear.',
    ],
  ),
  Exercise(
    'Decompression_Hang_Chair',
    'Colgado descompresivo o silla dorsal',
    Muscle.lats,
    'Estiramiento',
    [Muscle.upperBack, Muscle.lowerBack],
    [
      'Cuelga suave en barra o apoya manos en respaldo flexionando cadera.',
      'Permite que los dorsales y vértebras se descompriman.',
    ],
  ),
  Exercise(
    'Cobra_Posture_Stretch',
    'Cobra abdominal',
    Muscle.core,
    'Estiramiento',
    [Muscle.chest, Muscle.lowerBack],
    [
      'Boca abajo apoya palmas bajo los hombros y eleva suave el pecho.',
      'Mantén pelvis apoyada y hombros lejos de las orejas.',
    ],
  ),
  Exercise(
    'Doorway_Chest_Stretch',
    'Estiramiento pectoral en marco de puerta',
    Muscle.chest,
    'Estiramiento',
    [Muscle.shoulders],
    [
      'Apoya el antebrazo a 90° en el marco de la puerta.',
      'Da medio paso al frente hasta notar apertura en el pectoral.',
    ],
  ),
  Exercise(
    'Hip_Hamstring_Mobility_Stretch',
    'Estiramiento de cadera e isquios',
    Muscle.hamstrings,
    'Estiramiento',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'En media rodilla empuja la cadera hacia adelante y luego extiende la pierna frontal.',
      'Mantén espalda larga al inclinarte suave.',
    ],
  ),
  Exercise(
    'Wall_Chin_Tucks',
    'Chin Tucks en pared (postura)',
    Muscle.upperBack,
    'Estiramiento',
    [Muscle.traps],
    [
      'Apoya espalda y nuca en pared; retrae el mentón hacia atrás creando doble papada.',
      'Sostén 3 s sintiendo elongación cervical posterior.',
    ],
  ),
  Exercise(
    'Smith_Bench_Press',
    'Press banca en máquina Smith',
    Muscle.chest,
    'Smith',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Smith_Incline_Bench_Press',
    'Press inclinado en máquina Smith',
    Muscle.chest,
    'Smith',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Smith_Decline_Bench_Press',
    'Press declinado en máquina Smith',
    Muscle.chest,
    'Smith',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Machine_Chest_Press_Converging',
    'Press de pecho convergente en máquina',
    Muscle.chest,
    'Máquina',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Incline_Machine_Chest_Press',
    'Press de pecho inclinado en máquina',
    Muscle.chest,
    'Máquina',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Decline_Machine_Chest_Press',
    'Press de pecho declinado en máquina',
    Muscle.chest,
    'Máquina',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Cable_Crossover_High_To_Low',
    'Cruces en polea alta a baja',
    Muscle.chest,
    'Poleas',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Cable_Crossover_Low_To_High',
    'Cruces en polea baja a alta',
    Muscle.chest,
    'Poleas',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Cable_Chest_Press_Standing',
    'Press de pecho en polea de pie',
    Muscle.chest,
    'Poleas',
    [Muscle.core, Muscle.triceps],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Cable_Incline_Fly',
    'Aperturas inclinadas en polea',
    Muscle.chest,
    'Poleas',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Dumbbell_Decline_Press',
    'Press declinado con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Dumbbell_Flat_Fly',
    'Aperturas planas con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Dumbbell_Incline_Fly',
    'Aperturas inclinadas con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Dumbbell_Squeeze_Press',
    'Squeeze Press con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Barbell_Decline_Bench_Press',
    'Press declinado con barra',
    Muscle.chest,
    'Barra',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Barbell_Larsen_Press',
    'Press Larsen con barra',
    Muscle.chest,
    'Barra',
    [Muscle.triceps, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Barbell_Spoto_Press',
    'Spoto Press con barra (pausa aérea)',
    Muscle.chest,
    'Barra',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Barbell_Floor_Press',
    'Floor Press con barra',
    Muscle.chest,
    'Barra',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Weighted_Chest_Dips',
    'Fondos en paralelas lastrados',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Ring_Pushups',
    'Flexiones en anillas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Ring_Fly',
    'Aperturas en anillas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Svend_Press_Plate',
    'Svend Press con disco',
    Muscle.chest,
    'Barra',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Landmine_Chest_Press',
    'Press de pecho en Landmine',
    Muscle.chest,
    'Barra',
    [Muscle.shoulders, Muscle.triceps, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Pec_Deck_Single_Arm',
    'Peck Deck unilateral en máquina',
    Muscle.chest,
    'Máquina',
    [Muscle.shoulders, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Seated_Cable_Fly_Mid',
    'Aperturas en polea media sentado',
    Muscle.chest,
    'Poleas',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Iso_Lateral_Chest_Press',
    'Press pecho Hammer iso-lateral',
    Muscle.chest,
    'Máquina',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Wide_Grip_Bench_Press',
    'Press banca agarre ancho',
    Muscle.chest,
    'Barra',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Paused_Barbell_Bench_Press',
    'Press banca con pausa de 2 s',
    Muscle.chest,
    'Barra',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Tempo_Dumbbell_Bench_Press',
    'Press plano con mancuernas (tempo 3-1-1)',
    Muscle.chest,
    'Mancuernas',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Banded_Pushup_Heavy',
    'Flexiones con banda de resistencia',
    Muscle.chest,
    'Ligas',
    [Muscle.triceps, Muscle.shoulders, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Incline_Close_Grip_DB_Press',
    'Press inclinado agarre neutro mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Decline_Cable_Fly',
    'Aperturas declinadas en polea',
    Muscle.chest,
    'Poleas',
    [Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Chest_Dip_Machine',
    'Fondos de pecho en máquina asistida',
    Muscle.chest,
    'Máquina',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Pushup_Deficit_Handles',
    'Flexiones con déficit en paralelas bajas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Archer_Ring_Pushup',
    'Flexiones arquero en anillas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Alternating_DB_Floor_Press',
    'Floor Press alterno con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.triceps, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Lat_Pulldown_Neutral_Grip',
    'Jalón al pecho agarre neutro cerrado',
    Muscle.lats,
    'Poleas',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Lat_Pulldown_Supinated',
    'Jalón al pecho agarre supino',
    Muscle.lats,
    'Poleas',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Lat_Pulldown_Single_Arm',
    'Jalón unilateral en polea alta',
    Muscle.lats,
    'Poleas',
    [Muscle.biceps, Muscle.core],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Lat_Pulldown_Machine_Hammer',
    'Jalón dorsal en máquina iso-lateral',
    Muscle.lats,
    'Máquina',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Assisted_Pullup_Machine',
    'Dominadas en máquina asistida',
    Muscle.lats,
    'Máquina',
    [Muscle.upperBack, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Seated_Cable_Row_Wide',
    'Remo en polea baja agarre ancho',
    Muscle.upperBack,
    'Poleas',
    [Muscle.lats, Muscle.biceps, Muscle.traps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Seated_Cable_Row_Single_Arm',
    'Remo unilateral en polea baja',
    Muscle.lats,
    'Poleas',
    [Muscle.upperBack, Muscle.obliques, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Cable_Straight_Arm_Pulldown',
    'Pullover en polea alta (brazos rectos)',
    Muscle.lats,
    'Poleas',
    [Muscle.core, Muscle.triceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Cable_Rope_Pullover',
    'Pullover en polea con cuerda',
    Muscle.lats,
    'Poleas',
    [Muscle.core],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'T_Bar_Row_Barbell',
    'Remo en barra T (T-Bar Row)',
    Muscle.upperBack,
    'Barra',
    [Muscle.lats, Muscle.biceps, Muscle.lowerBack],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'T_Bar_Row_Chest_Supported',
    'Remo T con apoyo de pecho en máquina',
    Muscle.upperBack,
    'Máquina',
    [Muscle.lats, Muscle.biceps, Muscle.traps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Pendlay_Row_Barbell',
    'Remo Pendlay explosivo con barra',
    Muscle.upperBack,
    'Barra',
    [Muscle.lats, Muscle.lowerBack, Muscle.biceps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Seal_Row_Barbell',
    'Seal Row en banco alto (barra)',
    Muscle.upperBack,
    'Barra',
    [Muscle.lats, Muscle.biceps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Meadows_Row_Landmine',
    'Meadows Row en Landmine',
    Muscle.lats,
    'Barra',
    [Muscle.upperBack, Muscle.obliques, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Kroc_Row_Dumbbell',
    'Kroc Row pesado con mancuerna',
    Muscle.lats,
    'Mancuernas',
    [Muscle.upperBack, Muscle.forearms, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Helms_Row_Incline',
    'Helms Row en banco inclinado',
    Muscle.upperBack,
    'Mancuernas',
    [Muscle.lats, Muscle.biceps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Iso_Lateral_High_Row',
    'Remo alto en máquina Hammer',
    Muscle.upperBack,
    'Máquina',
    [Muscle.lats, Muscle.biceps, Muscle.traps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Iso_Lateral_Low_Row',
    'Remo bajo en máquina Hammer',
    Muscle.lats,
    'Máquina',
    [Muscle.upperBack, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Iso_Lateral_Dorian_Row',
    'Remo máquina agarre supino (Dorian)',
    Muscle.lats,
    'Máquina',
    [Muscle.upperBack, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Smith_Bent_Over_Row',
    'Remo inclinado en máquina Smith',
    Muscle.upperBack,
    'Smith',
    [Muscle.lats, Muscle.biceps, Muscle.lowerBack],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Smith_Shrug',
    'Encogimientos de trapecio en Smith',
    Muscle.traps,
    'Smith',
    [Muscle.forearms],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Cable_Shrug',
    'Encogimientos de trapecio en polea',
    Muscle.traps,
    'Poleas',
    [Muscle.forearms],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Dumbbell_Shrug',
    'Encogimientos con mancuernas',
    Muscle.traps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Trap_Bar_Shrug',
    'Encogimientos en barra hexagonal',
    Muscle.traps,
    'Barra',
    [Muscle.forearms],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Cable_Face_Pull',
    'Face Pull en polea alta con cuerda',
    Muscle.upperBack,
    'Poleas',
    [Muscle.shoulders, Muscle.traps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Chest_Supported_Reverse_Row',
    'Remo abierto en banco inclinado',
    Muscle.upperBack,
    'Mancuernas',
    [Muscle.shoulders, Muscle.traps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Rack_Pull_Barbell',
    'Rack Pull con barra',
    Muscle.lowerBack,
    'Barra',
    [Muscle.traps, Muscle.glutes, Muscle.hamstrings, Muscle.forearms],
    [
      'Mantén la columna neutra con el abdomen presurizado.',
      'Bisagra desde la cadera sin redondear la zona lumbar.',
      'Aprieta glúteos y extensores espinales al finalizar.',
    ],
  ),
  Exercise(
    'Hyperextension_45_Back',
    'Hiperextensiones lumbares 45°',
    Muscle.lowerBack,
    'Máquina',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Mantén la columna neutra con el abdomen presurizado.',
      'Bisagra desde la cadera sin redondear la zona lumbar.',
      'Aprieta glúteos y extensores espinales al finalizar.',
    ],
  ),
  Exercise(
    'Reverse_Hyper_Machine',
    'Hiperextensión inversa en máquina',
    Muscle.lowerBack,
    'Máquina',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Mantén la columna neutra con el abdomen presurizado.',
      'Bisagra desde la cadera sin redondear la zona lumbar.',
      'Aprieta glúteos y extensores espinales al finalizar.',
    ],
  ),
  Exercise(
    'Good_Morning_Barbell',
    'Buenos días (Good Morning) con barra',
    Muscle.lowerBack,
    'Barra',
    [Muscle.hamstrings, Muscle.glutes],
    [
      'Mantén la columna neutra con el abdomen presurizado.',
      'Bisagra desde la cadera sin redondear la zona lumbar.',
      'Aprieta glúteos y extensores espinales al finalizar.',
    ],
  ),
  Exercise(
    'Ring_Row_Horizontal',
    'Remo en anillas horizontal',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.biceps, Muscle.core],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Weighted_Pullups',
    'Dominadas pronas lastradas',
    Muscle.lats,
    'Peso corporal',
    [Muscle.upperBack, Muscle.biceps, Muscle.forearms],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Weighted_Chinups',
    'Dominadas supinas lastradas',
    Muscle.lats,
    'Peso corporal',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Snatch_Grip_High_Pull',
    'Jalón alto agarre arranque',
    Muscle.traps,
    'Barra',
    [Muscle.upperBack, Muscle.glutes, Muscle.hamstrings],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Yates_Row_Barbell',
    'Remo Yates agarre supino',
    Muscle.lats,
    'Barra',
    [Muscle.upperBack, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Machine_Pullover_Nautilus',
    'Pullover en máquina',
    Muscle.lats,
    'Máquina',
    [Muscle.chest, Muscle.core],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Cable_Kelso_Shrug',
    'Encogimientos escapulares Kelso',
    Muscle.traps,
    'Poleas',
    [Muscle.upperBack],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Archer_Ring_Row',
    'Remo arquero en anillas',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.biceps, Muscle.core],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Overhead_Barbell_Press',
    'Press militar de pie con barra',
    Muscle.shoulders,
    'Barra',
    [Muscle.triceps, Muscle.core, Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Seated_Barbell_OHP',
    'Press militar sentado con barra',
    Muscle.shoulders,
    'Barra',
    [Muscle.triceps, Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Push_Press_Barbell',
    'Push Press explosivo con barra',
    Muscle.shoulders,
    'Barra',
    [Muscle.quads, Muscle.triceps, Muscle.core],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Smith_Shoulder_Press',
    'Press de hombro en máquina Smith',
    Muscle.shoulders,
    'Smith',
    [Muscle.triceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Machine_Shoulder_Press',
    'Press de hombro convergente en máquina',
    Muscle.shoulders,
    'Máquina',
    [Muscle.triceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Landmine_Single_Arm_Press',
    'Press unilateral de hombro en Landmine',
    Muscle.shoulders,
    'Barra',
    [Muscle.core, Muscle.triceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Cable_Lateral_Raise',
    'Elevaciones laterales en polea baja',
    Muscle.shoulders,
    'Poleas',
    [Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Machine_Lateral_Raise',
    'Elevaciones laterales en máquina',
    Muscle.shoulders,
    'Máquina',
    [Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Leaning_DB_Lateral_Raise',
    'Elevaciones laterales inclinadas',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Egyptian_Cable_Lateral',
    'Elevación lateral egipcia en polea',
    Muscle.shoulders,
    'Poleas',
    [Muscle.core],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Reverse_Pec_Deck_Rear_Delt',
    'Pájaros en Peck Deck inverso',
    Muscle.shoulders,
    'Máquina',
    [Muscle.upperBack, Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Cable_Rear_Delt_Fly',
    'Pájaros en polea cruzada',
    Muscle.shoulders,
    'Poleas',
    [Muscle.upperBack],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Chest_Supported_Rear_Delt_Fly',
    'Pájaros con mancuernas en banco inclinado',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.upperBack],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Cable_Front_Raise',
    'Elevaciones frontales en polea',
    Muscle.shoulders,
    'Poleas',
    [Muscle.chest],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Plate_Front_Raise',
    'Elevación frontal con disco',
    Muscle.shoulders,
    'Barra',
    [Muscle.core],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Barbell_Upright_Row_Wide',
    'Remo al mentón agarre ancho (barra)',
    Muscle.shoulders,
    'Barra',
    [Muscle.traps, Muscle.biceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Cable_Upright_Row',
    'Remo al mentón en polea baja',
    Muscle.shoulders,
    'Poleas',
    [Muscle.traps, Muscle.biceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'DB_Y_Raise_Incline',
    'Elevaciones en Y en banco inclinado',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.traps, Muscle.upperBack],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Bradford_Press_Barbell',
    'Press Bradford con barra',
    Muscle.shoulders,
    'Barra',
    [Muscle.triceps, Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Seated_DB_Arnold_Press',
    'Press Arnold sentado con mancuernas',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'KB_Bottoms_Up_Press',
    'Press Bottoms-Up con kettlebell',
    Muscle.shoulders,
    'Kettlebell',
    [Muscle.forearms, Muscle.core],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Single_Arm_DB_Push_Press',
    'Push Press unilateral con mancuerna',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.quads, Muscle.core, Muscle.triceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Cable_External_Rotation',
    'Rotación externa de manguito en polea',
    Muscle.shoulders,
    'Poleas',
    [Muscle.upperBack],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Band_Pull_Apart',
    'Band Pull-Apart (deltoide posterior)',
    Muscle.shoulders,
    'Ligas',
    [Muscle.upperBack, Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Ring_Face_Pull',
    'Face Pull en anillas',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.upperBack, Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Barbell_EZ_Curl',
    'Curl con barra Z',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Preacher_Curl_EZ',
    'Curl predicador / banco Scott (barra Z)',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Preacher_Curl_Machine',
    'Curl bíceps predicador en máquina',
    Muscle.biceps,
    'Máquina',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cable_Bayesian_Curl',
    'Curl Bayesiano en polea baja',
    Muscle.biceps,
    'Poleas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cable_Curl_Straight_Bar',
    'Curl bíceps en polea con barra recta',
    Muscle.biceps,
    'Poleas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cable_Hammer_Curl_Rope',
    'Curl martillo en polea con cuerda',
    Muscle.biceps,
    'Poleas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'High_Cable_Bicep_Curl',
    'Curl doble bíceps en poleas altas',
    Muscle.biceps,
    'Poleas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Incline_DB_Curl',
    'Curl inclinado con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Spider_Curl_DB',
    'Curl araña con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Spider_Curl_EZ',
    'Curl araña con barra Z',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cross_Body_Hammer_Curl',
    'Curl martillo cruzado al pecho',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Drag_Curl_Barbell',
    'Drag Curl con barra',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms, Muscle.shoulders],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Reverse_EZ_Curl',
    'Curl inverso prono con barra Z',
    Muscle.forearms,
    'Barra',
    [Muscle.biceps],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Wrist_Curl_Barbell',
    'Flexión de muñeca con barra',
    Muscle.forearms,
    'Barra',
    [],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Reverse_Wrist_Curl_DB',
    'Extensión de muñeca con mancuernas',
    Muscle.forearms,
    'Mancuernas',
    [],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Behind_Back_Wrist_Curl',
    'Flexión de muñeca tras la espalda',
    Muscle.forearms,
    'Barra',
    [],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Farmers_Walk_DB',
    'Paseo del granjero (Farmer’s Walk)',
    Muscle.forearms,
    'Mancuernas',
    [Muscle.traps, Muscle.core, Muscle.glutes],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Plate_Pinch_Hold',
    'Sujeción de discos en pinza',
    Muscle.forearms,
    'Barra',
    [Muscle.traps],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Cable_Reverse_Curl',
    'Curl inverso en polea baja',
    Muscle.forearms,
    'Poleas',
    [Muscle.biceps],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Waiter_Curl_DB',
    'Waiter Curl con mancuerna',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Machine_Bicep_Curl_Seated',
    'Curl de bíceps sentado en máquina',
    Muscle.biceps,
    'Máquina',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cheat_Barbell_Curl_Controlled',
    'Curl estricto con espalda en pared',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cable_Tricep_Pushdown_Rope',
    'Extensión tríceps en polea con cuerda',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Cable_Tricep_Pushdown_VBar',
    'Extensión tríceps en polea barra V',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Cable_Tricep_Pushdown_Straight',
    'Extensión tríceps en polea barra recta',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Cable_Overhead_Katana_Ext',
    'Extensión tríceps Katana en polea',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Cable_Overhead_Rope_Ext',
    'Extensión tras nuca en polea con cuerda',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Cable_Single_Arm_Pushdown',
    'Extensión unilateral en polea alta',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Cable_Tricep_Kickback',
    'Patada de tríceps en polea baja',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Reverse_Grip_Cable_Pushdown',
    'Extensión en polea agarre supino',
    Muscle.triceps,
    'Poleas',
    [Muscle.forearms],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'EZ_Bar_Skullcrusher',
    'Press francés con barra Z',
    Muscle.triceps,
    'Barra',
    [Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'DB_Skullcrusher',
    'Press francés con mancuernas',
    Muscle.triceps,
    'Mancuernas',
    [Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Overhead_Dumbbell_Tricep_Ext',
    'Extensión vertical con mancuerna',
    Muscle.triceps,
    'Mancuernas',
    [Muscle.core],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'JM_Press_Barbell',
    'JM Press con barra',
    Muscle.triceps,
    'Barra',
    [Muscle.chest, Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Smith_Close_Grip_Press',
    'Press cerrado en máquina Smith',
    Muscle.triceps,
    'Smith',
    [Muscle.chest, Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Tricep_Dip_Machine_Seated',
    'Fondos de tríceps en máquina sentado',
    Muscle.triceps,
    'Máquina',
    [Muscle.chest, Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Assisted_Dip_Machine',
    'Fondos asistidos en máquina',
    Muscle.triceps,
    'Máquina',
    [Muscle.chest, Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Incline_EZ_Skullcrusher',
    'Press francés en banco inclinado',
    Muscle.triceps,
    'Barra',
    [Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Tate_Press_DB',
    'Tate Press con mancuernas',
    Muscle.triceps,
    'Mancuernas',
    [Muscle.chest],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Ring_Tricep_Extension',
    'Extensión de tríceps en anillas',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.core, Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Cross_Body_Cable_Tricep_Ext',
    'Extensión cruzada de tríceps en polea',
    Muscle.triceps,
    'Poleas',
    [],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Leg_Press_45',
    'Prensa inclinada 45°',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Horizontal_Leg_Press',
    'Prensa horizontal en máquina',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Single_Leg_Press_45',
    'Prensa unilateral 45°',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Hack_Squat_Machine',
    'Sentadilla Hack en máquina',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Pendulum_Squat_Machine',
    'Sentadilla Péndulo en máquina',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'V_Squat_Machine',
    'Sentadilla en máquina V-Squat',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Belt_Squat_Machine',
    'Sentadilla con cinturón (Belt Squat)',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Smith_Squat',
    'Sentadilla en máquina Smith',
    Muscle.quads,
    'Smith',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Smith_Bulgarian_Split_Squat',
    'Sentadilla búlgara en Smith',
    Muscle.quads,
    'Smith',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Leg_Extension_Machine',
    'Extensión de cuádriceps en máquina',
    Muscle.quads,
    'Máquina',
    [],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Single_Leg_Extension',
    'Extensión de cuádriceps a 1 pierna',
    Muscle.quads,
    'Máquina',
    [],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Seated_Leg_Curl_Machine',
    'Curl femoral sentado en máquina',
    Muscle.hamstrings,
    'Máquina',
    [],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Lying_Leg_Curl_Machine',
    'Curl femoral acostado en máquina',
    Muscle.hamstrings,
    'Máquina',
    [Muscle.glutes, Muscle.calves],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Standing_Single_Leg_Curl',
    'Curl femoral de pie a 1 pierna',
    Muscle.hamstrings,
    'Máquina',
    [Muscle.glutes],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Nordic_Hamstring_Curl',
    'Curl nórdico de isquiotibiales',
    Muscle.hamstrings,
    'Peso corporal',
    [Muscle.glutes, Muscle.core],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Glute_Ham_Raise',
    'Glute-Ham Raise (GHR)',
    Muscle.hamstrings,
    'Máquina',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Stiff_Leg_Deadlift_BB',
    'Peso muerto piernas rígidas (barra)',
    Muscle.hamstrings,
    'Barra',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Single_Leg_RDL_DB',
    'Peso muerto rumano a 1 pierna (mancuerna)',
    Muscle.hamstrings,
    'Mancuernas',
    [Muscle.glutes, Muscle.core],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Cable_Pull_Through',
    'Pull-Through en polea baja',
    Muscle.glutes,
    'Poleas',
    [Muscle.hamstrings, Muscle.lowerBack],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Hip_Thrust_Barbell',
    'Hip Thrust con barra',
    Muscle.glutes,
    'Barra',
    [Muscle.hamstrings, Muscle.quads],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Hip_Thrust_Machine',
    'Hip Thrust en máquina',
    Muscle.glutes,
    'Máquina',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Smith_Hip_Thrust',
    'Hip Thrust en máquina Smith',
    Muscle.glutes,
    'Smith',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Kas_Glute_Bridge',
    'Kas Glute Bridge con barra',
    Muscle.glutes,
    'Barra',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Hip_Abduction_Machine',
    'Abducción de cadera en máquina',
    Muscle.glutes,
    'Máquina',
    [],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Hip_Adduction_Machine',
    'Aducción de cadera en máquina',
    Muscle.adductors,
    'Máquina',
    [],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Copenhagen_Adductor_Plank',
    'Plancha Copenhague (aductores)',
    Muscle.adductors,
    'Peso corporal',
    [Muscle.obliques, Muscle.core],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Cable_Glute_Kickback',
    'Patada de glúteo en polea baja',
    Muscle.glutes,
    'Poleas',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Cable_Hip_Abduction',
    'Abducción lateral en polea baja',
    Muscle.glutes,
    'Poleas',
    [],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Cable_Hip_Adduction',
    'Aducción en polea baja',
    Muscle.adductors,
    'Poleas',
    [],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Kickback_Machine_Glute',
    'Patada de glúteo en máquina',
    Muscle.glutes,
    'Máquina',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Standing_Calf_Raise_Machine',
    'Elevación de gemelos de pie en máquina',
    Muscle.calves,
    'Máquina',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Seated_Calf_Raise_Machine',
    'Elevación de gemelos sentado (sóleo)',
    Muscle.calves,
    'Máquina',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Leg_Press_Calf_Raise',
    'Gemelos en prensa inclinada',
    Muscle.calves,
    'Máquina',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Smith_Calf_Raise',
    'Elevación de gemelos en Smith',
    Muscle.calves,
    'Smith',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Donkey_Calf_Raise',
    'Gemelos tipo burro (Donkey Calf)',
    Muscle.calves,
    'Máquina',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Tibialis_Raise_Wall',
    'Elevación de tibial anterior en pared',
    Muscle.calves,
    'Peso corporal',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Zercher_Squat',
    'Sentadilla Zercher con barra',
    Muscle.quads,
    'Barra',
    [Muscle.core, Muscle.glutes, Muscle.upperBack],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Safety_Bar_Squat',
    'Sentadilla con Safety Squat Bar',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.upperBack, Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Pause_Back_Squat',
    'Sentadilla trasera con pausa de 2 s',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Heel_Elevated_Goblet_Squat',
    'Sentadilla Goblet talones elevados',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes, Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Walking_Lunges_DB',
    'Zancadas caminando con mancuernas',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes, Muscle.hamstrings, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Reverse_Lunge_Barbell',
    'Zancadas atrás con barra',
    Muscle.glutes,
    'Barra',
    [Muscle.quads, Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Deficit_Reverse_Lunge_DB',
    'Zancada atrás con déficit (mancuernas)',
    Muscle.glutes,
    'Mancuernas',
    [Muscle.quads, Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Curtsy_Lunge_DB',
    'Zancada cruzada (Curtsy Lunge)',
    Muscle.glutes,
    'Mancuernas',
    [Muscle.quads, Muscle.adductors],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Sumo_Squat_Dumbbell',
    'Sentadilla sumo con mancuerna',
    Muscle.adductors,
    'Mancuernas',
    [Muscle.glutes, Muscle.quads],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Trap_Bar_Deadlift',
    'Peso muerto en barra hexagonal',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.hamstrings, Muscle.lowerBack, Muscle.traps],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Deficit_Deadlift_Barbell',
    'Peso muerto con déficit (barra)',
    Muscle.hamstrings,
    'Barra',
    [Muscle.glutes, Muscle.lowerBack, Muscle.quads],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'B_Stance_Hip_Thrust_DB',
    'Hip Thrust B-Stance con mancuerna',
    Muscle.glutes,
    'Mancuernas',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'B_Stance_RDL_DB',
    'Peso muerto rumano B-Stance',
    Muscle.hamstrings,
    'Mancuernas',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Sissy_Squat_Weighted',
    'Sentadilla Sissy con soporte/disco',
    Muscle.quads,
    'Peso corporal',
    [Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Adductor_Slide_Board',
    'Deslizamiento de aductores en piso',
    Muscle.adductors,
    'Peso corporal',
    [Muscle.core, Muscle.glutes],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Kettlebell_Sumo_Deadlift',
    'Peso muerto sumo con kettlebell',
    Muscle.adductors,
    'Kettlebell',
    [Muscle.glutes, Muscle.hamstrings, Muscle.quads],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Box_Squat_Barbell',
    'Sentadilla a cajón (Box Squat)',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Lateral_Lunge_DB',
    'Zancada lateral con mancuernas',
    Muscle.adductors,
    'Mancuernas',
    [Muscle.glutes, Muscle.quads],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Wall_Sit_Single_Leg',
    'Sentadilla isométrica en pared a 1 pie',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Box_Jump',
    'Saltos a cajón (Box Jump)',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Step_Down_Eccentric',
    'Step-Down excéntrico controlado',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Slider_Hamstring_Curl',
    'Curl femoral deslizante en piso',
    Muscle.hamstrings,
    'Peso corporal',
    [Muscle.glutes, Muscle.core],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Swiss_Ball_Leg_Curl',
    'Curl femoral en balón suizo',
    Muscle.hamstrings,
    'Peso corporal',
    [Muscle.glutes, Muscle.core],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Cable_Kneeling_Crunch',
    'Crunch de rodillas en polea alta',
    Muscle.core,
    'Poleas',
    [],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Cable_Woodchopper',
    'Leñador diagonal en polea (Woodchopper)',
    Muscle.obliques,
    'Poleas',
    [Muscle.core, Muscle.shoulders],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Cable_Pallof_Press',
    'Pallof Press anti-rotación en polea',
    Muscle.obliques,
    'Poleas',
    [Muscle.core],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Band_Pallof_Press',
    'Pallof Press con banda elástica',
    Muscle.obliques,
    'Ligas',
    [Muscle.core],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Decline_Weighted_Crunch',
    'Crunch en banco declinado lastrado',
    Muscle.core,
    'Barra',
    [Muscle.obliques],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Reverse_Crunch',
    'Crunch inverso controlado',
    Muscle.core,
    'Peso corporal',
    [Muscle.obliques],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Dragon_Flag_Progression',
    'Dragon Flag (progresión)',
    Muscle.core,
    'Peso corporal',
    [Muscle.lats, Muscle.glutes],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Toes_To_Bar',
    'Pies a la barra (Toes-to-Bar)',
    Muscle.core,
    'Peso corporal',
    [Muscle.lats, Muscle.forearms],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Hanging_Oblique_Knee_Raise',
    'Elevación oblicua de rodillas colgado',
    Muscle.obliques,
    'Peso corporal',
    [Muscle.core, Muscle.forearms],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Cable_Side_Bend',
    'Inclinación lateral en polea baja',
    Muscle.obliques,
    'Poleas',
    [Muscle.core],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Landmine_180_Rotation',
    'Rotación Landmine 180°',
    Muscle.obliques,
    'Barra',
    [Muscle.core, Muscle.shoulders],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Garhammer_Raise',
    'Garhammer Raise en banca/barra',
    Muscle.core,
    'Peso corporal',
    [],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Ab_Wheel_Standing',
    'Rueda abdominal de pie (avanzado)',
    Muscle.core,
    'Peso corporal',
    [Muscle.lats, Muscle.shoulders],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Stir_The_Pot_Stability',
    'Stir the Pot (estabilidad anti-extensión)',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.obliques],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Dead_Bug_Weighted',
    'Dead Bug con disco/mancuernas',
    Muscle.core,
    'Mancuernas',
    [Muscle.obliques],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Suitcase_Carry_DB',
    'Paseo de maleta unilateral (Suitcase Carry)',
    Muscle.obliques,
    'Mancuernas',
    [Muscle.forearms, Muscle.traps, Muscle.core],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Overhead_KB_Carry',
    'Paseo sobre la cabeza (Kettlebell)',
    Muscle.core,
    'Kettlebell',
    [Muscle.shoulders, Muscle.traps, Muscle.obliques],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Hollow_Body_Rocks',
    'Hollow Body Rocks (balanceo)',
    Muscle.core,
    'Peso corporal',
    [Muscle.quads],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Windshield_Wipers_Floor',
    'Limpiaparabrisas en piso',
    Muscle.obliques,
    'Peso corporal',
    [Muscle.core],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Roman_Chair_Sit_Up',
    'Sit-Up en silla romana',
    Muscle.core,
    'Máquina',
    [Muscle.quads],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Copenhagen_Side_Plank_Dynamic',
    'Plancha Copenhague dinámica',
    Muscle.adductors,
    'Peso corporal',
    [Muscle.obliques, Muscle.core],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Power_Clean_Barbell',
    'Cargada de potencia (Power Clean)',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.hamstrings, Muscle.traps, Muscle.shoulders],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Hang_Power_Clean',
    'Hang Power Clean con barra',
    Muscle.hamstrings,
    'Barra',
    [Muscle.traps, Muscle.glutes, Muscle.quads],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Barbell_Thruster',
    'Thruster con barra',
    Muscle.quads,
    'Barra',
    [Muscle.shoulders, Muscle.glutes, Muscle.triceps, Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Overhead_Squat_Barbell',
    'Sentadilla sobre la cabeza (Overhead)',
    Muscle.quads,
    'Barra',
    [Muscle.shoulders, Muscle.core, Muscle.glutes, Muscle.upperBack],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Clean_And_Press_Barbell',
    'Clean & Press con barra',
    Muscle.shoulders,
    'Barra',
    [Muscle.quads, Muscle.glutes, Muscle.traps, Muscle.triceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Barbell_Split_Squat',
    'Zancada estática con barra',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Barbell_Reverse_Lunge_Front',
    'Zancada atrás con barra frontal',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Landmine_RDL_Single',
    'RDL unilateral en Landmine',
    Muscle.hamstrings,
    'Barra',
    [Muscle.glutes, Muscle.core],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Landmine_Squat_Press',
    'Sentadilla + Press en Landmine',
    Muscle.quads,
    'Barra',
    [Muscle.shoulders, Muscle.glutes, Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Barbell_Curl_Wide_Grip',
    'Curl con barra agarre ancho',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Barbell_Curl_Close_Grip',
    'Curl con barra agarre cerrado',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Smith_RDL',
    'Peso muerto rumano en Smith',
    Muscle.hamstrings,
    'Smith',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Smith_Split_Squat',
    'Sentadilla estática en máquina Smith',
    Muscle.quads,
    'Smith',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Smith_Inverted_Row',
    'Remo invertido en barra Smith',
    Muscle.upperBack,
    'Smith',
    [Muscle.lats, Muscle.biceps, Muscle.core],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Smith_Good_Morning',
    'Buenos días en máquina Smith',
    Muscle.hamstrings,
    'Smith',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Machine_Glute_Bridge',
    'Puente de glúteo en máquina',
    Muscle.glutes,
    'Máquina',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Machine_Seated_Chest_Supported_Row',
    'Remo sentado apoyo pecho en máquina',
    Muscle.upperBack,
    'Máquina',
    [Muscle.lats, Muscle.biceps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Machine_Assisted_Chinup',
    'Chin-Up en máquina asistida',
    Muscle.lats,
    'Máquina',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Machine_Rotary_Torso',
    'Rotación de torso en máquina',
    Muscle.obliques,
    'Máquina',
    [Muscle.core],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Machine_Back_Extension_Seated',
    'Extensión lumbar en máquina sentado',
    Muscle.lowerBack,
    'Máquina',
    [Muscle.glutes],
    [
      'Mantén la columna neutra con el abdomen presurizado.',
      'Bisagra desde la cadera sin redondear la zona lumbar.',
      'Aprieta glúteos y extensores espinales al finalizar.',
    ],
  ),
  Exercise(
    'Cable_Kneeling_Lat_Pulldown',
    'Jalón arrodillado a 1 mano en polea',
    Muscle.lats,
    'Poleas',
    [Muscle.core, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Cable_Low_Row_VBar',
    'Remo bajo en polea con agarre V',
    Muscle.lats,
    'Poleas',
    [Muscle.upperBack, Muscle.biceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Cable_Y_Raise_Standing',
    'Elevación Y en poleas cruzadas',
    Muscle.shoulders,
    'Poleas',
    [Muscle.traps, Muscle.upperBack],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Cable_Lying_Bicep_Curl',
    'Curl acostado en polea baja',
    Muscle.biceps,
    'Poleas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cable_Concentration_Curl',
    'Curl concentrado en polea baja',
    Muscle.biceps,
    'Poleas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Cable_Squat_Row',
    'Sentadilla con remo en polea',
    Muscle.upperBack,
    'Poleas',
    [Muscle.quads, Muscle.glutes, Muscle.core],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Cable_Split_Squat_Press',
    'Press anti-rotación en zancada (polea)',
    Muscle.core,
    'Poleas',
    [Muscle.obliques, Muscle.quads, Muscle.chest],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Cable_Crunch_Standing_Side',
    'Flexión lateral de pie en polea alta',
    Muscle.obliques,
    'Poleas',
    [Muscle.core],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'Dumbbell_Incline_Curl_Neutral',
    'Curl inclinado agarre neutro',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Dumbbell_Seated_Press_Neutral',
    'Press militar neutro con mancuernas',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Dumbbell_Lateral_Partial',
    'Elevaciones laterales parciales (tope)',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Dumbbell_Chest_Supported_Shrug',
    'Encogimientos inclinados (trapecio medio)',
    Muscle.traps,
    'Mancuernas',
    [Muscle.upperBack],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Dumbbell_Deadlift_Conventional',
    'Peso muerto convencional con mancuernas',
    Muscle.hamstrings,
    'Mancuernas',
    [Muscle.glutes, Muscle.quads, Muscle.lowerBack],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Dumbbell_Split_Squat_Deficit',
    'Sentadilla dividida con déficit (mancuernas)',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Dumbbell_Cross_Body_RDL',
    'RDL cruzado a 1 mano (mancuerna)',
    Muscle.hamstrings,
    'Mancuernas',
    [Muscle.glutes, Muscle.obliques],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Dumbbell_Bench_Dip_Weighted',
    'Fondos en banco con disco/mancuerna',
    Muscle.triceps,
    'Mancuernas',
    [Muscle.chest, Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Dumbbell_Hex_Press',
    'Hex Press con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Dumbbell_Preacher_Single_Arm',
    'Curl predicador a 1 mano (mancuerna)',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Dumbbell_Cuban_Rotation',
    'Rotación cubana con mancuernas',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.upperBack, Muscle.traps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Dumbbell_Windmill_Press',
    'Press inclinado rotacional (mancuerna)',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.obliques, Muscle.core],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Dumbbell_Halo_Standing',
    'Halos con mancuerna',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.core, Muscle.upperBack],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Treadmill_Incline_Walk',
    'Caminata inclinada en cinta',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Treadmill_Tempo_Run',
    'Carrera continua en cinta',
    Muscle.quads,
    'Máquina',
    [Muscle.hamstrings, Muscle.calves, Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Stationary_Bike_Moderate',
    'Bicicleta estática ritmo moderado',
    Muscle.quads,
    'Máquina',
    [Muscle.hamstrings, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Assault_Air_Bike_Intervals',
    'Air Bike / Assault Bike (intervalos)',
    Muscle.quads,
    'Máquina',
    [Muscle.shoulders, Muscle.core, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Rowing_Machine_Ergometer',
    'Remo ergómetro (Concept2)',
    Muscle.upperBack,
    'Máquina',
    [Muscle.quads, Muscle.lats, Muscle.core, Muscle.hamstrings],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Elliptical_Trainer',
    'Elíptica continua',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes, Muscle.shoulders, Muscle.core],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'StairMaster_Climber',
    'Escaladora eléctrica (StairMaster)',
    Muscle.glutes,
    'Máquina',
    [Muscle.quads, Muscle.calves, Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'SkiErg_Machine',
    'SkiErg (ergómetro de esquí)',
    Muscle.lats,
    'Máquina',
    [Muscle.core, Muscle.triceps, Muscle.shoulders],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Battle_Ropes_Waves',
    'Cuerdas de batalla (Battle Ropes)',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.core, Muscle.forearms, Muscle.quads],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Sled_Push_Heavy',
    'Empuje de trineo (Sled Push)',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes, Muscle.calves, Muscle.core, Muscle.shoulders],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Sled_Pull_Reverse',
    'Arrastre de trineo marcha atrás',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes, Muscle.upperBack, Muscle.forearms],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Kettlebell_Tabata_Swing',
    'Swing kettlebell por intervalo',
    Muscle.glutes,
    'Kettlebell',
    [Muscle.hamstrings, Muscle.core, Muscle.lowerBack],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Shadow_Boxing_Round',
    'Sombra de boxeo (Shadow Boxing)',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.core, Muscle.obliques, Muscle.calves],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Jumping_Lunges_Timed',
    'Zancadas con salto por tiempo',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Squat_Jumps_Timed',
    'Sentadillas con salto por tiempo',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'High_Knee_Run_Timed',
    'Skipping rodillas altas por tiempo',
    Muscle.quads,
    'Peso corporal',
    [Muscle.core, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Butt_Kicks_Timed',
    'Talones al glúteo por tiempo',
    Muscle.hamstrings,
    'Peso corporal',
    [Muscle.calves, Muscle.quads],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Inchworm_Walkouts_Timed',
    'Caminata de gusano (Inchworm)',
    Muscle.core,
    'Peso corporal',
    [Muscle.hamstrings, Muscle.shoulders],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Bear_Crawl_Timed',
    'Desplazamiento del oso (Bear Crawl)',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.quads],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Wall_Sit_Hold_Timed',
    'Sentadilla isométrica en pared',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'L_Sit_Tuck_Hold',
    'L-Sit en paralelas / silla',
    Muscle.core,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders, Muscle.quads],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Plank_Forearm_RKC_Timed',
    'Plancha de antebrazos estricta',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.glutes],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Dead_Bug_Isometric_Hold',
    'Dead Bug isométrico',
    Muscle.core,
    'Peso corporal',
    [Muscle.obliques],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'Single_Leg_Glute_Bridge_Hold',
    'Puente de glúteo a 1 pie isométrico',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Farmer_Carry_Timed',
    'Caminata del granjero por tiempo',
    Muscle.forearms,
    'Mancuernas',
    [Muscle.traps, Muscle.core, Muscle.glutes],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Lat_Wall_Stretch',
    'Estiramiento dorsal en pared',
    Muscle.lats,
    'Estiramiento',
    [Muscle.upperBack, Muscle.triceps],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Cross_Body_Shoulder_Stretch',
    'Estiramiento posterior de hombro',
    Muscle.shoulders,
    'Estiramiento',
    [Muscle.upperBack],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Overhead_Tricep_Stretch',
    'Estiramiento de tríceps tras nuca',
    Muscle.triceps,
    'Estiramiento',
    [Muscle.lats],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Forearm_Flexor_Stretch',
    'Estiramiento flexores de antebrazo',
    Muscle.forearms,
    'Estiramiento',
    [],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Forearm_Extensor_Stretch',
    'Estiramiento extensores de antebrazo',
    Muscle.forearms,
    'Estiramiento',
    [],
    [
      'Alinea muñecas y antebrazos con firmeza y agarre sólido.',
      'Ejecuta el recorrido completo o sostén la contracción isométrica.',
      'Controla la fase excéntrica evitando compensar con el hombro.',
    ],
  ),
  Exercise(
    'Seated_Butterfly_Stretch',
    'Estiramiento mariposa (aductores)',
    Muscle.adductors,
    'Estiramiento',
    [Muscle.glutes],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Frog_Adductor_Stretch',
    'Estiramiento rana (apertura cadera)',
    Muscle.adductors,
    'Estiramiento',
    [Muscle.glutes],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Couch_Stretch_Quad',
    'Couch Stretch (flexor y cuádriceps)',
    Muscle.quads,
    'Estiramiento',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Standing_Calf_Wall_Stretch',
    'Estiramiento de gemelo en pared',
    Muscle.calves,
    'Estiramiento',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Soleus_Bent_Knee_Stretch',
    'Estiramiento de sóleo (rodilla flexionada)',
    Muscle.calves,
    'Estiramiento',
    [],
    [
      'Mantén rodillas extendidas o flexionadas según el variante objetivo.',
      'Baja el talón buscando estiramiento completo durante 1–2 s.',
      'Sube hasta punta máxima con pausa de 1 s arriba sin rebotar.',
    ],
  ),
  Exercise(
    'Seated_Spinal_Twist',
    'Torsión espinal sentada',
    Muscle.lowerBack,
    'Estiramiento',
    [Muscle.obliques, Muscle.glutes],
    [
      'Mantén la columna neutra con el abdomen presurizado.',
      'Bisagra desde la cadera sin redondear la zona lumbar.',
      'Aprieta glúteos y extensores espinales al finalizar.',
    ],
  ),
  Exercise(
    'Supine_Knee_To_Chest',
    'Rodilla al pecho supina',
    Muscle.lowerBack,
    'Estiramiento',
    [Muscle.glutes],
    [
      'Mantén la columna neutra con el abdomen presurizado.',
      'Bisagra desde la cadera sin redondear la zona lumbar.',
      'Aprieta glúteos y extensores espinales al finalizar.',
    ],
  ),
  Exercise(
    'Thoracic_Foam_Roller_Stretch',
    'Extensión torácica en rodillo',
    Muscle.upperBack,
    'Estiramiento',
    [Muscle.chest],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Upper_Trap_Side_Neck_Stretch',
    'Estiramiento trapecio superior lateral',
    Muscle.traps,
    'Estiramiento',
    [],
    [
      'Mantén brazos extendidos y mirada neutral al frente.',
      'Eleva los hombros recto hacia las orejas haciendo una pausa arriba.',
      'Desciende completamente estirando las fibras superiores del trapecio.',
    ],
  ),
  Exercise(
    'Deep_Squat_Primal_Hold',
    'Sentadilla profunda pasiva (descanso)',
    Muscle.adductors,
    'Estiramiento',
    [Muscle.calves, Muscle.glutes, Muscle.lowerBack],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Seated_Forward_Fold_Stretch',
    'Pinza sentada (isquios y lumbar)',
    Muscle.hamstrings,
    'Estiramiento',
    [Muscle.lowerBack, Muscle.calves],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'World_Greatest_Hold_Side',
    'Estiramiento del corredor con rotación',
    Muscle.glutes,
    'Estiramiento',
    [Muscle.hamstrings, Muscle.upperBack],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Puppy_Pose_Shoulder_Stretch',
    'Postura del cachorro (dorsal y pecho)',
    Muscle.lats,
    'Estiramiento',
    [Muscle.shoulders, Muscle.chest],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'KB_Turkish_Get_Up',
    'Turkish Get-Up con kettlebell',
    Muscle.core,
    'Kettlebell',
    [Muscle.shoulders, Muscle.glutes, Muscle.quads],
    [
      'Realiza retroversión pélvica ligera y activa el transverso abdominal.',
      'Ejecuta el gesto desde la columna o pelvis evitando tirar del cuello.',
      'Sostén 1 s la contracción máxima y regresa con control total.',
    ],
  ),
  Exercise(
    'KB_Single_Arm_Swing',
    'Swing a 1 brazo con kettlebell',
    Muscle.glutes,
    'Kettlebell',
    [Muscle.hamstrings, Muscle.core, Muscle.forearms],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'KB_Snatch',
    'Arranque (Snatch) con kettlebell',
    Muscle.shoulders,
    'Kettlebell',
    [Muscle.glutes, Muscle.hamstrings, Muscle.core],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'KB_Front_Rack_Squat',
    'Sentadilla Front Rack con kettlebell',
    Muscle.quads,
    'Kettlebell',
    [Muscle.core, Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'KB_Double_Clean',
    'Cargada doble con kettlebells',
    Muscle.hamstrings,
    'Kettlebell',
    [Muscle.glutes, Muscle.upperBack, Muscle.forearms],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'KB_Windmill',
    'Molino (Windmill) con kettlebell',
    Muscle.obliques,
    'Kettlebell',
    [Muscle.shoulders, Muscle.hamstrings],
    [
      'Fija la cadera estable y alarga la columna vertebral.',
      'Rota o flexiona lateralmente usando la pared abdominal sin impulso.',
      'Mantén la respiración fluida durante toda la serie.',
    ],
  ),
  Exercise(
    'KB_Gorilla_Row',
    'Gorilla Row alterno con kettlebells',
    Muscle.upperBack,
    'Kettlebell',
    [Muscle.lats, Muscle.core, Muscle.hamstrings],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'KB_Cossack_Squat',
    'Sentadilla Cosaca con kettlebell',
    Muscle.adductors,
    'Kettlebell',
    [Muscle.quads, Muscle.glutes],
    [
      'Coloca la base estable manteniendo la pelvis nivelada.',
      'Abre o desplaza con control buscando estiramiento sin dolor articular.',
      'Contrae la cara interna del muslo cerrando suavemente al centro.',
    ],
  ),
  Exercise(
    'Muscle_Up_Bar',
    'Muscle-Up en barra fija',
    Muscle.lats,
    'Peso corporal',
    [Muscle.chest, Muscle.triceps, Muscle.core, Muscle.forearms],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Muscle_Up_Rings',
    'Muscle-Up en anillas',
    Muscle.lats,
    'Peso corporal',
    [Muscle.chest, Muscle.triceps, Muscle.core],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Skin_The_Cat_Rings',
    'Skin the Cat en anillas',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.lats, Muscle.core, Muscle.biceps],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Front_Lever_Tuck_Hold',
    'Front Lever Tuck isométrico',
    Muscle.lats,
    'Peso corporal',
    [Muscle.core, Muscle.upperBack],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Back_Lever_Tuck_Hold',
    'Back Lever Tuck isométrico',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.biceps, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Planche_Lean_Hold',
    'Planche Lean isométrico en piso',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.chest, Muscle.core, Muscle.forearms],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Pistol_Squat_Full',
    'Sentadilla Pistola completa (1 pierna)',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.core, Muscle.calves],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Shrimp_Squat',
    'Sentadilla Camarón (Shrimp Squat)',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Ring_Dips_Strict',
    'Fondos estrictos en anillas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders, Muscle.core],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Bar_Straight_Bar_Dip',
    'Fondos en barra recta',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.core, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Korean_Dips_Bar',
    'Fondos coreanos en barra',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.chest, Muscle.shoulders],
    [
      'Estabiliza hombros y codos en su eje fijo.',
      'Extiende por completo el codo sintiendo la contracción máxima.',
      'Regresa controlado manteniendo tensión en la cabeza larga.',
    ],
  ),
  Exercise(
    'Australian_Pullup_Wide',
    'Dominadas australianas agarre ancho',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.biceps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Clap_Pullup_Explosive',
    'Dominadas explosivas con palmada',
    Muscle.lats,
    'Peso corporal',
    [Muscle.biceps, Muscle.upperBack, Muscle.core],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'L_Sit_Pullup',
    'Dominadas en L-Sit',
    Muscle.lats,
    'Peso corporal',
    [Muscle.core, Muscle.biceps, Muscle.quads],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Typewriter_Pullup',
    'Dominadas Typewriter en barra',
    Muscle.lats,
    'Peso corporal',
    [Muscle.upperBack, Muscle.biceps, Muscle.forearms],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Archer_Pullup',
    'Dominadas Arquero en barra',
    Muscle.lats,
    'Peso corporal',
    [Muscle.upperBack, Muscle.biceps, Muscle.forearms],
    [
      'Inicia el movimiento deprimiendo los hombros y abriendo el pecho.',
      'Tira con los codos hacia la cadera maximizando la contracción dorsal.',
      'Extiende arriba permitiendo un estiramiento controlado sin colapsar.',
    ],
  ),
  Exercise(
    'Ring_Curl_Bicep',
    'Curl de bíceps en anillas',
    Muscle.biceps,
    'Peso corporal',
    [Muscle.core, Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Backpack_Bulgarian_Pause',
    'Búlgara con mochila y pausa 2 s',
    Muscle.quads,
    'Mochila',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Backpack_Floor_Press',
    'Floor Press con mochila cargada',
    Muscle.chest,
    'Mochila',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Backpack_Good_Morning',
    'Buenos días con mochila al frente',
    Muscle.hamstrings,
    'Mochila',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Backpack_Overhead_Press',
    'Press militar con mochila cargada',
    Muscle.shoulders,
    'Mochila',
    [Muscle.triceps, Muscle.core],
    [
      'Activa abdomen y glúteos manteniendo la pelvis neutra.',
      'Eleva o empuja en el plano escapular sin encoger trapecios.',
      'Baja en 2–3 segundos sosteniendo tensión continua en el deltoides.',
    ],
  ),
  Exercise(
    'Band_Squat_Pause',
    'Sentadilla con banda y pausa',
    Muscle.quads,
    'Ligas',
    [Muscle.glutes],
    [
      'Pies firmes en el ancho cómodo con rodillas alineadas al segundo dedo.',
      'Desciende profundo conservando el talón apoyado y torso firme.',
      'Empuja contra el suelo o plataforma hasta extender sin bloquear fuerte.',
    ],
  ),
  Exercise(
    'Band_Clamshell_Glute',
    'Almeja (Clamshell) con banda',
    Muscle.glutes,
    'Ligas',
    [],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Band_Monster_Walk',
    'Monster Walk lateral con banda',
    Muscle.glutes,
    'Ligas',
    [Muscle.adductors, Muscle.quads],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Band_Bicep_21s',
    'Curl 21s con banda elástica',
    Muscle.biceps,
    'Ligas',
    [Muscle.forearms],
    [
      'Fija los codos pegados a los costados sin adelantarlos.',
      'Flexiona de forma completa apretando el bíceps 1 s arriba.',
      'Extiende despacio evitando que el torso se balancee.',
    ],
  ),
  Exercise(
    'Band_Incline_Chest_Press',
    'Press inclinado con banda en puerta',
    Muscle.chest,
    'Ligas',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Adopta una postura estable con escápulas retraídas y pecho firme.',
      'Desciende con control hasta el estiramiento activo sin rebotar.',
      'Empuja de forma explosiva pero guiada manteniendo codos a 35–45°.',
    ],
  ),
  Exercise(
    'Band_Seated_Row',
    'Remo sentado con banda en pies',
    Muscle.upperBack,
    'Ligas',
    [Muscle.lats, Muscle.biceps],
    [
      'Sostén el pecho erguido y el cuello en línea neutra.',
      'Junta los omóplatos al final del tirón haciendo pausa de 1 s.',
      'Regresa controlado evitando rotar el tronco.',
    ],
  ),
  Exercise(
    'Band_Hamstring_Curl_Prone',
    'Curl femoral boca abajo con banda',
    Muscle.hamstrings,
    'Ligas',
    [],
    [
      'Mantén la pelvis estable y leve flexión fija en rodillas si es bisagra.',
      'Controla la excéntrica sintiendo estiramiento en la parte posterior del muslo.',
      'Regresa contrayendo isquiotibiales sin tirar de la espalda baja.',
    ],
  ),
  Exercise(
    'Band_Donkey_Kick',
    'Patada de glúteo con banda',
    Muscle.glutes,
    'Ligas',
    [Muscle.hamstrings],
    [
      'Empuja firme con los talones y mantén costillas abajo.',
      'Alcanza la extensión completa de cadera apretando glúteos 1–2 s.',
      'Baja controlado sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Machine_Incline_Chest_Press',
    'Press inclinado en máquina',
    Muscle.chest,
    'Máquina',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Ajusta el asiento para que las asas queden a la altura clavicular.',
      'Empuja sin despegar escápulas ni cabeza del respaldo.',
    ],
  ),
  Exercise(
    'Smith_Machine_Incline_Press',
    'Press inclinado en Smith',
    Muscle.chest,
    'Máquina Smith',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Ajusta el banco a 30° bajo la barra guiada.',
      'Baja a la parte alta del pecho y empuja en vertical.',
    ],
  ),
  Exercise(
    'Smith_Machine_Flat_Press',
    'Press plano en Smith',
    Muscle.chest,
    'Máquina Smith',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Alinea la barra sobre la línea media del pecho.',
      'Desciende controlado y empuja manteniendo hombros atrás.',
    ],
  ),
  Exercise(
    'Svend_Press_Standing',
    'Press Svend de pie',
    Muscle.chest,
    'Discos',
    [Muscle.shoulders, Muscle.core],
    [
      'Sujeta un disco entre ambas palmas frente al esternón.',
      'Extiende al frente apretando con fuerza hacia el centro.',
    ],
  ),
  Exercise(
    'Deficit_Pushup_Plates',
    'Flexiones en déficit con discos',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps, Muscle.core],
    [
      'Coloca manos sobre discos o libros firmes.',
      'Desciende más allá de la línea de las manos y empuja completo.',
    ],
  ),
  Exercise(
    'Chest_Supported_TBar_Row',
    'Remo en T con apoyo de pecho',
    Muscle.upperBack,
    'Máquina',
    [Muscle.lats, Muscle.biceps, Muscle.shoulders],
    [
      'Apoya el pecho firme en el cojín sin elevar costillas.',
      'Tira acercando escápulas y sostén 1 segundo arriba.',
    ],
  ),
  Exercise(
    'Single_Arm_Cable_Row',
    'Remo unilateral en polea',
    Muscle.lats,
    'Polea',
    [Muscle.upperBack, Muscle.obliques, Muscle.biceps],
    [
      'Tira del asa hacia la cadera manteniendo el torso estable.',
      'Permite ligera elongación dorsal al regresar.',
    ],
  ),
  Exercise(
    'Straight_Arm_Cable_Pulldown',
    'Pull-over en polea con brazos rectos',
    Muscle.lats,
    'Polea',
    [Muscle.triceps, Muscle.core],
    [
      'Con torso inclinado y codos firmes, lleva la barra hasta los muslos.',
      'Retorna controlado sintiendo el estiramiento dorsal.',
    ],
  ),
  Exercise(
    'Underhand_Lat_Pulldown',
    'Jalón supino en polea',
    Muscle.lats,
    'Polea',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Agarre supino al ancho de hombros con pecho erguido.',
      'Jala la barra hacia la parte alta del pecho.',
    ],
  ),
  Exercise(
    'Wide_Grip_Seated_Row',
    'Remo sentado agarre abierto',
    Muscle.upperBack,
    'Polea',
    [Muscle.shoulders, Muscle.traps, Muscle.biceps],
    [
      'Usa barra larga y tira hacia la boca del estómago.',
      'Abre los codos a 60° retrayendo escápulas.',
    ],
  ),
  Exercise(
    'Smith_Machine_Row',
    'Remo inclinado en Smith',
    Muscle.upperBack,
    'Máquina Smith',
    [Muscle.lats, Muscle.biceps, Muscle.lowerBack],
    [
      'Flexiona cadera a 45° manteniendo espalda neutra.',
      'Jala la barra guiada hacia el ombligo.',
    ],
  ),
  Exercise(
    'Scapular_Pullup_Hang',
    'Activación escapular colgado',
    Muscle.lats,
    'Barra fija',
    [Muscle.upperBack, Muscle.traps, Muscle.forearms],
    [
      'Cuelga con brazos extendidos y sin balanceo.',
      'Deprime y retrae escápulas elevando ligeramente el cuerpo.',
    ],
  ),
  Exercise(
    'Inverted_Row_Feet_Elevated',
    'Remo invertido pies elevados',
    Muscle.upperBack,
    'Barra fija',
    [Muscle.lats, Muscle.biceps, Muscle.core],
    [
      'Apoya talones en banco elevado y mantén cadera alineada.',
      'Lleva el pecho hacia la barra.',
    ],
  ),
  Exercise(
    'Cable_Face_Pull_Rope',
    'Face Pull con cuerda',
    Muscle.shoulders,
    'Polea',
    [Muscle.upperBack, Muscle.traps],
    [
      'Polea a la altura de la frente, agarre neutro.',
      'Jala hacia la cara rotando externamente las muñecas.',
    ],
  ),
  Exercise(
    'Arnold_Press_Seated',
    'Press Arnold sentado',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps, Muscle.upperBack],
    [
      'Inicia con palmas mirando hacia ti frente a la barbilla.',
      'Gira a pronación mientras extiendes por encima de la cabeza.',
    ],
  ),
  Exercise(
    'Upright_Row_EZ_Bar',
    'Remo al mentón barra Z',
    Muscle.shoulders,
    'Barra',
    [Muscle.traps, Muscle.biceps],
    [
      'Agarre ligeramente más ancho que hombros.',
      'Eleva codos hasta la línea del pecho, sin forzar muñecas.',
    ],
  ),
  Exercise(
    'Reverse_Pec_Deck',
    'Pájaros en Pec Deck inverso',
    Muscle.shoulders,
    'Máquina',
    [Muscle.upperBack, Muscle.traps],
    [
      'Pecho apoyado en el cojín frontal.',
      'Abre los brazos hacia atrás apretando deltoides posterior.',
    ],
  ),
  Exercise(
    'Barbell_Shrugs_Pause',
    'Encogimientos con barra y pausa',
    Muscle.traps,
    'Barra',
    [Muscle.forearms, Muscle.upperBack],
    [
      'Sostén la barra al frente con brazos totalmente rectos.',
      'Eleva hombros en vertical y sostén 2 segundos arriba.',
    ],
  ),
  Exercise(
    'Smith_Machine_Shrug',
    'Encogimientos en Smith',
    Muscle.traps,
    'Máquina Smith',
    [Muscle.forearms],
    [
      'Barra guiada frente a los muslos.',
      'Eleva hombros recto hacia las orejas con pausa.',
    ],
  ),
  Exercise(
    'Overhead_Cable_Triceps_Rope',
    'Extensión de tríceps sobre cabeza',
    Muscle.triceps,
    'Polea',
    [Muscle.shoulders, Muscle.core],
    [
      'De espaldas a la polea, codos apuntando arriba.',
      'Extiende antebrazos abriendo ligeramente la cuerda al final.',
    ],
  ),
  Exercise(
    'Straight_Bar_Pushdown',
    'Jalón de tríceps barra recta',
    Muscle.triceps,
    'Polea',
    [Muscle.forearms],
    [
      'Codos pegados a las costillas.',
      'Empuja la barra abajo hasta extensión completa.',
    ],
  ),
  Exercise(
    'Skull_Crusher_EZ',
    'Press francés con barra Z',
    Muscle.triceps,
    'Barra',
    [Muscle.chest, Muscle.forearms],
    [
      'Acostado, baja la barra hacia la frente o detrás de la cabeza.',
      'Extiende manteniendo húmeros estables.',
    ],
  ),
  Exercise(
    'Wrist_Curl_Forearm',
    'Curl de muñeca en banco',
    Muscle.forearms,
    'Mancuernas',
    [],
    [
      'Antebrazos apoyados en muslos o banco con palmas arriba.',
      'Flexiona y extiende solo las muñecas.',
    ],
  ),
  Exercise(
    'Reverse_Wrist_Curl',
    'Extensión de muñeca inversa',
    Muscle.forearms,
    'Mancuernas',
    [],
    [
      'Palmas abajo sobre el banco.',
      'Eleva los nudillos controlando el descenso.',
    ],
  ),
  Exercise(
    'Sissy_Squat_Support',
    'Sentadilla sissy asistida',
    Muscle.quads,
    'Peso corporal',
    [Muscle.core, Muscle.calves],
    [
      'Sujétate ligeramente de un soporte firme.',
      'Adelanta rodillas inclinando el torso recto atrás y vuelve.',
    ],
  ),
  Exercise(
    'Romanian_Deadlift_Smith',
    'Peso muerto rumano en Smith',
    Muscle.hamstrings,
    'Máquina Smith',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Empuja la cadera atrás manteniendo barra pegada al muslo.',
      'Desciende hasta estiramiento femoral y sube apretando glúteo.',
    ],
  ),
  Exercise(
    'Nordic_Hamstring_Negative',
    'Curl nórdico excéntrico',
    Muscle.hamstrings,
    'Peso corporal',
    [Muscle.glutes, Muscle.core],
    [
      'Asegura los tobillos y mantén cadera extendida.',
      'Desciende lo más lento posible frenando con femorales.',
    ],
  ),
  Exercise(
    'Bulgarian_Split_Squat_DB',
    'Sentadilla búlgara con mancuernas',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes, Muscle.hamstrings, Muscle.core],
    [
      'Empeine trasero sobre banco, pie delantero firme.',
      'Baja vertical manteniendo rodilla alineada con el pie.',
    ],
  ),
  Exercise(
    'Kettlebell_Goblet_Squat',
    'Sentadilla goblet kettlebell',
    Muscle.quads,
    'Kettlebell',
    [Muscle.glutes, Muscle.core, Muscle.upperBack],
    [
      'Sujeta el asa pegada al pecho con codos abajo.',
      'Baja entre las rodillas manteniendo pecho erguido.',
    ],
  ),
  Exercise(
    'Kettlebell_Swing_Russian',
    'Swing ruso con kettlebell',
    Muscle.glutes,
    'Kettlebell',
    [Muscle.hamstrings, Muscle.core, Muscle.lowerBack],
    [
      'Bisagra de cadera explosiva, brazos relajados.',
      'Impulsa la pesa hasta la altura del pecho con glúteos.',
    ],
  ),
  Exercise(
    'Cable_Woodchopper_High_Low',
    'Leñador en polea alta a baja',
    Muscle.obliques,
    'Polea',
    [Muscle.core, Muscle.shoulders],
    [
      'De lado a la polea, brazos casi extendidos.',
      'Rota torso y cadera en diagonal hacia la rodilla opuesta.',
    ],
  ),
  Exercise(
    'Cable_Pallof_Press_Hold',
    'Press Pallof isométrico en polea',
    Muscle.core,
    'Polea',
    [Muscle.obliques, Muscle.shoulders],
    [
      'Polea a la altura del esternón, de costado.',
      'Extiende al frente resistiendo la rotación.',
    ],
  ),
  Exercise(
    'Ab_Wheel_Kneeling_Hold',
    'Rueda abdominal de rodillas',
    Muscle.core,
    'Rueda abdominal',
    [Muscle.shoulders, Muscle.lats],
    [
      'Retroversión pélvica firme antes de rodar.',
      'Extiende hasta donde mantengas lumbar neutra y vuelve.',
    ],
  ),
  Exercise(
    'Hollow_Body_Hold_Time',
    'Plancha hueca (Hollow Hold)',
    Muscle.core,
    'Peso corporal',
    [Muscle.quads, Muscle.obliques],
    [
      'Pega la zona lumbar totalmente contra el suelo.',
      'Eleva escápulas y piernas tensando todo el abdomen.',
    ],
  ),
  Exercise(
    'Copenhagen_Plank_Hold',
    'Plancha Copenhague',
    Muscle.adductors,
    'Banco',
    [Muscle.obliques, Muscle.core],
    [
      'Apoya el pie o rodilla superior sobre un banco.',
      'Eleva la cadera formando una línea lateral firme.',
    ],
  ),
  Exercise(
    'Cable_Crunch_Kneeling',
    'Crunch en polea arrodillado',
    Muscle.core,
    'Polea',
    [Muscle.obliques],
    [
      'Sujeta la cuerda junto a la cabeza y fija las caderas.',
      'Flexiona la columna acercando costillas a la pelvis.',
    ],
  ),
  Exercise(
    'Battle_Ropes_Alternating',
    'Cuerdas de batalla alternas',
    Muscle.shoulders,
    'Cuerdas',
    [Muscle.core, Muscle.quads, Muscle.forearms],
    [
      'Posición de media sentadilla con abdomen tenso.',
      'Crea ondas rápidas y constantes alternando brazos.',
    ],
  ),
  Exercise(
    'Assault_Bike_Interval',
    'Bicicleta de aire (intervalos)',
    Muscle.quads,
    'Cardio',
    [Muscle.shoulders, Muscle.hamstrings, Muscle.glutes],
    [
      'Empuja y tira con brazos y piernas coordinados.',
      'Mantén cadencia intensa en bloques de trabajo.',
    ],
  ),
  Exercise(
    'Rowing_Ergometer_Interval',
    'Remo ergómetro (intervalos)',
    Muscle.upperBack,
    'Cardio',
    [Muscle.quads, Muscle.hamstrings, Muscle.lats, Muscle.core],
    [
      'Orden: piernas, inclinación leve de torso y luego brazos.',
      'Regresa en orden inverso con fluidez.',
    ],
  ),
  Exercise(
    'Stair_Climber_Steady',
    'Escaladora continua',
    Muscle.glutes,
    'Cardio',
    [Muscle.quads, Muscle.calves, Muscle.hamstrings],
    [
      'Postura erguida sin apoyarse en las barandas.',
      'Pasos completos impulsando con todo el pie.',
    ],
  ),
  Exercise(
    'Incline_Treadmill_Walk',
    'Caminata en pendiente',
    Muscle.glutes,
    'Cardio',
    [Muscle.calves, Muscle.hamstrings, Muscle.quads],
    [
      'Pendiente 8–12 % a ritmo firme sin sujetar la consola.',
      'Braceo natural y paso estable.',
    ],
  ),
  Exercise(
    'Thoracic_Open_Book_Stretch',
    'Apertura torácica (Open Book)',
    Muscle.upperBack,
    'Estiramiento',
    [Muscle.chest, Muscle.obliques],
    [
      'Acostado de lado con rodilla superior apoyada.',
      'Abre el brazo opuesto siguiendo la mano con la mirada.',
    ],
  ),
];

const Set<String> extraNoImageExerciseIds = {
  'Skip_Rope_Toes',
  'Towel_Shoulder_Rotations',
  'Wall_Slides_Mobility',
  'Pushup_Plus_Serratus',
  'Hip_Swings_Dynamic',
  'Ankle_Mobility_Wall',
  'Lunge_Squat_Mobility_Flow',
  'Chair_Elevated_Pike_Pushup',
  'Decline_Backpack_Pushup',
  'Pseudo_Planche_Pushup',
  'Chair_Bodyweight_Skullcrusher',
  'Chair_Dips_Backpack',
  'Diamond_Pushup_Pause',
  'Seated_Chair_Shoulder_Press',
  'Band_Dumbbell_Lateral_Dropset',
  'Front_Raise_Loaded',
  'Band_Bar_Tricep_Pushdown',
  'Overhead_Goblet_Tricep_Ext',
  'Archer_Floor_Pushup',
  'Hindu_Dive_Bomber_Pushup',
  'Wall_Handstand_Hold',
  'Tricep_Kickback_Band_DB',
  'Explosive_Plyo_Pushup',
  'Tiger_Bend_Pushup',
  'Floor_Pike_Pushup',
  'Table_Inverted_Row_Pronated',
  'Table_Inverted_Row_Supinated',
  'Door_Towel_Row',
  'Floor_YWT_Raises',
  'Towel_Stepped_Curl',
  'Backpack_DB_Shrugs',
  'Band_Assisted_Pullups',
  'Negative_Pullups',
  'Chair_One_Arm_Row',
  'Band_Face_Pull_Home',
  'Hammer_Curl_DB',
  'Zottman_Curl_DB',
  'Towel_Pronated_Curl',
  'Seated_Concentration_Curl',
  'Elevated_Table_Inverted_Row',
  'Floor_Towel_Pullup',
  'Superman_Swimmers_Floor',
  'Towel_Supinated_Curl',
  'Towel_Wring_Isometric',
  'Fist_Plank_Hold',
  'Band_Negative_Chinups',
  'Standing_Bent_Over_Backpack_Row',
  'Band_Straight_Arm_Pulldown',
  'Alternating_DB_Curl',
  'Bar_Grip_Dead_Hang',
  'Supinated_Floor_Planche_Hold',
  'Line_Hops_Timed',
  'Pogo_Jumps',
  'Skater_Jumps_Single_Leg',
  'Explosive_Chair_Step_Ups',
  'Single_Leg_Glute_Bridge_Pause',
  'Single_Leg_Step_Calf_Raise',
  'Russian_Twist_Backpack',
  'Slow_Bicycle_Crunch',
  'Side_Plank_Timed',
  'Bulgarian_Split_Squat_Chair',
  'DB_Romanian_Deadlift_Home',
  'Band_Woodchoppers',
  'Hanging_Straight_Leg_Raise',
  'Ab_Crunch_Machine',
  'Depth_Jumps',
  'Split_Jump_Lunges',
  'Burpees_Fast_Intervals',
  'Hollow_Body_Hold_Core',
  'V_Ups_Floor',
  'Mountain_Climbers_Fast',
  'Plank_RKC_Hold',
  'Stomach_Vacuum',
  'Band_Explosive_Slam_Pull',
  'Floor_Leg_Raises',
  'Decompression_Hang_Chair',
  'Cobra_Posture_Stretch',
  'Doorway_Chest_Stretch',
  'Hip_Hamstring_Mobility_Stretch',
  'Wall_Chin_Tucks',
  'Smith_Bench_Press',
  'Smith_Incline_Bench_Press',
  'Smith_Decline_Bench_Press',
  'Machine_Chest_Press_Converging',
  'Incline_Machine_Chest_Press',
  'Decline_Machine_Chest_Press',
  'Cable_Crossover_High_To_Low',
  'Cable_Crossover_Low_To_High',
  'Cable_Chest_Press_Standing',
  'Cable_Incline_Fly',
  'Dumbbell_Decline_Press',
  'Dumbbell_Flat_Fly',
  'Dumbbell_Incline_Fly',
  'Dumbbell_Squeeze_Press',
  'Barbell_Decline_Bench_Press',
  'Barbell_Larsen_Press',
  'Barbell_Spoto_Press',
  'Barbell_Floor_Press',
  'Weighted_Chest_Dips',
  'Ring_Pushups',
  'Ring_Fly',
  'Svend_Press_Plate',
  'Landmine_Chest_Press',
  'Pec_Deck_Single_Arm',
  'Seated_Cable_Fly_Mid',
  'Iso_Lateral_Chest_Press',
  'Wide_Grip_Bench_Press',
  'Paused_Barbell_Bench_Press',
  'Tempo_Dumbbell_Bench_Press',
  'Banded_Pushup_Heavy',
  'Incline_Close_Grip_DB_Press',
  'Decline_Cable_Fly',
  'Chest_Dip_Machine',
  'Pushup_Deficit_Handles',
  'Archer_Ring_Pushup',
  'Alternating_DB_Floor_Press',
  'Lat_Pulldown_Neutral_Grip',
  'Lat_Pulldown_Supinated',
  'Lat_Pulldown_Single_Arm',
  'Lat_Pulldown_Machine_Hammer',
  'Assisted_Pullup_Machine',
  'Seated_Cable_Row_Wide',
  'Seated_Cable_Row_Single_Arm',
  'Cable_Straight_Arm_Pulldown',
  'Cable_Rope_Pullover',
  'T_Bar_Row_Barbell',
  'T_Bar_Row_Chest_Supported',
  'Pendlay_Row_Barbell',
  'Seal_Row_Barbell',
  'Meadows_Row_Landmine',
  'Kroc_Row_Dumbbell',
  'Helms_Row_Incline',
  'Iso_Lateral_High_Row',
  'Iso_Lateral_Low_Row',
  'Iso_Lateral_Dorian_Row',
  'Smith_Bent_Over_Row',
  'Smith_Shrug',
  'Cable_Shrug',
  'Dumbbell_Shrug',
  'Trap_Bar_Shrug',
  'Cable_Face_Pull',
  'Chest_Supported_Reverse_Row',
  'Rack_Pull_Barbell',
  'Hyperextension_45_Back',
  'Reverse_Hyper_Machine',
  'Good_Morning_Barbell',
  'Ring_Row_Horizontal',
  'Weighted_Pullups',
  'Weighted_Chinups',
  'Snatch_Grip_High_Pull',
  'Yates_Row_Barbell',
  'Machine_Pullover_Nautilus',
  'Cable_Kelso_Shrug',
  'Archer_Ring_Row',
  'Overhead_Barbell_Press',
  'Seated_Barbell_OHP',
  'Push_Press_Barbell',
  'Smith_Shoulder_Press',
  'Machine_Shoulder_Press',
  'Landmine_Single_Arm_Press',
  'Cable_Lateral_Raise',
  'Machine_Lateral_Raise',
  'Leaning_DB_Lateral_Raise',
  'Egyptian_Cable_Lateral',
  'Reverse_Pec_Deck_Rear_Delt',
  'Cable_Rear_Delt_Fly',
  'Chest_Supported_Rear_Delt_Fly',
  'Cable_Front_Raise',
  'Plate_Front_Raise',
  'Barbell_Upright_Row_Wide',
  'Cable_Upright_Row',
  'DB_Y_Raise_Incline',
  'Bradford_Press_Barbell',
  'Seated_DB_Arnold_Press',
  'KB_Bottoms_Up_Press',
  'Single_Arm_DB_Push_Press',
  'Cable_External_Rotation',
  'Band_Pull_Apart',
  'Ring_Face_Pull',
  'Barbell_EZ_Curl',
  'Preacher_Curl_EZ',
  'Preacher_Curl_Machine',
  'Cable_Bayesian_Curl',
  'Cable_Curl_Straight_Bar',
  'Cable_Hammer_Curl_Rope',
  'High_Cable_Bicep_Curl',
  'Incline_DB_Curl',
  'Spider_Curl_DB',
  'Spider_Curl_EZ',
  'Cross_Body_Hammer_Curl',
  'Drag_Curl_Barbell',
  'Reverse_EZ_Curl',
  'Wrist_Curl_Barbell',
  'Reverse_Wrist_Curl_DB',
  'Behind_Back_Wrist_Curl',
  'Farmers_Walk_DB',
  'Plate_Pinch_Hold',
  'Cable_Reverse_Curl',
  'Waiter_Curl_DB',
  'Machine_Bicep_Curl_Seated',
  'Cheat_Barbell_Curl_Controlled',
  'Cable_Tricep_Pushdown_Rope',
  'Cable_Tricep_Pushdown_VBar',
  'Cable_Tricep_Pushdown_Straight',
  'Cable_Overhead_Katana_Ext',
  'Cable_Overhead_Rope_Ext',
  'Cable_Single_Arm_Pushdown',
  'Cable_Tricep_Kickback',
  'Reverse_Grip_Cable_Pushdown',
  'EZ_Bar_Skullcrusher',
  'DB_Skullcrusher',
  'Overhead_Dumbbell_Tricep_Ext',
  'JM_Press_Barbell',
  'Smith_Close_Grip_Press',
  'Tricep_Dip_Machine_Seated',
  'Assisted_Dip_Machine',
  'Incline_EZ_Skullcrusher',
  'Tate_Press_DB',
  'Ring_Tricep_Extension',
  'Cross_Body_Cable_Tricep_Ext',
  'Leg_Press_45',
  'Horizontal_Leg_Press',
  'Single_Leg_Press_45',
  'Hack_Squat_Machine',
  'Pendulum_Squat_Machine',
  'V_Squat_Machine',
  'Belt_Squat_Machine',
  'Smith_Squat',
  'Smith_Bulgarian_Split_Squat',
  'Leg_Extension_Machine',
  'Single_Leg_Extension',
  'Seated_Leg_Curl_Machine',
  'Lying_Leg_Curl_Machine',
  'Standing_Single_Leg_Curl',
  'Nordic_Hamstring_Curl',
  'Glute_Ham_Raise',
  'Stiff_Leg_Deadlift_BB',
  'Single_Leg_RDL_DB',
  'Cable_Pull_Through',
  'Hip_Thrust_Barbell',
  'Hip_Thrust_Machine',
  'Smith_Hip_Thrust',
  'Kas_Glute_Bridge',
  'Hip_Abduction_Machine',
  'Hip_Adduction_Machine',
  'Copenhagen_Adductor_Plank',
  'Cable_Glute_Kickback',
  'Cable_Hip_Abduction',
  'Cable_Hip_Adduction',
  'Kickback_Machine_Glute',
  'Standing_Calf_Raise_Machine',
  'Seated_Calf_Raise_Machine',
  'Leg_Press_Calf_Raise',
  'Smith_Calf_Raise',
  'Donkey_Calf_Raise',
  'Tibialis_Raise_Wall',
  'Zercher_Squat',
  'Safety_Bar_Squat',
  'Pause_Back_Squat',
  'Heel_Elevated_Goblet_Squat',
  'Walking_Lunges_DB',
  'Reverse_Lunge_Barbell',
  'Deficit_Reverse_Lunge_DB',
  'Curtsy_Lunge_DB',
  'Sumo_Squat_Dumbbell',
  'Trap_Bar_Deadlift',
  'Deficit_Deadlift_Barbell',
  'B_Stance_Hip_Thrust_DB',
  'B_Stance_RDL_DB',
  'Sissy_Squat_Weighted',
  'Adductor_Slide_Board',
  'Kettlebell_Sumo_Deadlift',
  'Box_Squat_Barbell',
  'Lateral_Lunge_DB',
  'Wall_Sit_Single_Leg',
  'Box_Jump',
  'Step_Down_Eccentric',
  'Slider_Hamstring_Curl',
  'Swiss_Ball_Leg_Curl',
  'Cable_Kneeling_Crunch',
  'Cable_Woodchopper',
  'Cable_Pallof_Press',
  'Band_Pallof_Press',
  'Decline_Weighted_Crunch',
  'Reverse_Crunch',
  'Dragon_Flag_Progression',
  'Toes_To_Bar',
  'Hanging_Oblique_Knee_Raise',
  'Cable_Side_Bend',
  'Landmine_180_Rotation',
  'Garhammer_Raise',
  'Ab_Wheel_Standing',
  'Stir_The_Pot_Stability',
  'Dead_Bug_Weighted',
  'Suitcase_Carry_DB',
  'Overhead_KB_Carry',
  'Hollow_Body_Rocks',
  'Windshield_Wipers_Floor',
  'Roman_Chair_Sit_Up',
  'Copenhagen_Side_Plank_Dynamic',
  'Power_Clean_Barbell',
  'Hang_Power_Clean',
  'Barbell_Thruster',
  'Overhead_Squat_Barbell',
  'Clean_And_Press_Barbell',
  'Barbell_Split_Squat',
  'Barbell_Reverse_Lunge_Front',
  'Landmine_RDL_Single',
  'Landmine_Squat_Press',
  'Barbell_Curl_Wide_Grip',
  'Barbell_Curl_Close_Grip',
  'Smith_RDL',
  'Smith_Split_Squat',
  'Smith_Inverted_Row',
  'Smith_Good_Morning',
  'Machine_Glute_Bridge',
  'Machine_Seated_Chest_Supported_Row',
  'Machine_Assisted_Chinup',
  'Machine_Rotary_Torso',
  'Machine_Back_Extension_Seated',
  'Cable_Kneeling_Lat_Pulldown',
  'Cable_Low_Row_VBar',
  'Cable_Y_Raise_Standing',
  'Cable_Lying_Bicep_Curl',
  'Cable_Concentration_Curl',
  'Cable_Squat_Row',
  'Cable_Split_Squat_Press',
  'Cable_Crunch_Standing_Side',
  'Dumbbell_Incline_Curl_Neutral',
  'Dumbbell_Seated_Press_Neutral',
  'Dumbbell_Lateral_Partial',
  'Dumbbell_Chest_Supported_Shrug',
  'Dumbbell_Deadlift_Conventional',
  'Dumbbell_Split_Squat_Deficit',
  'Dumbbell_Cross_Body_RDL',
  'Dumbbell_Bench_Dip_Weighted',
  'Dumbbell_Hex_Press',
  'Dumbbell_Preacher_Single_Arm',
  'Dumbbell_Cuban_Rotation',
  'Dumbbell_Windmill_Press',
  'Dumbbell_Halo_Standing',
  'Treadmill_Incline_Walk',
  'Treadmill_Tempo_Run',
  'Stationary_Bike_Moderate',
  'Assault_Air_Bike_Intervals',
  'Rowing_Machine_Ergometer',
  'Elliptical_Trainer',
  'StairMaster_Climber',
  'SkiErg_Machine',
  'Battle_Ropes_Waves',
  'Sled_Push_Heavy',
  'Sled_Pull_Reverse',
  'Kettlebell_Tabata_Swing',
  'Shadow_Boxing_Round',
  'Jumping_Lunges_Timed',
  'Squat_Jumps_Timed',
  'High_Knee_Run_Timed',
  'Butt_Kicks_Timed',
  'Inchworm_Walkouts_Timed',
  'Bear_Crawl_Timed',
  'Wall_Sit_Hold_Timed',
  'L_Sit_Tuck_Hold',
  'Plank_Forearm_RKC_Timed',
  'Dead_Bug_Isometric_Hold',
  'Single_Leg_Glute_Bridge_Hold',
  'Farmer_Carry_Timed',
  'Lat_Wall_Stretch',
  'Cross_Body_Shoulder_Stretch',
  'Overhead_Tricep_Stretch',
  'Forearm_Flexor_Stretch',
  'Forearm_Extensor_Stretch',
  'Seated_Butterfly_Stretch',
  'Frog_Adductor_Stretch',
  'Couch_Stretch_Quad',
  'Standing_Calf_Wall_Stretch',
  'Soleus_Bent_Knee_Stretch',
  'Seated_Spinal_Twist',
  'Supine_Knee_To_Chest',
  'Thoracic_Foam_Roller_Stretch',
  'Upper_Trap_Side_Neck_Stretch',
  'Deep_Squat_Primal_Hold',
  'Seated_Forward_Fold_Stretch',
  'World_Greatest_Hold_Side',
  'Puppy_Pose_Shoulder_Stretch',
  'KB_Turkish_Get_Up',
  'KB_Single_Arm_Swing',
  'KB_Snatch',
  'KB_Front_Rack_Squat',
  'KB_Double_Clean',
  'KB_Windmill',
  'KB_Gorilla_Row',
  'KB_Cossack_Squat',
  'Muscle_Up_Bar',
  'Muscle_Up_Rings',
  'Skin_The_Cat_Rings',
  'Front_Lever_Tuck_Hold',
  'Back_Lever_Tuck_Hold',
  'Planche_Lean_Hold',
  'Pistol_Squat_Full',
  'Shrimp_Squat',
  'Ring_Dips_Strict',
  'Bar_Straight_Bar_Dip',
  'Korean_Dips_Bar',
  'Australian_Pullup_Wide',
  'Clap_Pullup_Explosive',
  'L_Sit_Pullup',
  'Typewriter_Pullup',
  'Archer_Pullup',
  'Ring_Curl_Bicep',
  'Backpack_Bulgarian_Pause',
  'Backpack_Floor_Press',
  'Backpack_Good_Morning',
  'Backpack_Overhead_Press',
  'Band_Squat_Pause',
  'Band_Clamshell_Glute',
  'Band_Monster_Walk',
  'Band_Bicep_21s',
  'Band_Incline_Chest_Press',
  'Band_Seated_Row',
  'Band_Hamstring_Curl_Prone',
  'Band_Donkey_Kick',
  'Machine_Incline_Chest_Press',
  'Smith_Machine_Incline_Press',
  'Smith_Machine_Flat_Press',
  'Svend_Press_Standing',
  'Deficit_Pushup_Plates',
  'Chest_Supported_TBar_Row',
  'Single_Arm_Cable_Row',
  'Straight_Arm_Cable_Pulldown',
  'Underhand_Lat_Pulldown',
  'Wide_Grip_Seated_Row',
  'Smith_Machine_Row',
  'Scapular_Pullup_Hang',
  'Inverted_Row_Feet_Elevated',
  'Cable_Face_Pull_Rope',
  'Arnold_Press_Seated',
  'Upright_Row_EZ_Bar',
  'Reverse_Pec_Deck',
  'Barbell_Shrugs_Pause',
  'Smith_Machine_Shrug',
  'Overhead_Cable_Triceps_Rope',
  'Straight_Bar_Pushdown',
  'Skull_Crusher_EZ',
  'Wrist_Curl_Forearm',
  'Reverse_Wrist_Curl',
  'Sissy_Squat_Support',
  'Romanian_Deadlift_Smith',
  'Nordic_Hamstring_Negative',
  'Bulgarian_Split_Squat_DB',
  'Kettlebell_Goblet_Squat',
  'Kettlebell_Swing_Russian',
  'Cable_Woodchopper_High_Low',
  'Cable_Pallof_Press_Hold',
  'Ab_Wheel_Kneeling_Hold',
  'Hollow_Body_Hold_Time',
  'Copenhagen_Plank_Hold',
  'Cable_Crunch_Kneeling',
  'Battle_Ropes_Alternating',
  'Assault_Bike_Interval',
  'Rowing_Ergometer_Interval',
  'Stair_Climber_Steady',
  'Incline_Treadmill_Walk',
  'Thoracic_Open_Book_Stretch',
};

const Map<String, int> extraTimedSecondsById = {
  'Skip_Rope_Toes': 90,
  'Wall_Handstand_Hold': 40,
  'Towel_Wring_Isometric': 30,
  'Fist_Plank_Hold': 30,
  'Bar_Grip_Dead_Hang': 40,
  'Supinated_Floor_Planche_Hold': 30,
  'Line_Hops_Timed': 15,
  'Side_Plank_Timed': 30,
  'Burpees_Fast_Intervals': 45,
  'Hollow_Body_Hold_Core': 35,
  'Mountain_Climbers_Fast': 35,
  'Plank_RKC_Hold': 45,
  'Stomach_Vacuum': 20,
  'Decompression_Hang_Chair': 35,
  'Cobra_Posture_Stretch': 35,
  'Doorway_Chest_Stretch': 40,
  'Hip_Hamstring_Mobility_Stretch': 40,
  'Treadmill_Incline_Walk': 600,
  'Treadmill_Tempo_Run': 600,
  'Stationary_Bike_Moderate': 600,
  'Assault_Air_Bike_Intervals': 60,
  'Rowing_Machine_Ergometer': 300,
  'Elliptical_Trainer': 600,
  'StairMaster_Climber': 300,
  'SkiErg_Machine': 120,
  'Battle_Ropes_Waves': 30,
  'Sled_Push_Heavy': 30,
  'Sled_Pull_Reverse': 30,
  'Kettlebell_Tabata_Swing': 45,
  'Shadow_Boxing_Round': 120,
  'Jumping_Lunges_Timed': 30,
  'Squat_Jumps_Timed': 30,
  'High_Knee_Run_Timed': 30,
  'Butt_Kicks_Timed': 30,
  'Inchworm_Walkouts_Timed': 40,
  'Bear_Crawl_Timed': 30,
  'Wall_Sit_Hold_Timed': 45,
  'L_Sit_Tuck_Hold': 25,
  'Plank_Forearm_RKC_Timed': 45,
  'Dead_Bug_Isometric_Hold': 35,
  'Single_Leg_Glute_Bridge_Hold': 35,
  'Farmer_Carry_Timed': 45,
  'Lat_Wall_Stretch': 40,
  'Cross_Body_Shoulder_Stretch': 35,
  'Overhead_Tricep_Stretch': 35,
  'Forearm_Flexor_Stretch': 35,
  'Forearm_Extensor_Stretch': 35,
  'Seated_Butterfly_Stretch': 45,
  'Frog_Adductor_Stretch': 45,
  'Couch_Stretch_Quad': 45,
  'Standing_Calf_Wall_Stretch': 40,
  'Soleus_Bent_Knee_Stretch': 40,
  'Seated_Spinal_Twist': 40,
  'Supine_Knee_To_Chest': 40,
  'Thoracic_Foam_Roller_Stretch': 45,
  'Upper_Trap_Side_Neck_Stretch': 35,
  'Deep_Squat_Primal_Hold': 45,
  'Seated_Forward_Fold_Stretch': 45,
  'World_Greatest_Hold_Side': 40,
  'Puppy_Pose_Shoulder_Stretch': 40,
  'Front_Lever_Tuck_Hold': 25,
  'Back_Lever_Tuck_Hold': 25,
  'Planche_Lean_Hold': 25,
  'Kettlebell_Swing_Russian': 45,
  'Cable_Pallof_Press_Hold': 30,
  'Hollow_Body_Hold_Time': 35,
  'Copenhagen_Plank_Hold': 25,
  'Battle_Ropes_Alternating': 40,
  'Assault_Bike_Interval': 60,
  'Rowing_Ergometer_Interval': 60,
  'Stair_Climber_Steady': 180,
  'Incline_Treadmill_Walk': 180,
  'Thoracic_Open_Book_Stretch': 35,
};

const Map<String, double> extraBodyweightFactorById = {
  'Skip_Rope_Toes': 1.00,
  'Towel_Shoulder_Rotations': 0.25,
  'Wall_Slides_Mobility': 0.25,
  'Pushup_Plus_Serratus': 0.55,
  'Hip_Swings_Dynamic': 0.30,
  'Ankle_Mobility_Wall': 0.25,
  'Lunge_Squat_Mobility_Flow': 0.45,
  'Chair_Elevated_Pike_Pushup': 0.72,
  'Decline_Backpack_Pushup': 0.72,
  'Pseudo_Planche_Pushup': 0.68,
  'Chair_Bodyweight_Skullcrusher': 0.62,
  'Chair_Dips_Backpack': 0.72,
  'Diamond_Pushup_Pause': 0.65,
  'Archer_Floor_Pushup': 0.68,
  'Hindu_Dive_Bomber_Pushup': 0.66,
  'Wall_Handstand_Hold': 1.00,
  'Explosive_Plyo_Pushup': 0.68,
  'Tiger_Bend_Pushup': 0.66,
  'Floor_Pike_Pushup': 0.66,
  'Table_Inverted_Row_Pronated': 0.60,
  'Table_Inverted_Row_Supinated': 0.60,
  'Door_Towel_Row': 0.50,
  'Floor_YWT_Raises': 0.25,
  'Band_Assisted_Pullups': 0.78,
  'Negative_Pullups': 0.95,
  'Elevated_Table_Inverted_Row': 0.72,
  'Floor_Towel_Pullup': 0.45,
  'Superman_Swimmers_Floor': 0.30,
  'Fist_Plank_Hold': 0.44,
  'Band_Negative_Chinups': 0.80,
  'Bar_Grip_Dead_Hang': 1.00,
  'Supinated_Floor_Planche_Hold': 0.50,
  'Line_Hops_Timed': 1.00,
  'Pogo_Jumps': 1.00,
  'Skater_Jumps_Single_Leg': 0.85,
  'Explosive_Chair_Step_Ups': 0.72,
  'Single_Leg_Glute_Bridge_Pause': 0.48,
  'Single_Leg_Step_Calf_Raise': 0.85,
  'Russian_Twist_Backpack': 0.35,
  'Slow_Bicycle_Crunch': 0.35,
  'Side_Plank_Timed': 0.44,
  'Bulgarian_Split_Squat_Chair': 0.68,
  'Hanging_Straight_Leg_Raise': 0.60,
  'Depth_Jumps': 1.00,
  'Split_Jump_Lunges': 0.85,
  'Burpees_Fast_Intervals': 0.80,
  'Hollow_Body_Hold_Core': 0.45,
  'V_Ups_Floor': 0.50,
  'Mountain_Climbers_Fast': 0.48,
  'Plank_RKC_Hold': 0.45,
  'Stomach_Vacuum': 0.25,
  'Floor_Leg_Raises': 0.45,
  'Decompression_Hang_Chair': 0.85,
  'Cobra_Posture_Stretch': 0.30,
  'Doorway_Chest_Stretch': 0.25,
  'Hip_Hamstring_Mobility_Stretch': 0.25,
  'Wall_Chin_Tucks': 0.20,
  'Weighted_Chest_Dips': 0.85,
  'Ring_Pushups': 0.68,
  'Ring_Fly': 0.58,
  'Banded_Pushup_Heavy': 0.65,
  'Pushup_Deficit_Handles': 0.66,
  'Archer_Ring_Pushup': 0.72,
  'Ring_Row_Horizontal': 0.62,
  'Weighted_Pullups': 0.98,
  'Weighted_Chinups': 0.98,
  'Archer_Ring_Row': 0.68,
  'Ring_Face_Pull': 0.45,
  'Ring_Tricep_Extension': 0.58,
  'Nordic_Hamstring_Curl': 0.72,
  'Glute_Ham_Raise': 0.65,
  'Copenhagen_Adductor_Plank': 0.50,
  'Tibialis_Raise_Wall': 0.25,
  'Sissy_Squat_Weighted': 0.65,
  'Adductor_Slide_Board': 0.45,
  'Wall_Sit_Single_Leg': 0.72,
  'Box_Jump': 1.00,
  'Step_Down_Eccentric': 0.55,
  'Slider_Hamstring_Curl': 0.50,
  'Swiss_Ball_Leg_Curl': 0.50,
  'Reverse_Crunch': 0.40,
  'Dragon_Flag_Progression': 0.70,
  'Toes_To_Bar': 0.65,
  'Hanging_Oblique_Knee_Raise': 0.55,
  'Garhammer_Raise': 0.50,
  'Ab_Wheel_Standing': 0.65,
  'Stir_The_Pot_Stability': 0.48,
  'Hollow_Body_Rocks': 0.46,
  'Windshield_Wipers_Floor': 0.44,
  'Roman_Chair_Sit_Up': 0.50,
  'Copenhagen_Side_Plank_Dynamic': 0.52,
  'Smith_Inverted_Row': 0.60,
  'Dumbbell_Bench_Dip_Weighted': 0.72,
  'Battle_Ropes_Waves': 0.55,
  'Shadow_Boxing_Round': 0.55,
  'Jumping_Lunges_Timed': 0.55,
  'Squat_Jumps_Timed': 0.55,
  'High_Knee_Run_Timed': 0.55,
  'Butt_Kicks_Timed': 0.55,
  'Inchworm_Walkouts_Timed': 0.55,
  'Bear_Crawl_Timed': 0.55,
  'Wall_Sit_Hold_Timed': 0.55,
  'L_Sit_Tuck_Hold': 0.55,
  'Plank_Forearm_RKC_Timed': 0.55,
  'Dead_Bug_Isometric_Hold': 0.55,
  'Single_Leg_Glute_Bridge_Hold': 0.55,
  'Lat_Wall_Stretch': 0.25,
  'Cross_Body_Shoulder_Stretch': 0.25,
  'Overhead_Tricep_Stretch': 0.25,
  'Forearm_Flexor_Stretch': 0.25,
  'Forearm_Extensor_Stretch': 0.25,
  'Seated_Butterfly_Stretch': 0.25,
  'Frog_Adductor_Stretch': 0.25,
  'Couch_Stretch_Quad': 0.25,
  'Standing_Calf_Wall_Stretch': 0.25,
  'Soleus_Bent_Knee_Stretch': 0.25,
  'Seated_Spinal_Twist': 0.25,
  'Supine_Knee_To_Chest': 0.25,
  'Thoracic_Foam_Roller_Stretch': 0.25,
  'Upper_Trap_Side_Neck_Stretch': 0.25,
  'Deep_Squat_Primal_Hold': 0.25,
  'Seated_Forward_Fold_Stretch': 0.25,
  'World_Greatest_Hold_Side': 0.25,
  'Puppy_Pose_Shoulder_Stretch': 0.25,
  'Muscle_Up_Bar': 1.00,
  'Muscle_Up_Rings': 1.00,
  'Skin_The_Cat_Rings': 0.80,
  'Front_Lever_Tuck_Hold': 0.90,
  'Back_Lever_Tuck_Hold': 0.85,
  'Planche_Lean_Hold': 0.65,
  'Pistol_Squat_Full': 0.92,
  'Shrimp_Squat': 0.90,
  'Ring_Dips_Strict': 0.90,
  'Bar_Straight_Bar_Dip': 0.85,
  'Korean_Dips_Bar': 0.85,
  'Australian_Pullup_Wide': 0.58,
  'Clap_Pullup_Explosive': 1.00,
  'L_Sit_Pullup': 0.98,
  'Typewriter_Pullup': 0.98,
  'Archer_Pullup': 0.98,
  'Ring_Curl_Bicep': 0.50,
  'Backpack_Bulgarian_Pause': 0.68,
  'Band_Squat_Pause': 0.62,
  'Band_Clamshell_Glute': 0.25,
  'Band_Monster_Walk': 0.40,
  'Deficit_Pushup_Plates': 0.68,
  'Scapular_Pullup_Hang': 0.9,
  'Inverted_Row_Feet_Elevated': 0.72,
  'Sissy_Squat_Support': 0.72,
  'Nordic_Hamstring_Negative': 0.78,
  'Ab_Wheel_Kneeling_Hold': 0.55,
  'Hollow_Body_Hold_Time': 0.6,
  'Copenhagen_Plank_Hold': 0.65,
};

const Map<
  String,
  ({double met, String tempo, String breathing, List<String> commonMistakes})
>
extraBiomechanicsById = {
  'Skip_Rope_Toes': (
    met: 9.8,
    tempo: 'Continuo',
    breathing: 'Respira rítmico por nariz y boca.',
    commonMistakes: ['Saltar muy alto gastando energía innecesaria.'],
  ),
  'Towel_Shoulder_Rotations': (
    met: 3.0,
    tempo: '2-0-2',
    breathing: 'Exhala al abrir el pecho detrás.',
    commonMistakes: ['Doblar codos o arquear la lumbar.'],
  ),
  'Wall_Slides_Mobility': (
    met: 2.8,
    tempo: '3-1-2',
    breathing: 'Exhala deslizando los brazos arriba.',
    commonMistakes: ['Despegar la espalda baja arqueando.'],
  ),
  'Pushup_Plus_Serratus': (
    met: 3.8,
    tempo: '2-1-2',
    breathing: 'Exhala al separar omóplatos arriba.',
    commonMistakes: ['Doblar los codos en lugar de mover escápulas.'],
  ),
  'Hip_Swings_Dynamic': (
    met: 3.2,
    tempo: 'Fluido',
    breathing: 'Mantén respiración fluida.',
    commonMistakes: ['Encorvar la zona lumbar en la patada.'],
  ),
  'Ankle_Mobility_Wall': (
    met: 2.5,
    tempo: '2-2-2',
    breathing: 'Exhala al acercar la rodilla a la pared.',
    commonMistakes: ['Despegar el talón del suelo.'],
  ),
  'Lunge_Squat_Mobility_Flow': (
    met: 4.2,
    tempo: 'Controlado',
    breathing: 'Respira profundo en cada transición.',
    commonMistakes: ['Levantar talones o apurar el flujo.'],
  ),
  'Chair_Elevated_Pike_Pushup': (
    met: 6.2,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Abrir codos hacia los lados o perder tensión abdominal.'],
  ),
  'Decline_Backpack_Pushup': (
    met: 6.5,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la cadera o mirar hacia adelante tensando el cuello.',
    ],
  ),
  'Pseudo_Planche_Pushup': (
    met: 6.8,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Perder la inclinación hacia adelante al subir.'],
  ),
  'Chair_Bodyweight_Skullcrusher': (
    met: 5.2,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Separar los codos o arquear la espalda baja.'],
  ),
  'Chair_Dips_Backpack': (
    met: 5.8,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Adelantar hombros colapsando hacia adelante.'],
  ),
  'Diamond_Pushup_Pause': (
    met: 6.0,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Abrir codos o bajar la cadera primero.'],
  ),
  'Seated_Chair_Shoulder_Press': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Arquear la espalda baja buscando impulso.'],
  ),
  'Band_Dumbbell_Lateral_Dropset': (
    met: 4.5,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Balancear el torso o encoger trapecios.'],
  ),
  'Front_Raise_Loaded': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Subir por encima de la cabeza o columpiar.'],
  ),
  'Band_Bar_Tricep_Pushdown': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Adelantar codos o mover hombros.'],
  ),
  'Overhead_Goblet_Tricep_Ext': (
    met: 4.4,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Abrir codos o arquear costillas.'],
  ),
  'Archer_Floor_Pushup': (
    met: 6.6,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Torcer la cadera al desplazarse lateralmente.'],
  ),
  'Hindu_Dive_Bomber_Pushup': (
    met: 7.0,
    tempo: 'Fluido',
    breathing: 'Inhala al pasar abajo, exhala al elevar cadera.',
    commonMistakes: ['Perder control lumbar en la transición a cobra.'],
  ),
  'Wall_Handstand_Hold': (
    met: 6.5,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: ['Arquear la espalda baja tipo banana.'],
  ),
  'Tricep_Kickback_Band_DB': (
    met: 3.8,
    tempo: '2-2-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Balancear el peso o dejar caer el codo.'],
  ),
  'Explosive_Plyo_Pushup': (
    met: 8.2,
    tempo: 'Explosivo',
    breathing: 'Exhala rápido en cada empuje explosivo.',
    commonMistakes: ['Aterrizar con codos bloqueados.'],
  ),
  'Tiger_Bend_Pushup': (
    met: 6.5,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Subir un brazo antes que el otro sin control.'],
  ),
  'Floor_Pike_Pushup': (
    met: 5.8,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Bajar recto entre las manos en vez de formar trípode.'],
  ),
  'Table_Inverted_Row_Pronated': (
    met: 5.5,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Subir la cadera antes que el pecho.'],
  ),
  'Table_Inverted_Row_Supinated': (
    met: 5.6,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Tirar solo con muñecas o doblar cuello.'],
  ),
  'Door_Towel_Row': (
    met: 4.8,
    tempo: '2-2-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Arquear la zona lumbar al inclinarse.'],
  ),
  'Floor_YWT_Raises': (
    met: 3.3,
    tempo: '2-2-2',
    breathing: 'Exhala al elevar brazos y sostén 2 s.',
    commonMistakes: ['Arquear lumbar despegando muslos.'],
  ),
  'Towel_Stepped_Curl': (
    met: 3.6,
    tempo: '3-2-3',
    breathing: 'Exhala generando máxima tensión arriba.',
    commonMistakes: ['Adelantar codos o soltar tensión al bajar.'],
  ),
  'Backpack_DB_Shrugs': (
    met: 4.0,
    tempo: '2-2-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Rotar hombros en círculo.'],
  ),
  'Band_Assisted_Pullups': (
    met: 7.2,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Columpiarse usando impulso de piernas.'],
  ),
  'Negative_Pullups': (
    met: 6.8,
    tempo: '5-0-1',
    breathing: 'Inhala durante la bajada lenta de 4–5 s.',
    commonMistakes: ['Dejarse caer en la mitad final del recorrido.'],
  ),
  'Chair_One_Arm_Row': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Girar el hombro hacia arriba con el peso.'],
  ),
  'Band_Face_Pull_Home': (
    met: 3.8,
    tempo: '2-2-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Tirar hacia el pecho encogiendo trapecios.'],
  ),
  'Hammer_Curl_DB': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Balancear la espalda baja.'],
  ),
  'Zottman_Curl_DB': (
    met: 3.9,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Rotar la muñeca antes de completar la flexión.'],
  ),
  'Towel_Pronated_Curl': (
    met: 3.5,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Quebrar la muñeca hacia arriba.'],
  ),
  'Seated_Concentration_Curl': (
    met: 3.6,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Mover el hombro o usar impulso.'],
  ),
  'Elevated_Table_Inverted_Row': (
    met: 6.2,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Perder la línea recta del cuerpo dejando caer la cadera.',
    ],
  ),
  'Floor_Towel_Pullup': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Empujar con los pies en vez de traccionar con dorsales.'],
  ),
  'Superman_Swimmers_Floor': (
    met: 3.8,
    tempo: 'Continuo',
    breathing: 'Respira constante evitando contener el aire.',
    commonMistakes: ['Forzar la hiperextensión cervical.'],
  ),
  'Towel_Supinated_Curl': (
    met: 3.8,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Arquear la espalda para compensar.'],
  ),
  'Towel_Wring_Isometric': (
    met: 3.0,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: ['Relajar la presión antes de acabar el tiempo.'],
  ),
  'Fist_Plank_Hold': (
    met: 3.8,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: ['Doblar las muñecas hacia los lados.'],
  ),
  'Band_Negative_Chinups': (
    met: 7.0,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Cruzar piernas balanceando el cuerpo.'],
  ),
  'Standing_Bent_Over_Backpack_Row': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Redondear la espalda baja.'],
  ),
  'Band_Straight_Arm_Pulldown': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Flexionar demasiado los codos convirtiéndolo en tríceps.',
    ],
  ),
  'Alternating_DB_Curl': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Subir el hombro para ganar altura.'],
  ),
  'Bar_Grip_Dead_Hang': (
    met: 3.8,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: ['Dejar escapar la respiración o balancear piernas.'],
  ),
  'Supinated_Floor_Planche_Hold': (
    met: 4.8,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Flexionar codos perdiendo tensión en el tendón del bíceps.',
    ],
  ),
  'Line_Hops_Timed': (
    met: 9.2,
    tempo: 'Explosivo',
    breathing: 'Respira ligero al ritmo de los rebotes.',
    commonMistakes: ['Caer con talones pesados.'],
  ),
  'Pogo_Jumps': (
    met: 8.8,
    tempo: 'Explosivo',
    breathing: 'Exhala corto en cada contacto elástico.',
    commonMistakes: ['Flexionar demasiado rodillas o cadera.'],
  ),
  'Skater_Jumps_Single_Leg': (
    met: 8.5,
    tempo: 'Explosivo',
    breathing: 'Exhala al impulsarte lateralmente.',
    commonMistakes: ['Colapsar la rodilla hacia adentro al aterrizar.'],
  ),
  'Explosive_Chair_Step_Ups': (
    met: 7.6,
    tempo: 'Explosivo',
    breathing: 'Exhala al subir con potencia.',
    commonMistakes: ['Empujar con el dedo gordo de la pierna de suelo.'],
  ),
  'Single_Leg_Glute_Bridge_Pause': (
    met: 4.5,
    tempo: '2-2-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Dejar caer una cadera hacia el costado.'],
  ),
  'Single_Leg_Step_Calf_Raise': (
    met: 4.2,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Rebotar en la parte inferior.'],
  ),
  'Russian_Twist_Backpack': (
    met: 4.5,
    tempo: '2-0-2',
    breathing: 'Exhala en cada rotación lateral.',
    commonMistakes: ['Mover solo los brazos sin rotar la caja torácica.'],
  ),
  'Slow_Bicycle_Crunch': (
    met: 4.8,
    tempo: '2-1-2',
    breathing: 'Exhala en cada cruce codo-rodilla.',
    commonMistakes: ['Tirar de la cabeza con las manos o correr.'],
  ),
  'Side_Plank_Timed': (
    met: 3.8,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: ['Dejar caer la cadera hacia el suelo.'],
  ),
  'Bulgarian_Split_Squat_Chair': (
    met: 6.4,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Alinear ambos pies en una sola línea perdiendo equilibrio.',
    ],
  ),
  'DB_Romanian_Deadlift_Home': (
    met: 5.8,
    tempo: '3-1-1',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Redondear la espalda media o baja.'],
  ),
  'Band_Woodchoppers': (
    met: 5.4,
    tempo: 'Explosivo',
    breathing: 'Exhala fuerte al cruzar diagonalmente.',
    commonMistakes: ['Hacer el gesto solo con brazos.'],
  ),
  'Hanging_Straight_Leg_Raise': (
    met: 5.8,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Usar impulso y arquear la espalda baja al descender.'],
  ),
  'Ab_Crunch_Machine': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Tirar solo con los brazos o cuello.'],
  ),
  'Depth_Jumps': (
    met: 9.5,
    tempo: 'Explosivo',
    breathing: 'Exhala al despegar instantáneamente.',
    commonMistakes: [
      'Quedarse hundido en sentadilla mucho tiempo al aterrizar.',
    ],
  ),
  'Split_Jump_Lunges': (
    met: 8.8,
    tempo: 'Explosivo',
    breathing: 'Exhala en cada salto de cambio.',
    commonMistakes: ['Golpear la rodilla trasera contra el suelo.'],
  ),
  'Burpees_Fast_Intervals': (
    met: 10.5,
    tempo: 'Continuo',
    breathing: 'Respira rítmico sin pausar en el piso.',
    commonMistakes: ['Arquear la espalda baja al bajar a plancha.'],
  ),
  'Hollow_Body_Hold_Core': (
    met: 4.5,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: ['Despegar la espalda baja del piso.'],
  ),
  'V_Ups_Floor': (
    met: 5.5,
    tempo: '2-1-2',
    breathing: 'Exhala fuerte al cerrar la V.',
    commonMistakes: ['Encorvar cuello o flexionar demasiado rodillas.'],
  ),
  'Mountain_Climbers_Fast': (
    met: 8.0,
    tempo: 'Continuo',
    breathing: 'Respira corto y constante.',
    commonMistakes: ['Levantar la cadera en pico V.'],
  ),
  'Plank_RKC_Hold': (
    met: 5.0,
    tempo: 'Isométrico',
    breathing: 'Respiración corta con abdomen blindado.',
    commonMistakes: ['Arquear lumbar o relajar glúteos.'],
  ),
  'Stomach_Vacuum': (
    met: 2.2,
    tempo: 'Isométrico',
    breathing: 'Exhala todo el aire antes de succionar el ombligo.',
    commonMistakes: ['Inflar el pecho con aire nuevo durante la contracción.'],
  ),
  'Band_Explosive_Slam_Pull': (
    met: 6.2,
    tempo: 'Explosivo',
    breathing: 'Exhala potente al traccionar abajo.',
    commonMistakes: ['Arquear la espalda al subir.'],
  ),
  'Floor_Leg_Raises': (
    met: 4.4,
    tempo: '2-1-3',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: ['Despegar la espalda baja del piso al descender.'],
  ),
  'Decompression_Hang_Chair': (
    met: 2.8,
    tempo: 'Isométrico',
    breathing: 'Exhala profundo dejando caer la columna.',
    commonMistakes: ['Encoger hombros con rigidez sin respirar.'],
  ),
  'Cobra_Posture_Stretch': (
    met: 2.5,
    tempo: 'Isométrico',
    breathing: 'Respira amplio expandiendo costillas.',
    commonMistakes: ['Pinzar la espalda baja subiendo demasiado rápido.'],
  ),
  'Doorway_Chest_Stretch': (
    met: 2.3,
    tempo: 'Isométrico',
    breathing: 'Exhala avanzando suavemente el torso.',
    commonMistakes: ['Forzar con dolor en la parte frontal del hombro.'],
  ),
  'Hip_Hamstring_Mobility_Stretch': (
    met: 2.4,
    tempo: 'Isométrico',
    breathing: 'Respira profundo soltando tensión en cada exhalación.',
    commonMistakes: ['Encorvar la espalda redondeando lumbar.'],
  ),
  'Wall_Chin_Tucks': (
    met: 2.3,
    tempo: '2-3-2',
    breathing: 'Respira normal sin tensar mandíbula.',
    commonMistakes: ['Inclinar la cabeza hacia abajo o atrás.'],
  ),
  'Smith_Bench_Press': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Smith_Incline_Bench_Press': (
    met: 5.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Smith_Decline_Bench_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Machine_Chest_Press_Converging': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Incline_Machine_Chest_Press': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Decline_Machine_Chest_Press': (
    met: 4.7,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Cable_Crossover_High_To_Low': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Cable_Crossover_Low_To_High': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Cable_Chest_Press_Standing': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Cable_Incline_Fly': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Dumbbell_Decline_Press': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Dumbbell_Flat_Fly': (
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Dumbbell_Incline_Fly': (
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Dumbbell_Squeeze_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Barbell_Decline_Bench_Press': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Barbell_Larsen_Press': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Barbell_Spoto_Press': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Barbell_Floor_Press': (
    met: 5.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Weighted_Chest_Dips': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Ring_Pushups': (
    met: 6.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Ring_Fly': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Svend_Press_Plate': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Landmine_Chest_Press': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Pec_Deck_Single_Arm': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Seated_Cable_Fly_Mid': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Iso_Lateral_Chest_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Wide_Grip_Bench_Press': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Paused_Barbell_Bench_Press': (
    met: 5.7,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Tempo_Dumbbell_Bench_Press': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Banded_Pushup_Heavy': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Incline_Close_Grip_DB_Press': (
    met: 5.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Decline_Cable_Fly': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Chest_Dip_Machine': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Pushup_Deficit_Handles': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Archer_Ring_Pushup': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Alternating_DB_Floor_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Lat_Pulldown_Neutral_Grip': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Lat_Pulldown_Supinated': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Lat_Pulldown_Single_Arm': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Lat_Pulldown_Machine_Hammer': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Assisted_Pullup_Machine': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Seated_Cable_Row_Wide': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Seated_Cable_Row_Single_Arm': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Cable_Straight_Arm_Pulldown': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Cable_Rope_Pullover': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'T_Bar_Row_Barbell': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'T_Bar_Row_Chest_Supported': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Pendlay_Row_Barbell': (
    met: 6.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Seal_Row_Barbell': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Meadows_Row_Landmine': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Kroc_Row_Dumbbell': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Helms_Row_Incline': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Iso_Lateral_High_Row': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Iso_Lateral_Low_Row': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Iso_Lateral_Dorian_Row': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Smith_Bent_Over_Row': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Smith_Shrug': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Cable_Shrug': (
    met: 4.1,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Dumbbell_Shrug': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Trap_Bar_Shrug': (
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Cable_Face_Pull': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Chest_Supported_Reverse_Row': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Rack_Pull_Barbell': (
    met: 6.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Redondear la columna bajo carga externa.',
      'Hiperextender bruscamente al final de la repetición.',
    ],
  ),
  'Hyperextension_45_Back': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Redondear la columna bajo carga externa.',
      'Hiperextender bruscamente al final de la repetición.',
    ],
  ),
  'Reverse_Hyper_Machine': (
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Redondear la columna bajo carga externa.',
      'Hiperextender bruscamente al final de la repetición.',
    ],
  ),
  'Good_Morning_Barbell': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Redondear la columna bajo carga externa.',
      'Hiperextender bruscamente al final de la repetición.',
    ],
  ),
  'Ring_Row_Horizontal': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Weighted_Pullups': (
    met: 8.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Weighted_Chinups': (
    met: 8.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Snatch_Grip_High_Pull': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Yates_Row_Barbell': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Machine_Pullover_Nautilus': (
    met: 4.7,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Cable_Kelso_Shrug': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Archer_Ring_Row': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Overhead_Barbell_Press': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Seated_Barbell_OHP': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Push_Press_Barbell': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Smith_Shoulder_Press': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Machine_Shoulder_Press': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Landmine_Single_Arm_Press': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Cable_Lateral_Raise': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Machine_Lateral_Raise': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Leaning_DB_Lateral_Raise': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Egyptian_Cable_Lateral': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Reverse_Pec_Deck_Rear_Delt': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Cable_Rear_Delt_Fly': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Chest_Supported_Rear_Delt_Fly': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Cable_Front_Raise': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Plate_Front_Raise': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Barbell_Upright_Row_Wide': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Cable_Upright_Row': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'DB_Y_Raise_Incline': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Bradford_Press_Barbell': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Seated_DB_Arnold_Press': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'KB_Bottoms_Up_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Single_Arm_DB_Push_Press': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Cable_External_Rotation': (
    met: 2.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Band_Pull_Apart': (
    met: 3.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Ring_Face_Pull': (
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Barbell_EZ_Curl': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Preacher_Curl_EZ': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Preacher_Curl_Machine': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cable_Bayesian_Curl': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cable_Curl_Straight_Bar': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cable_Hammer_Curl_Rope': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'High_Cable_Bicep_Curl': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Incline_DB_Curl': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Spider_Curl_DB': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Spider_Curl_EZ': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cross_Body_Hammer_Curl': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Drag_Curl_Barbell': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Reverse_EZ_Curl': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Wrist_Curl_Barbell': (
    met: 3.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Reverse_Wrist_Curl_DB': (
    met: 2.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Behind_Back_Wrist_Curl': (
    met: 3.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Farmers_Walk_DB': (
    met: 6.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Plate_Pinch_Hold': (
    met: 3.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Cable_Reverse_Curl': (
    met: 3.7,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Waiter_Curl_DB': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Machine_Bicep_Curl_Seated': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cheat_Barbell_Curl_Controlled': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cable_Tricep_Pushdown_Rope': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Cable_Tricep_Pushdown_VBar': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Cable_Tricep_Pushdown_Straight': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Cable_Overhead_Katana_Ext': (
    met: 4.1,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Cable_Overhead_Rope_Ext': (
    met: 4.1,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Cable_Single_Arm_Pushdown': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Cable_Tricep_Kickback': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Reverse_Grip_Cable_Pushdown': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'EZ_Bar_Skullcrusher': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'DB_Skullcrusher': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Overhead_Dumbbell_Tricep_Ext': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'JM_Press_Barbell': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Smith_Close_Grip_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Tricep_Dip_Machine_Seated': (
    met: 4.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Assisted_Dip_Machine': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Incline_EZ_Skullcrusher': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Tate_Press_DB': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Ring_Tricep_Extension': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Cross_Body_Cable_Tricep_Ext': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Leg_Press_45': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Horizontal_Leg_Press': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Single_Leg_Press_45': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Hack_Squat_Machine': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Pendulum_Squat_Machine': (
    met: 6.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'V_Squat_Machine': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Belt_Squat_Machine': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Smith_Squat': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Smith_Bulgarian_Split_Squat': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Leg_Extension_Machine': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Single_Leg_Extension': (
    met: 4.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Seated_Leg_Curl_Machine': (
    met: 4.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Lying_Leg_Curl_Machine': (
    met: 4.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Standing_Single_Leg_Curl': (
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Nordic_Hamstring_Curl': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Glute_Ham_Raise': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Stiff_Leg_Deadlift_BB': (
    met: 6.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Single_Leg_RDL_DB': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Cable_Pull_Through': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Hip_Thrust_Barbell': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Hip_Thrust_Machine': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Smith_Hip_Thrust': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Kas_Glute_Bridge': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Hip_Abduction_Machine': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Hip_Adduction_Machine': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Copenhagen_Adductor_Plank': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Cable_Glute_Kickback': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Cable_Hip_Abduction': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Cable_Hip_Adduction': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Kickback_Machine_Glute': (
    met: 4.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Standing_Calf_Raise_Machine': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Seated_Calf_Raise_Machine': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Leg_Press_Calf_Raise': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Smith_Calf_Raise': (
    met: 4.1,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Donkey_Calf_Raise': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Tibialis_Raise_Wall': (
    met: 3.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Zercher_Squat': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Safety_Bar_Squat': (
    met: 6.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Pause_Back_Squat': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Heel_Elevated_Goblet_Squat': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Walking_Lunges_DB': (
    met: 6.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Reverse_Lunge_Barbell': (
    met: 6.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Deficit_Reverse_Lunge_DB': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Curtsy_Lunge_DB': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Sumo_Squat_Dumbbell': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Trap_Bar_Deadlift': (
    met: 7.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Deficit_Deadlift_Barbell': (
    met: 7.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'B_Stance_Hip_Thrust_DB': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'B_Stance_RDL_DB': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Sissy_Squat_Weighted': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Adductor_Slide_Board': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Kettlebell_Sumo_Deadlift': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Box_Squat_Barbell': (
    met: 6.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Lateral_Lunge_DB': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Wall_Sit_Single_Leg': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Box_Jump': (
    met: 9.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Step_Down_Eccentric': (
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Slider_Hamstring_Curl': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Swiss_Ball_Leg_Curl': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Cable_Kneeling_Crunch': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Cable_Woodchopper': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Cable_Pallof_Press': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Band_Pallof_Press': (
    met: 3.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Decline_Weighted_Crunch': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Reverse_Crunch': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Dragon_Flag_Progression': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Toes_To_Bar': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Hanging_Oblique_Knee_Raise': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Cable_Side_Bend': (
    met: 3.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Landmine_180_Rotation': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Garhammer_Raise': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Ab_Wheel_Standing': (
    met: 6.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Stir_The_Pot_Stability': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Dead_Bug_Weighted': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Suitcase_Carry_DB': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Overhead_KB_Carry': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Hollow_Body_Rocks': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Windshield_Wipers_Floor': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Roman_Chair_Sit_Up': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Copenhagen_Side_Plank_Dynamic': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Power_Clean_Barbell': (
    met: 8.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Hang_Power_Clean': (
    met: 7.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Barbell_Thruster': (
    met: 8.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Overhead_Squat_Barbell': (
    met: 7.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Clean_And_Press_Barbell': (
    met: 8.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Barbell_Split_Squat': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Barbell_Reverse_Lunge_Front': (
    met: 6.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Landmine_RDL_Single': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Landmine_Squat_Press': (
    met: 6.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Barbell_Curl_Wide_Grip': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Barbell_Curl_Close_Grip': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Smith_RDL': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Smith_Split_Squat': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Smith_Inverted_Row': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Smith_Good_Morning': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Machine_Glute_Bridge': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Machine_Seated_Chest_Supported_Row': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Machine_Assisted_Chinup': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Machine_Rotary_Torso': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Machine_Back_Extension_Seated': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Redondear la columna bajo carga externa.',
      'Hiperextender bruscamente al final de la repetición.',
    ],
  ),
  'Cable_Kneeling_Lat_Pulldown': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Cable_Low_Row_VBar': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Cable_Y_Raise_Standing': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Cable_Lying_Bicep_Curl': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cable_Concentration_Curl': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Cable_Squat_Row': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Cable_Split_Squat_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Cable_Crunch_Standing_Side': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'Dumbbell_Incline_Curl_Neutral': (
    met: 3.9,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Dumbbell_Seated_Press_Neutral': (
    met: 5.3,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Dumbbell_Lateral_Partial': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Dumbbell_Chest_Supported_Shrug': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Dumbbell_Deadlift_Conventional': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Dumbbell_Split_Squat_Deficit': (
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Dumbbell_Cross_Body_RDL': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Dumbbell_Bench_Dip_Weighted': (
    met: 5.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Dumbbell_Hex_Press': (
    met: 5.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Dumbbell_Preacher_Single_Arm': (
    met: 3.7,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Dumbbell_Cuban_Rotation': (
    met: 3.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Dumbbell_Windmill_Press': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Dumbbell_Halo_Standing': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Treadmill_Incline_Walk': (
    met: 6.0,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Treadmill_Tempo_Run': (
    met: 9.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Stationary_Bike_Moderate': (
    met: 6.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Assault_Air_Bike_Intervals': (
    met: 10.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Rowing_Machine_Ergometer': (
    met: 8.5,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Elliptical_Trainer': (
    met: 5.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'StairMaster_Climber': (
    met: 8.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'SkiErg_Machine': (
    met: 8.2,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Battle_Ropes_Waves': (
    met: 9.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Sled_Push_Heavy': (
    met: 9.5,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Sled_Pull_Reverse': (
    met: 8.5,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Kettlebell_Tabata_Swing': (
    met: 9.6,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Shadow_Boxing_Round': (
    met: 7.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Jumping_Lunges_Timed': (
    met: 9.2,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Squat_Jumps_Timed': (
    met: 8.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'High_Knee_Run_Timed': (
    met: 8.6,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Butt_Kicks_Timed': (
    met: 7.5,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Inchworm_Walkouts_Timed': (
    met: 5.2,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Bear_Crawl_Timed': (
    met: 6.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Wall_Sit_Hold_Timed': (
    met: 4.2,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'L_Sit_Tuck_Hold': (
    met: 4.8,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Plank_Forearm_RKC_Timed': (
    met: 4.0,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Dead_Bug_Isometric_Hold': (
    met: 3.2,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'Single_Leg_Glute_Bridge_Hold': (
    met: 3.6,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Farmer_Carry_Timed': (
    met: 6.5,
    tempo: 'Continuo',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Lat_Wall_Stretch': (
    met: 2.2,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Cross_Body_Shoulder_Stretch': (
    met: 2.1,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Overhead_Tricep_Stretch': (
    met: 2.1,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Forearm_Flexor_Stretch': (
    met: 2.0,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Forearm_Extensor_Stretch': (
    met: 2.0,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Soltar el agarre bruscamente o compensar con muñeca flexionada.',
      'Usar exceso de carga que impide completar el rango.',
    ],
  ),
  'Seated_Butterfly_Stretch': (
    met: 2.2,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Frog_Adductor_Stretch': (
    met: 2.3,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Couch_Stretch_Quad': (
    met: 2.4,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Standing_Calf_Wall_Stretch': (
    met: 2.1,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Soleus_Bent_Knee_Stretch': (
    met: 2.1,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Hacer rebotes cortos aprovechando el tendón sin pausa.',
      'Flexionar la rodilla en variantes de gemelo recto.',
    ],
  ),
  'Seated_Spinal_Twist': (
    met: 2.2,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Redondear la columna bajo carga externa.',
      'Hiperextender bruscamente al final de la repetición.',
    ],
  ),
  'Supine_Knee_To_Chest': (
    met: 2.1,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Redondear la columna bajo carga externa.',
      'Hiperextender bruscamente al final de la repetición.',
    ],
  ),
  'Thoracic_Foam_Roller_Stretch': (
    met: 2.3,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Upper_Trap_Side_Neck_Stretch': (
    met: 2.0,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de subir en vertical.',
      'Acortar el rango y usar impulso de rodillas.',
    ],
  ),
  'Deep_Squat_Primal_Hold': (
    met: 2.6,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Seated_Forward_Fold_Stretch': (
    met: 2.2,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'World_Greatest_Hold_Side': (
    met: 2.8,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Puppy_Pose_Shoulder_Stretch': (
    met: 2.2,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'KB_Turkish_Get_Up': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Dejar caer la zona lumbar arqueando en exceso.',
      'Contener la respiración o tirar del cuello con las manos.',
    ],
  ),
  'KB_Single_Arm_Swing': (
    met: 8.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'KB_Snatch': (
    met: 9.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'KB_Front_Rack_Squat': (
    met: 6.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'KB_Double_Clean': (
    met: 7.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'KB_Windmill': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Girar solo los brazos dejando el torso quieto.',
      'Arquear la espalda baja durante el recorrido.',
    ],
  ),
  'KB_Gorilla_Row': (
    met: 6.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'KB_Cossack_Squat': (
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Forzar el rango con rebotes bruscos.',
      'Inclinar la pelvis rompiendo la simetría.',
    ],
  ),
  'Muscle_Up_Bar': (
    met: 8.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Muscle_Up_Rings': (
    met: 8.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Skin_The_Cat_Rings': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Front_Lever_Tuck_Hold': (
    met: 6.0,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Back_Lever_Tuck_Hold': (
    met: 5.8,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Planche_Lean_Hold': (
    met: 5.5,
    tempo: 'Isométrico',
    breathing: 'Respira de forma rítmica y diafragmática sin contener el aire.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Pistol_Squat_Full': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Shrimp_Squat': (
    met: 6.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Ring_Dips_Strict': (
    met: 7.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Bar_Straight_Bar_Dip': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Korean_Dips_Bar': (
    met: 6.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Separar los codos rompiendo la línea de palanca.',
      'Dejar caer el peso sin fase excéntrica controlada.',
    ],
  ),
  'Australian_Pullup_Wide': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Clap_Pullup_Explosive': (
    met: 8.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'L_Sit_Pullup': (
    met: 8.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Typewriter_Pullup': (
    met: 8.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Archer_Pullup': (
    met: 8.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Tirar principalmente con bíceps sin deprimir escápulas.',
      'Encorvar la espalda al perder firmeza del abdomen.',
    ],
  ),
  'Ring_Curl_Bicep': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Backpack_Bulgarian_Pause': (
    met: 6.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Backpack_Floor_Press': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Backpack_Good_Morning': (
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Backpack_Overhead_Press': (
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Encoger el cuello o arquear la zona lumbar al subir.',
      'Balancear el torso con impulso en lugar de aislar.',
    ],
  ),
  'Band_Squat_Pause': (
    met: 5.5,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Permitir que las rodillas colapsen hacia adentro (valgo).',
      'Levantar los talones o cortar la profundidad útil.',
    ],
  ),
  'Band_Clamshell_Glute': (
    met: 3.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Band_Monster_Walk': (
    met: 4.2,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Band_Bicep_21s': (
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar cadera o espalda baja para iniciar la repetición.',
      'Acortar la extensión inferior reduciendo el rango efectivo.',
    ],
  ),
  'Band_Incline_Chest_Press': (
    met: 4.6,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Abrir codos a 90° sobrecargando la cápsula del hombro.',
      'Rebotar en la parte baja perdiendo tensión mecánica.',
    ],
  ),
  'Band_Seated_Row': (
    met: 4.4,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Usar inercia lumbar para terminar el tirón.',
      'Subir los hombros hacia las orejas restando trabajo al romboides.',
    ],
  ),
  'Band_Hamstring_Curl_Prone': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Doblar excesivamente la zona lumbar al bajar.',
      'Perder tensión acelerando la bajada sin control.',
    ],
  ),
  'Band_Donkey_Kick': (
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Inhala en la fase excéntrica controlada y exhala en el esfuerzo.',
    commonMistakes: [
      'Arquear la espalda baja en lugar de extender la cadera.',
      'Despegar talones transfiriendo el esfuerzo a la rodilla.',
    ],
  ),
  'Machine_Incline_Chest_Press': (
    met: 5.0,
    tempo: '3-0-1',
    breathing: 'Exhala al extender, inhala controlando el descenso.',
    commonMistakes: ['Bloquear bruscamente los codos.'],
  ),
  'Smith_Machine_Incline_Press': (
    met: 5.2,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar, exhala al empujar.',
    commonMistakes: ['Banco demasiado vertical cargando solo deltoides.'],
  ),
  'Smith_Machine_Flat_Press': (
    met: 5.0,
    tempo: '3-1-1',
    breathing: 'Exhala en la fase concéntrica.',
    commonMistakes: ['Abrir codos a 90° generando molestia en hombro.'],
  ),
  'Svend_Press_Standing': (
    met: 3.8,
    tempo: '2-2-2',
    breathing: 'Mantén respiración constante sin aguantar el aire.',
    commonMistakes: ['Elevar hombros hacia las orejas.'],
  ),
  'Deficit_Pushup_Plates': (
    met: 6.2,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar, exhala al empujar.',
    commonMistakes: ['Dejar caer la cadera perdiendo línea de plancha.'],
  ),
  'Chest_Supported_TBar_Row': (
    met: 5.5,
    tempo: '2-1-2',
    breathing: 'Exhala al tirar, inhala al estirar.',
    commonMistakes: ['Usar impulso despegando el pecho del soporte.'],
  ),
  'Single_Arm_Cable_Row': (
    met: 4.8,
    tempo: '2-1-2',
    breathing: 'Exhala al llevar el codo atrás.',
    commonMistakes: ['Rotar el tronco exageradamente.'],
  ),
  'Straight_Arm_Cable_Pulldown': (
    met: 4.5,
    tempo: '3-1-1',
    breathing: 'Exhala al bajar hacia los muslos.',
    commonMistakes: ['Doblar codos convirtiéndolo en extensión de tríceps.'],
  ),
  'Underhand_Lat_Pulldown': (
    met: 5.0,
    tempo: '2-1-2',
    breathing: 'Exhala al jalar, inhala al subir.',
    commonMistakes: ['Inclinarse demasiado atrás balanceando la carga.'],
  ),
  'Wide_Grip_Seated_Row': (
    met: 5.0,
    tempo: '2-1-2',
    breathing: 'Exhala al cerrar escápulas.',
    commonMistakes: ['Encoger trapecios hacia el cuello.'],
  ),
  'Smith_Machine_Row': (
    met: 5.2,
    tempo: '2-1-2',
    breathing: 'Exhala al subir la barra.',
    commonMistakes: ['Dar tirones con la zona lumbar.'],
  ),
  'Scapular_Pullup_Hang': (
    met: 4.0,
    tempo: '1-2-2',
    breathing: 'Exhala al activar escápulas.',
    commonMistakes: ['Flexionar codos ayudándose con bíceps.'],
  ),
  'Inverted_Row_Feet_Elevated': (
    met: 5.8,
    tempo: '2-1-2',
    breathing: 'Exhala al subir, inhala al bajar.',
    commonMistakes: ['Hundir la cadera durante el tirón.'],
  ),
  'Cable_Face_Pull_Rope': (
    met: 4.0,
    tempo: '2-2-2',
    breathing: 'Exhala al abrir y rotar externamente.',
    commonMistakes: ['Usar exceso de peso inclinándose hacia atrás.'],
  ),
  'Arnold_Press_Seated': (
    met: 5.2,
    tempo: '2-0-2',
    breathing: 'Exhala al extender arriba.',
    commonMistakes: ['Arquear la espalda baja en la cima.'],
  ),
  'Upright_Row_EZ_Bar': (
    met: 4.8,
    tempo: '2-1-2',
    breathing: 'Exhala al subir los codos.',
    commonMistakes: ['Usar agarre demasiado estrecho irritando el hombro.'],
  ),
  'Reverse_Pec_Deck': (
    met: 4.0,
    tempo: '2-1-2',
    breathing: 'Exhala al abrir los brazos.',
    commonMistakes: ['Encoger hombros hacia las orejas.'],
  ),
  'Barbell_Shrugs_Pause': (
    met: 4.6,
    tempo: '1-2-2',
    breathing: 'Exhala al encoger, inhala al soltar.',
    commonMistakes: ['Rotar los hombros en círculo innecesariamente.'],
  ),
  'Smith_Machine_Shrug': (
    met: 4.5,
    tempo: '1-2-2',
    breathing: 'Exhala en la contracción superior.',
    commonMistakes: ['Doblar los codos ayudando con bíceps.'],
  ),
  'Overhead_Cable_Triceps_Rope': (
    met: 4.2,
    tempo: '2-1-2',
    breathing: 'Exhala al extender completamente.',
    commonMistakes: ['Abrir los codos en exceso hacia los lados.'],
  ),
  'Straight_Bar_Pushdown': (
    met: 4.0,
    tempo: '2-1-2',
    breathing: 'Exhala abajo.',
    commonMistakes: ['Inclinar el torso encima de la barra.'],
  ),
  'Skull_Crusher_EZ': (
    met: 4.5,
    tempo: '3-1-1',
    breathing: 'Exhala al extender arriba.',
    commonMistakes: ['Dejar caer la barra sin control.'],
  ),
  'Wrist_Curl_Forearm': (
    met: 3.0,
    tempo: '2-1-2',
    breathing: 'Respiración fluida.',
    commonMistakes: ['Usar peso excesivo moviendo los codos.'],
  ),
  'Reverse_Wrist_Curl': (
    met: 3.0,
    tempo: '2-1-2',
    breathing: 'Respiración fluida.',
    commonMistakes: ['Balancear antebrazos.'],
  ),
  'Sissy_Squat_Support': (
    met: 5.5,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar, exhala al subir.',
    commonMistakes: ['Doblar la cadera en lugar de mantener línea recta.'],
  ),
  'Romanian_Deadlift_Smith': (
    met: 5.8,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar, exhala al subir.',
    commonMistakes: [
      'Flexionar demasiado las rodillas convirtiéndolo en sentadilla.',
    ],
  ),
  'Nordic_Hamstring_Negative': (
    met: 6.0,
    tempo: '4-0-1',
    breathing: 'Mantén respiración controlada al bajar.',
    commonMistakes: ['Quebrar la cadera hacia atrás.'],
  ),
  'Bulgarian_Split_Squat_DB': (
    met: 6.2,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar, exhala al subir.',
    commonMistakes: ['Apoyar demasiado peso en la pierna trasera.'],
  ),
  'Kettlebell_Goblet_Squat': (
    met: 6.0,
    tempo: '3-1-1',
    breathing: 'Inhala abajo, exhala al subir.',
    commonMistakes: ['Dejar caer el torso hacia adelante.'],
  ),
  'Kettlebell_Swing_Russian': (
    met: 8.8,
    tempo: 'Explosivo',
    breathing: 'Exhala con fuerza al extender la cadera.',
    commonMistakes: ['Convertir la bisagra en una sentadilla.'],
  ),
  'Cable_Woodchopper_High_Low': (
    met: 4.6,
    tempo: '2-1-2',
    breathing: 'Exhala en el giro.',
    commonMistakes: ['Tirar solo con los brazos sin rotar el tronco.'],
  ),
  'Cable_Pallof_Press_Hold': (
    met: 3.6,
    tempo: 'Isométrico',
    breathing: 'Respira pausado manteniendo abdomen firme.',
    commonMistakes: ['Permitir que la polea gire los hombros.'],
  ),
  'Ab_Wheel_Kneeling_Hold': (
    met: 5.2,
    tempo: '3-1-2',
    breathing: 'Exhala al recoger.',
    commonMistakes: ['Arquear la espalda baja.'],
  ),
  'Hollow_Body_Hold_Time': (
    met: 4.2,
    tempo: 'Isométrico',
    breathing: 'Respiraciones cortas y firmes.',
    commonMistakes: ['Despegar la espalda baja del piso.'],
  ),
  'Copenhagen_Plank_Hold': (
    met: 4.8,
    tempo: 'Isométrico',
    breathing: 'Respira constante sin encoger hombros.',
    commonMistakes: ['Rotar la cadera hacia atrás.'],
  ),
  'Cable_Crunch_Kneeling': (
    met: 4.2,
    tempo: '2-1-2',
    breathing: 'Exhala fuerte al contraer.',
    commonMistakes: ['Tirar de la cadera sentándose sobre los talones.'],
  ),
  'Battle_Ropes_Alternating': (
    met: 9.2,
    tempo: 'Continuo',
    breathing: 'Respira rítmico sin bloquear el aire.',
    commonMistakes: ['Encorvar la espalda lumbar.'],
  ),
  'Assault_Bike_Interval': (
    met: 10.5,
    tempo: 'Continuo',
    breathing: 'Inhala y exhala profundo cada 2 ciclos.',
    commonMistakes: ['Aflojar la postura colapsando el pecho.'],
  ),
  'Rowing_Ergometer_Interval': (
    met: 8.6,
    tempo: 'Continuo',
    breathing: 'Exhala al tirar, inhala en la recuperación.',
    commonMistakes: ['Tirar primero con los brazos.'],
  ),
  'Stair_Climber_Steady': (
    met: 8.2,
    tempo: 'Continuo',
    breathing: 'Respiración nasal/oral constante.',
    commonMistakes: ['Colgarse de los pasamanos reduciendo el esfuerzo.'],
  ),
  'Incline_Treadmill_Walk': (
    met: 6.0,
    tempo: 'Continuo',
    breathing: 'Respiración profunda y regular.',
    commonMistakes: ['Agarrarse de frente perdiendo el trabajo real.'],
  ),
  'Thoracic_Open_Book_Stretch': (
    met: 2.2,
    tempo: 'Lento',
    breathing: 'Exhala profundo en cada apertura.',
    commonMistakes: ['Despegar la rodilla del suelo.'],
  ),
};

const Map<String, List<String>> extraVariantIdsById = {
  'Skip_Rope_Toes': ['Jump_Rope', 'Pogo_Jumps'],
  'Towel_Shoulder_Rotations': ['Shoulder_Dislocates', 'Wall_Slides_Mobility'],
  'Wall_Slides_Mobility': ['Wall_Angels', 'Towel_Shoulder_Rotations'],
  'Pushup_Plus_Serratus': ['Scapular_Pushups', 'Pushups'],
  'Hip_Swings_Dynamic': ['Ankle_Mobility_Wall', 'Hip_90_90_Flow'],
  'Ankle_Mobility_Wall': ['Ankle_Mobility_Circles', 'Hip_Swings_Dynamic'],
  'Lunge_Squat_Mobility_Flow': ['Worlds_Greatest_Stretch', 'Cossack_Squat'],
  'Chair_Elevated_Pike_Pushup': ['Pike_Pushups', 'Wall_Handstand_Hold'],
  'Decline_Backpack_Pushup': ['Decline_Pushups', 'Pseudo_Planche_Pushup'],
  'Pseudo_Planche_Pushup': ['Archer_Floor_Pushup', 'Decline_Backpack_Pushup'],
  'Chair_Bodyweight_Skullcrusher': [
    'Chair_Dips_Backpack',
    'Diamond_Pushup_Pause',
  ],
  'Chair_Dips_Backpack': ['Bench_Dips', 'Parallel_Bar_Dips'],
  'Diamond_Pushup_Pause': ['Diamond_Pushups', 'Tiger_Bend_Pushup'],
  'Seated_Chair_Shoulder_Press': ['Dumbbell_Shoulder_Press', 'Arnold_Press'],
  'Band_Dumbbell_Lateral_Dropset': [
    'Side_Lateral_Raise',
    'Cable_Lateral_Raise',
  ],
  'Front_Raise_Loaded': ['Front_Raise', 'Plate_Front_Raise'],
  'Band_Bar_Tricep_Pushdown': [
    'Cable_Tricep_Pushdown_Rope',
    'Overhead_Band_Tricep_Ext',
  ],
  'Overhead_Goblet_Tricep_Ext': [
    'Overhead_Dumbbell_Tricep_Ext',
    'DB_Skullcrusher',
  ],
  'Archer_Floor_Pushup': ['Pseudo_Planche_Pushup', 'Decline_Backpack_Pushup'],
  'Hindu_Dive_Bomber_Pushup': ['Pike_Pushups', 'Chair_Elevated_Pike_Pushup'],
  'Wall_Handstand_Hold': ['Handstand_Pushups', 'Chair_Elevated_Pike_Pushup'],
  'Tricep_Kickback_Band_DB': [
    'Cable_Tricep_Kickback',
    'Overhead_Goblet_Tricep_Ext',
  ],
  'Explosive_Plyo_Pushup': ['Clap_Pushups', 'Pushups'],
  'Tiger_Bend_Pushup': [
    'Diamond_Pushup_Pause',
    'Chair_Bodyweight_Skullcrusher',
  ],
  'Floor_Pike_Pushup': ['Chair_Elevated_Pike_Pushup', 'Pike_Pushups'],
  'Table_Inverted_Row_Pronated': [
    'Inverted_Row',
    'Table_Inverted_Row_Supinated',
  ],
  'Table_Inverted_Row_Supinated': ['Table_Inverted_Row_Pronated', 'Chinups'],
  'Door_Towel_Row': ['Towel_Row', 'Table_Inverted_Row_Pronated'],
  'Floor_YWT_Raises': ['Prone_YTW_Raise', 'Wall_Slides_Mobility'],
  'Towel_Stepped_Curl': ['Towel_Pronated_Curl', 'Towel_Supinated_Curl'],
  'Backpack_DB_Shrugs': ['Barbell_Shrug', 'Dumbbell_Shrug'],
  'Band_Assisted_Pullups': ['Pullups', 'Negative_Pullups'],
  'Negative_Pullups': ['Pullups', 'Band_Assisted_Pullups'],
  'Chair_One_Arm_Row': ['One_Arm_Dumbbell_Row', 'Table_Inverted_Row_Pronated'],
  'Band_Face_Pull_Home': ['Band_Face_Pull', 'Cable_Face_Pull'],
  'Hammer_Curl_DB': ['Dumbbell_Bicep_Curl', 'Zottman_Curl_DB'],
  'Zottman_Curl_DB': ['Hammer_Curl_DB', 'Reverse_EZ_Curl'],
  'Towel_Pronated_Curl': ['Towel_Stepped_Curl', 'Reverse_EZ_Curl'],
  'Seated_Concentration_Curl': ['Preacher_Curl_EZ', 'Dumbbell_Bicep_Curl'],
  'Elevated_Table_Inverted_Row': [
    'Table_Inverted_Row_Pronated',
    'Inverted_Row',
  ],
  'Floor_Towel_Pullup': ['Door_Towel_Row', 'Superman_Swimmers_Floor'],
  'Superman_Swimmers_Floor': ['Floor_YWT_Raises', 'Superman_Hold'],
  'Towel_Supinated_Curl': ['Towel_Stepped_Curl', 'Hammer_Curl_DB'],
  'Towel_Wring_Isometric': ['Bar_Grip_Dead_Hang', 'Fist_Plank_Hold'],
  'Fist_Plank_Hold': ['Plank_Hold', 'Supinated_Floor_Planche_Hold'],
  'Band_Negative_Chinups': ['Chinups', 'Negative_Pullups'],
  'Standing_Bent_Over_Backpack_Row': [
    'Bent_Over_Barbell_Row',
    'Chair_One_Arm_Row',
  ],
  'Band_Straight_Arm_Pulldown': [
    'Straight_Arm_Pulldown',
    'Cable_Straight_Arm_Pulldown',
  ],
  'Alternating_DB_Curl': ['Dumbbell_Bicep_Curl', 'Hammer_Curl_DB'],
  'Bar_Grip_Dead_Hang': ['Dead_Hang', 'Towel_Wring_Isometric'],
  'Supinated_Floor_Planche_Hold': ['Pseudo_Planche_Pushup', 'Fist_Plank_Hold'],
  'Line_Hops_Timed': ['Pogo_Jumps', 'Skip_Rope_Toes'],
  'Pogo_Jumps': ['Line_Hops_Timed', 'Depth_Jumps'],
  'Skater_Jumps_Single_Leg': ['Lateral_Skater_Jump', 'Split_Jump_Lunges'],
  'Explosive_Chair_Step_Ups': ['DB_Step_Up', 'Bulgarian_Split_Squat_Chair'],
  'Single_Leg_Glute_Bridge_Pause': [
    'Single_Leg_Glute_Bridge',
    'Hip_Thrust_Barbell',
  ],
  'Single_Leg_Step_Calf_Raise': [
    'Single_Leg_Calf_Raise',
    'Seated_Calf_Raise_Machine',
  ],
  'Russian_Twist_Backpack': ['Russian_Twist', 'Cable_Woodchopper'],
  'Slow_Bicycle_Crunch': ['Bicycle_Crunch', 'V_Ups_Floor'],
  'Side_Plank_Timed': ['Side_Plank', 'Plank_RKC_Hold'],
  'Bulgarian_Split_Squat_Chair': [
    'Bulgarian_Split_Squat',
    'DB_Romanian_Deadlift_Home',
  ],
  'DB_Romanian_Deadlift_Home': ['Romanian_Deadlift', 'Stiff_Leg_Deadlift_BB'],
  'Band_Woodchoppers': ['Cable_Woodchopper', 'Russian_Twist_Backpack'],
  'Hanging_Straight_Leg_Raise': ['Hanging_Leg_Raise', 'Hanging_Knee_Raise'],
  'Ab_Crunch_Machine': ['Cable_Kneeling_Crunch', 'Ab_Coaster_Knee_Tuck'],
  'Depth_Jumps': ['Pogo_Jumps', 'Box_Jump'],
  'Split_Jump_Lunges': ['Skater_Jumps_Single_Leg', 'Jump_Squats'],
  'Burpees_Fast_Intervals': ['Burpee', 'Mountain_Climbers'],
  'Hollow_Body_Hold_Core': ['Hollow_Body_Hold', 'Plank_RKC_Hold'],
  'V_Ups_Floor': ['V_Ups', 'Hollow_Body_Hold_Core'],
  'Mountain_Climbers_Fast': ['Mountain_Climbers', 'Burpees_Fast_Intervals'],
  'Plank_RKC_Hold': ['Plank_Hold', 'Hollow_Body_Hold_Core'],
  'Stomach_Vacuum': ['Plank_RKC_Hold', 'Dead_Bug'],
  'Band_Explosive_Slam_Pull': [
    'Band_Straight_Arm_Pulldown',
    'Cable_Woodchopper',
  ],
  'Floor_Leg_Raises': ['Hanging_Straight_Leg_Raise', 'Reverse_Crunch'],
  'Decompression_Hang_Chair': ['Dead_Hang', 'Cobra_Posture_Stretch'],
  'Cobra_Posture_Stretch': ['Cobra_Stretch', 'Doorway_Chest_Stretch'],
  'Doorway_Chest_Stretch': ['Doorway_Chest_Fly_Hold', 'Cobra_Posture_Stretch'],
  'Hip_Hamstring_Mobility_Stretch': [
    'Hamstring_Stretch',
    'Kneeling_Hip_Flexor_Stretch',
  ],
  'Wall_Chin_Tucks': ['Wall_Slides_Mobility', 'Floor_YWT_Raises'],
  'Smith_Bench_Press': [
    'Smith_Incline_Bench_Press',
    'Smith_Decline_Bench_Press',
    'Machine_Chest_Press_Converging',
  ],
  'Smith_Incline_Bench_Press': [
    'Smith_Decline_Bench_Press',
    'Machine_Chest_Press_Converging',
    'Incline_Machine_Chest_Press',
  ],
  'Smith_Decline_Bench_Press': [
    'Machine_Chest_Press_Converging',
    'Incline_Machine_Chest_Press',
    'Decline_Machine_Chest_Press',
  ],
  'Machine_Chest_Press_Converging': [
    'Incline_Machine_Chest_Press',
    'Decline_Machine_Chest_Press',
    'Cable_Crossover_High_To_Low',
  ],
  'Incline_Machine_Chest_Press': [
    'Decline_Machine_Chest_Press',
    'Cable_Crossover_High_To_Low',
    'Cable_Crossover_Low_To_High',
  ],
  'Decline_Machine_Chest_Press': [
    'Cable_Crossover_High_To_Low',
    'Cable_Crossover_Low_To_High',
    'Cable_Chest_Press_Standing',
  ],
  'Cable_Crossover_High_To_Low': [
    'Cable_Crossover_Low_To_High',
    'Cable_Chest_Press_Standing',
    'Cable_Incline_Fly',
  ],
  'Cable_Crossover_Low_To_High': [
    'Cable_Chest_Press_Standing',
    'Cable_Incline_Fly',
    'Dumbbell_Decline_Press',
  ],
  'Cable_Chest_Press_Standing': [
    'Cable_Incline_Fly',
    'Dumbbell_Decline_Press',
    'Dumbbell_Flat_Fly',
  ],
  'Cable_Incline_Fly': [
    'Dumbbell_Decline_Press',
    'Dumbbell_Flat_Fly',
    'Dumbbell_Incline_Fly',
  ],
  'Dumbbell_Decline_Press': [
    'Dumbbell_Flat_Fly',
    'Dumbbell_Incline_Fly',
    'Dumbbell_Squeeze_Press',
  ],
  'Dumbbell_Flat_Fly': [
    'Dumbbell_Incline_Fly',
    'Dumbbell_Squeeze_Press',
    'Barbell_Decline_Bench_Press',
  ],
  'Dumbbell_Incline_Fly': [
    'Dumbbell_Squeeze_Press',
    'Barbell_Decline_Bench_Press',
    'Barbell_Larsen_Press',
  ],
  'Dumbbell_Squeeze_Press': [
    'Barbell_Decline_Bench_Press',
    'Barbell_Larsen_Press',
    'Barbell_Spoto_Press',
  ],
  'Barbell_Decline_Bench_Press': [
    'Barbell_Larsen_Press',
    'Barbell_Spoto_Press',
    'Barbell_Floor_Press',
  ],
  'Barbell_Larsen_Press': [
    'Barbell_Spoto_Press',
    'Barbell_Floor_Press',
    'Weighted_Chest_Dips',
  ],
  'Barbell_Spoto_Press': [
    'Barbell_Floor_Press',
    'Weighted_Chest_Dips',
    'Ring_Pushups',
  ],
  'Barbell_Floor_Press': ['Weighted_Chest_Dips', 'Ring_Pushups', 'Ring_Fly'],
  'Weighted_Chest_Dips': ['Ring_Pushups', 'Ring_Fly', 'Svend_Press_Plate'],
  'Ring_Pushups': ['Ring_Fly', 'Svend_Press_Plate', 'Landmine_Chest_Press'],
  'Ring_Fly': [
    'Svend_Press_Plate',
    'Landmine_Chest_Press',
    'Pec_Deck_Single_Arm',
  ],
  'Svend_Press_Plate': [
    'Landmine_Chest_Press',
    'Pec_Deck_Single_Arm',
    'Seated_Cable_Fly_Mid',
  ],
  'Landmine_Chest_Press': [
    'Pec_Deck_Single_Arm',
    'Seated_Cable_Fly_Mid',
    'Iso_Lateral_Chest_Press',
  ],
  'Pec_Deck_Single_Arm': [
    'Seated_Cable_Fly_Mid',
    'Iso_Lateral_Chest_Press',
    'Wide_Grip_Bench_Press',
  ],
  'Seated_Cable_Fly_Mid': [
    'Iso_Lateral_Chest_Press',
    'Wide_Grip_Bench_Press',
    'Paused_Barbell_Bench_Press',
  ],
  'Iso_Lateral_Chest_Press': [
    'Wide_Grip_Bench_Press',
    'Paused_Barbell_Bench_Press',
    'Tempo_Dumbbell_Bench_Press',
  ],
  'Wide_Grip_Bench_Press': [
    'Paused_Barbell_Bench_Press',
    'Tempo_Dumbbell_Bench_Press',
    'Banded_Pushup_Heavy',
  ],
  'Paused_Barbell_Bench_Press': [
    'Tempo_Dumbbell_Bench_Press',
    'Banded_Pushup_Heavy',
    'Incline_Close_Grip_DB_Press',
  ],
  'Tempo_Dumbbell_Bench_Press': [
    'Banded_Pushup_Heavy',
    'Incline_Close_Grip_DB_Press',
    'Decline_Cable_Fly',
  ],
  'Banded_Pushup_Heavy': [
    'Incline_Close_Grip_DB_Press',
    'Decline_Cable_Fly',
    'Chest_Dip_Machine',
  ],
  'Incline_Close_Grip_DB_Press': [
    'Decline_Cable_Fly',
    'Chest_Dip_Machine',
    'Pushup_Deficit_Handles',
  ],
  'Decline_Cable_Fly': [
    'Chest_Dip_Machine',
    'Pushup_Deficit_Handles',
    'Archer_Ring_Pushup',
  ],
  'Chest_Dip_Machine': [
    'Pushup_Deficit_Handles',
    'Archer_Ring_Pushup',
    'Alternating_DB_Floor_Press',
  ],
  'Pushup_Deficit_Handles': [
    'Archer_Ring_Pushup',
    'Alternating_DB_Floor_Press',
    'Dumbbell_Hex_Press',
  ],
  'Archer_Ring_Pushup': [
    'Alternating_DB_Floor_Press',
    'Dumbbell_Hex_Press',
    'Back_Lever_Tuck_Hold',
  ],
  'Alternating_DB_Floor_Press': [
    'Dumbbell_Hex_Press',
    'Back_Lever_Tuck_Hold',
    'Ring_Dips_Strict',
  ],
  'Lat_Pulldown_Neutral_Grip': [
    'Lat_Pulldown_Supinated',
    'Lat_Pulldown_Single_Arm',
    'Lat_Pulldown_Machine_Hammer',
  ],
  'Lat_Pulldown_Supinated': [
    'Lat_Pulldown_Single_Arm',
    'Lat_Pulldown_Machine_Hammer',
    'Assisted_Pullup_Machine',
  ],
  'Lat_Pulldown_Single_Arm': [
    'Lat_Pulldown_Machine_Hammer',
    'Assisted_Pullup_Machine',
    'Seated_Cable_Row_Single_Arm',
  ],
  'Lat_Pulldown_Machine_Hammer': [
    'Assisted_Pullup_Machine',
    'Seated_Cable_Row_Single_Arm',
    'Cable_Straight_Arm_Pulldown',
  ],
  'Assisted_Pullup_Machine': [
    'Seated_Cable_Row_Single_Arm',
    'Cable_Straight_Arm_Pulldown',
    'Cable_Rope_Pullover',
  ],
  'Seated_Cable_Row_Wide': [
    'T_Bar_Row_Barbell',
    'T_Bar_Row_Chest_Supported',
    'Pendlay_Row_Barbell',
  ],
  'Seated_Cable_Row_Single_Arm': [
    'Cable_Straight_Arm_Pulldown',
    'Cable_Rope_Pullover',
    'Meadows_Row_Landmine',
  ],
  'Cable_Straight_Arm_Pulldown': [
    'Cable_Rope_Pullover',
    'Meadows_Row_Landmine',
    'Kroc_Row_Dumbbell',
  ],
  'Cable_Rope_Pullover': [
    'Meadows_Row_Landmine',
    'Kroc_Row_Dumbbell',
    'Iso_Lateral_Low_Row',
  ],
  'T_Bar_Row_Barbell': [
    'T_Bar_Row_Chest_Supported',
    'Pendlay_Row_Barbell',
    'Seal_Row_Barbell',
  ],
  'T_Bar_Row_Chest_Supported': [
    'Pendlay_Row_Barbell',
    'Seal_Row_Barbell',
    'Helms_Row_Incline',
  ],
  'Pendlay_Row_Barbell': [
    'Seal_Row_Barbell',
    'Helms_Row_Incline',
    'Iso_Lateral_High_Row',
  ],
  'Seal_Row_Barbell': [
    'Helms_Row_Incline',
    'Iso_Lateral_High_Row',
    'Smith_Bent_Over_Row',
  ],
  'Meadows_Row_Landmine': [
    'Kroc_Row_Dumbbell',
    'Iso_Lateral_Low_Row',
    'Iso_Lateral_Dorian_Row',
  ],
  'Kroc_Row_Dumbbell': [
    'Iso_Lateral_Low_Row',
    'Iso_Lateral_Dorian_Row',
    'Weighted_Pullups',
  ],
  'Helms_Row_Incline': [
    'Iso_Lateral_High_Row',
    'Smith_Bent_Over_Row',
    'Cable_Face_Pull',
  ],
  'Iso_Lateral_High_Row': [
    'Smith_Bent_Over_Row',
    'Cable_Face_Pull',
    'Chest_Supported_Reverse_Row',
  ],
  'Iso_Lateral_Low_Row': [
    'Iso_Lateral_Dorian_Row',
    'Weighted_Pullups',
    'Weighted_Chinups',
  ],
  'Iso_Lateral_Dorian_Row': [
    'Weighted_Pullups',
    'Weighted_Chinups',
    'Yates_Row_Barbell',
  ],
  'Smith_Bent_Over_Row': [
    'Cable_Face_Pull',
    'Chest_Supported_Reverse_Row',
    'Ring_Row_Horizontal',
  ],
  'Smith_Shrug': ['Cable_Shrug', 'Dumbbell_Shrug', 'Trap_Bar_Shrug'],
  'Cable_Shrug': ['Dumbbell_Shrug', 'Trap_Bar_Shrug', 'Snatch_Grip_High_Pull'],
  'Dumbbell_Shrug': [
    'Trap_Bar_Shrug',
    'Snatch_Grip_High_Pull',
    'Cable_Kelso_Shrug',
  ],
  'Trap_Bar_Shrug': [
    'Snatch_Grip_High_Pull',
    'Cable_Kelso_Shrug',
    'Dumbbell_Chest_Supported_Shrug',
  ],
  'Cable_Face_Pull': [
    'Chest_Supported_Reverse_Row',
    'Ring_Row_Horizontal',
    'Archer_Ring_Row',
  ],
  'Chest_Supported_Reverse_Row': [
    'Ring_Row_Horizontal',
    'Archer_Ring_Row',
    'Smith_Inverted_Row',
  ],
  'Rack_Pull_Barbell': [
    'Hyperextension_45_Back',
    'Reverse_Hyper_Machine',
    'Good_Morning_Barbell',
  ],
  'Hyperextension_45_Back': [
    'Reverse_Hyper_Machine',
    'Good_Morning_Barbell',
    'Machine_Back_Extension_Seated',
  ],
  'Reverse_Hyper_Machine': [
    'Good_Morning_Barbell',
    'Machine_Back_Extension_Seated',
    'Seated_Spinal_Twist',
  ],
  'Good_Morning_Barbell': [
    'Machine_Back_Extension_Seated',
    'Seated_Spinal_Twist',
    'Supine_Knee_To_Chest',
  ],
  'Ring_Row_Horizontal': [
    'Archer_Ring_Row',
    'Smith_Inverted_Row',
    'Machine_Seated_Chest_Supported_Row',
  ],
  'Weighted_Pullups': [
    'Weighted_Chinups',
    'Yates_Row_Barbell',
    'Machine_Pullover_Nautilus',
  ],
  'Weighted_Chinups': [
    'Yates_Row_Barbell',
    'Machine_Pullover_Nautilus',
    'Machine_Assisted_Chinup',
  ],
  'Snatch_Grip_High_Pull': [
    'Cable_Kelso_Shrug',
    'Dumbbell_Chest_Supported_Shrug',
    'Upper_Trap_Side_Neck_Stretch',
  ],
  'Yates_Row_Barbell': [
    'Machine_Pullover_Nautilus',
    'Machine_Assisted_Chinup',
    'Cable_Kneeling_Lat_Pulldown',
  ],
  'Machine_Pullover_Nautilus': [
    'Machine_Assisted_Chinup',
    'Cable_Kneeling_Lat_Pulldown',
    'Cable_Low_Row_VBar',
  ],
  'Cable_Kelso_Shrug': [
    'Dumbbell_Chest_Supported_Shrug',
    'Upper_Trap_Side_Neck_Stretch',
    'Backpack_DB_Shrugs',
  ],
  'Archer_Ring_Row': [
    'Smith_Inverted_Row',
    'Machine_Seated_Chest_Supported_Row',
    'Cable_Squat_Row',
  ],
  'Overhead_Barbell_Press': [
    'Seated_Barbell_OHP',
    'Push_Press_Barbell',
    'Smith_Shoulder_Press',
  ],
  'Seated_Barbell_OHP': [
    'Push_Press_Barbell',
    'Smith_Shoulder_Press',
    'Machine_Shoulder_Press',
  ],
  'Push_Press_Barbell': [
    'Smith_Shoulder_Press',
    'Machine_Shoulder_Press',
    'Landmine_Single_Arm_Press',
  ],
  'Smith_Shoulder_Press': [
    'Machine_Shoulder_Press',
    'Landmine_Single_Arm_Press',
    'Cable_Lateral_Raise',
  ],
  'Machine_Shoulder_Press': [
    'Landmine_Single_Arm_Press',
    'Cable_Lateral_Raise',
    'Machine_Lateral_Raise',
  ],
  'Landmine_Single_Arm_Press': [
    'Cable_Lateral_Raise',
    'Machine_Lateral_Raise',
    'Leaning_DB_Lateral_Raise',
  ],
  'Cable_Lateral_Raise': [
    'Machine_Lateral_Raise',
    'Leaning_DB_Lateral_Raise',
    'Egyptian_Cable_Lateral',
  ],
  'Machine_Lateral_Raise': [
    'Leaning_DB_Lateral_Raise',
    'Egyptian_Cable_Lateral',
    'Reverse_Pec_Deck_Rear_Delt',
  ],
  'Leaning_DB_Lateral_Raise': [
    'Egyptian_Cable_Lateral',
    'Reverse_Pec_Deck_Rear_Delt',
    'Cable_Rear_Delt_Fly',
  ],
  'Egyptian_Cable_Lateral': [
    'Reverse_Pec_Deck_Rear_Delt',
    'Cable_Rear_Delt_Fly',
    'Chest_Supported_Rear_Delt_Fly',
  ],
  'Reverse_Pec_Deck_Rear_Delt': [
    'Cable_Rear_Delt_Fly',
    'Chest_Supported_Rear_Delt_Fly',
    'Cable_Front_Raise',
  ],
  'Cable_Rear_Delt_Fly': [
    'Chest_Supported_Rear_Delt_Fly',
    'Cable_Front_Raise',
    'Plate_Front_Raise',
  ],
  'Chest_Supported_Rear_Delt_Fly': [
    'Cable_Front_Raise',
    'Plate_Front_Raise',
    'Barbell_Upright_Row_Wide',
  ],
  'Cable_Front_Raise': [
    'Plate_Front_Raise',
    'Barbell_Upright_Row_Wide',
    'Cable_Upright_Row',
  ],
  'Plate_Front_Raise': [
    'Barbell_Upright_Row_Wide',
    'Cable_Upright_Row',
    'DB_Y_Raise_Incline',
  ],
  'Barbell_Upright_Row_Wide': [
    'Cable_Upright_Row',
    'DB_Y_Raise_Incline',
    'Bradford_Press_Barbell',
  ],
  'Cable_Upright_Row': [
    'DB_Y_Raise_Incline',
    'Bradford_Press_Barbell',
    'Seated_DB_Arnold_Press',
  ],
  'DB_Y_Raise_Incline': [
    'Bradford_Press_Barbell',
    'Seated_DB_Arnold_Press',
    'KB_Bottoms_Up_Press',
  ],
  'Bradford_Press_Barbell': [
    'Seated_DB_Arnold_Press',
    'KB_Bottoms_Up_Press',
    'Single_Arm_DB_Push_Press',
  ],
  'Seated_DB_Arnold_Press': [
    'KB_Bottoms_Up_Press',
    'Single_Arm_DB_Push_Press',
    'Cable_External_Rotation',
  ],
  'KB_Bottoms_Up_Press': [
    'Single_Arm_DB_Push_Press',
    'Cable_External_Rotation',
    'Band_Pull_Apart',
  ],
  'Single_Arm_DB_Push_Press': [
    'Cable_External_Rotation',
    'Band_Pull_Apart',
    'Ring_Face_Pull',
  ],
  'Cable_External_Rotation': [
    'Band_Pull_Apart',
    'Ring_Face_Pull',
    'Clean_And_Press_Barbell',
  ],
  'Band_Pull_Apart': [
    'Ring_Face_Pull',
    'Clean_And_Press_Barbell',
    'Cable_Y_Raise_Standing',
  ],
  'Ring_Face_Pull': [
    'Clean_And_Press_Barbell',
    'Cable_Y_Raise_Standing',
    'Dumbbell_Seated_Press_Neutral',
  ],
  'Barbell_EZ_Curl': [
    'Preacher_Curl_EZ',
    'Preacher_Curl_Machine',
    'Cable_Bayesian_Curl',
  ],
  'Preacher_Curl_EZ': [
    'Preacher_Curl_Machine',
    'Cable_Bayesian_Curl',
    'Cable_Curl_Straight_Bar',
  ],
  'Preacher_Curl_Machine': [
    'Cable_Bayesian_Curl',
    'Cable_Curl_Straight_Bar',
    'Cable_Hammer_Curl_Rope',
  ],
  'Cable_Bayesian_Curl': [
    'Cable_Curl_Straight_Bar',
    'Cable_Hammer_Curl_Rope',
    'High_Cable_Bicep_Curl',
  ],
  'Cable_Curl_Straight_Bar': [
    'Cable_Hammer_Curl_Rope',
    'High_Cable_Bicep_Curl',
    'Incline_DB_Curl',
  ],
  'Cable_Hammer_Curl_Rope': [
    'High_Cable_Bicep_Curl',
    'Incline_DB_Curl',
    'Spider_Curl_DB',
  ],
  'High_Cable_Bicep_Curl': [
    'Incline_DB_Curl',
    'Spider_Curl_DB',
    'Spider_Curl_EZ',
  ],
  'Incline_DB_Curl': [
    'Spider_Curl_DB',
    'Spider_Curl_EZ',
    'Cross_Body_Hammer_Curl',
  ],
  'Spider_Curl_DB': [
    'Spider_Curl_EZ',
    'Cross_Body_Hammer_Curl',
    'Drag_Curl_Barbell',
  ],
  'Spider_Curl_EZ': [
    'Cross_Body_Hammer_Curl',
    'Drag_Curl_Barbell',
    'Waiter_Curl_DB',
  ],
  'Cross_Body_Hammer_Curl': [
    'Drag_Curl_Barbell',
    'Waiter_Curl_DB',
    'Machine_Bicep_Curl_Seated',
  ],
  'Drag_Curl_Barbell': [
    'Waiter_Curl_DB',
    'Machine_Bicep_Curl_Seated',
    'Cheat_Barbell_Curl_Controlled',
  ],
  'Reverse_EZ_Curl': [
    'Wrist_Curl_Barbell',
    'Reverse_Wrist_Curl_DB',
    'Behind_Back_Wrist_Curl',
  ],
  'Wrist_Curl_Barbell': [
    'Reverse_Wrist_Curl_DB',
    'Behind_Back_Wrist_Curl',
    'Farmers_Walk_DB',
  ],
  'Reverse_Wrist_Curl_DB': [
    'Behind_Back_Wrist_Curl',
    'Farmers_Walk_DB',
    'Plate_Pinch_Hold',
  ],
  'Behind_Back_Wrist_Curl': [
    'Farmers_Walk_DB',
    'Plate_Pinch_Hold',
    'Cable_Reverse_Curl',
  ],
  'Farmers_Walk_DB': [
    'Plate_Pinch_Hold',
    'Cable_Reverse_Curl',
    'Farmer_Carry_Timed',
  ],
  'Plate_Pinch_Hold': [
    'Cable_Reverse_Curl',
    'Farmer_Carry_Timed',
    'Forearm_Flexor_Stretch',
  ],
  'Cable_Reverse_Curl': [
    'Farmer_Carry_Timed',
    'Forearm_Flexor_Stretch',
    'Forearm_Extensor_Stretch',
  ],
  'Waiter_Curl_DB': [
    'Machine_Bicep_Curl_Seated',
    'Cheat_Barbell_Curl_Controlled',
    'Barbell_Curl_Wide_Grip',
  ],
  'Machine_Bicep_Curl_Seated': [
    'Cheat_Barbell_Curl_Controlled',
    'Barbell_Curl_Wide_Grip',
    'Barbell_Curl_Close_Grip',
  ],
  'Cheat_Barbell_Curl_Controlled': [
    'Barbell_Curl_Wide_Grip',
    'Barbell_Curl_Close_Grip',
    'Cable_Lying_Bicep_Curl',
  ],
  'Cable_Tricep_Pushdown_Rope': [
    'Cable_Tricep_Pushdown_VBar',
    'Cable_Tricep_Pushdown_Straight',
    'Cable_Overhead_Katana_Ext',
  ],
  'Cable_Tricep_Pushdown_VBar': [
    'Cable_Tricep_Pushdown_Straight',
    'Cable_Overhead_Katana_Ext',
    'Cable_Overhead_Rope_Ext',
  ],
  'Cable_Tricep_Pushdown_Straight': [
    'Cable_Overhead_Katana_Ext',
    'Cable_Overhead_Rope_Ext',
    'Cable_Single_Arm_Pushdown',
  ],
  'Cable_Overhead_Katana_Ext': [
    'Cable_Overhead_Rope_Ext',
    'Cable_Single_Arm_Pushdown',
    'Cable_Tricep_Kickback',
  ],
  'Cable_Overhead_Rope_Ext': [
    'Cable_Single_Arm_Pushdown',
    'Cable_Tricep_Kickback',
    'Reverse_Grip_Cable_Pushdown',
  ],
  'Cable_Single_Arm_Pushdown': [
    'Cable_Tricep_Kickback',
    'Reverse_Grip_Cable_Pushdown',
    'EZ_Bar_Skullcrusher',
  ],
  'Cable_Tricep_Kickback': [
    'Reverse_Grip_Cable_Pushdown',
    'EZ_Bar_Skullcrusher',
    'DB_Skullcrusher',
  ],
  'Reverse_Grip_Cable_Pushdown': [
    'EZ_Bar_Skullcrusher',
    'DB_Skullcrusher',
    'Overhead_Dumbbell_Tricep_Ext',
  ],
  'EZ_Bar_Skullcrusher': [
    'DB_Skullcrusher',
    'Overhead_Dumbbell_Tricep_Ext',
    'JM_Press_Barbell',
  ],
  'DB_Skullcrusher': [
    'Overhead_Dumbbell_Tricep_Ext',
    'JM_Press_Barbell',
    'Smith_Close_Grip_Press',
  ],
  'Overhead_Dumbbell_Tricep_Ext': [
    'JM_Press_Barbell',
    'Smith_Close_Grip_Press',
    'Tricep_Dip_Machine_Seated',
  ],
  'JM_Press_Barbell': [
    'Smith_Close_Grip_Press',
    'Tricep_Dip_Machine_Seated',
    'Assisted_Dip_Machine',
  ],
  'Smith_Close_Grip_Press': [
    'Tricep_Dip_Machine_Seated',
    'Assisted_Dip_Machine',
    'Incline_EZ_Skullcrusher',
  ],
  'Tricep_Dip_Machine_Seated': [
    'Assisted_Dip_Machine',
    'Incline_EZ_Skullcrusher',
    'Tate_Press_DB',
  ],
  'Assisted_Dip_Machine': [
    'Incline_EZ_Skullcrusher',
    'Tate_Press_DB',
    'Ring_Tricep_Extension',
  ],
  'Incline_EZ_Skullcrusher': [
    'Tate_Press_DB',
    'Ring_Tricep_Extension',
    'Cross_Body_Cable_Tricep_Ext',
  ],
  'Tate_Press_DB': [
    'Ring_Tricep_Extension',
    'Cross_Body_Cable_Tricep_Ext',
    'Dumbbell_Bench_Dip_Weighted',
  ],
  'Ring_Tricep_Extension': [
    'Cross_Body_Cable_Tricep_Ext',
    'Dumbbell_Bench_Dip_Weighted',
    'Overhead_Tricep_Stretch',
  ],
  'Cross_Body_Cable_Tricep_Ext': [
    'Dumbbell_Bench_Dip_Weighted',
    'Overhead_Tricep_Stretch',
    'Korean_Dips_Bar',
  ],
  'Leg_Press_45': [
    'Horizontal_Leg_Press',
    'Single_Leg_Press_45',
    'Hack_Squat_Machine',
  ],
  'Horizontal_Leg_Press': [
    'Single_Leg_Press_45',
    'Hack_Squat_Machine',
    'Pendulum_Squat_Machine',
  ],
  'Single_Leg_Press_45': [
    'Hack_Squat_Machine',
    'Pendulum_Squat_Machine',
    'V_Squat_Machine',
  ],
  'Hack_Squat_Machine': [
    'Pendulum_Squat_Machine',
    'V_Squat_Machine',
    'Belt_Squat_Machine',
  ],
  'Pendulum_Squat_Machine': [
    'V_Squat_Machine',
    'Belt_Squat_Machine',
    'Smith_Squat',
  ],
  'V_Squat_Machine': [
    'Belt_Squat_Machine',
    'Smith_Squat',
    'Smith_Bulgarian_Split_Squat',
  ],
  'Belt_Squat_Machine': [
    'Smith_Squat',
    'Smith_Bulgarian_Split_Squat',
    'Leg_Extension_Machine',
  ],
  'Smith_Squat': [
    'Smith_Bulgarian_Split_Squat',
    'Leg_Extension_Machine',
    'Single_Leg_Extension',
  ],
  'Smith_Bulgarian_Split_Squat': [
    'Leg_Extension_Machine',
    'Single_Leg_Extension',
    'Zercher_Squat',
  ],
  'Leg_Extension_Machine': [
    'Single_Leg_Extension',
    'Zercher_Squat',
    'Safety_Bar_Squat',
  ],
  'Single_Leg_Extension': [
    'Zercher_Squat',
    'Safety_Bar_Squat',
    'Pause_Back_Squat',
  ],
  'Seated_Leg_Curl_Machine': [
    'Lying_Leg_Curl_Machine',
    'Standing_Single_Leg_Curl',
    'Nordic_Hamstring_Curl',
  ],
  'Lying_Leg_Curl_Machine': [
    'Standing_Single_Leg_Curl',
    'Nordic_Hamstring_Curl',
    'Glute_Ham_Raise',
  ],
  'Standing_Single_Leg_Curl': [
    'Nordic_Hamstring_Curl',
    'Glute_Ham_Raise',
    'Stiff_Leg_Deadlift_BB',
  ],
  'Nordic_Hamstring_Curl': [
    'Glute_Ham_Raise',
    'Stiff_Leg_Deadlift_BB',
    'Single_Leg_RDL_DB',
  ],
  'Glute_Ham_Raise': [
    'Stiff_Leg_Deadlift_BB',
    'Single_Leg_RDL_DB',
    'Deficit_Deadlift_Barbell',
  ],
  'Stiff_Leg_Deadlift_BB': [
    'Single_Leg_RDL_DB',
    'Deficit_Deadlift_Barbell',
    'B_Stance_RDL_DB',
  ],
  'Single_Leg_RDL_DB': [
    'Deficit_Deadlift_Barbell',
    'B_Stance_RDL_DB',
    'Slider_Hamstring_Curl',
  ],
  'Cable_Pull_Through': [
    'Hip_Thrust_Barbell',
    'Hip_Thrust_Machine',
    'Smith_Hip_Thrust',
  ],
  'Hip_Thrust_Barbell': [
    'Hip_Thrust_Machine',
    'Smith_Hip_Thrust',
    'Kas_Glute_Bridge',
  ],
  'Hip_Thrust_Machine': [
    'Smith_Hip_Thrust',
    'Kas_Glute_Bridge',
    'Hip_Abduction_Machine',
  ],
  'Smith_Hip_Thrust': [
    'Kas_Glute_Bridge',
    'Hip_Abduction_Machine',
    'Cable_Glute_Kickback',
  ],
  'Kas_Glute_Bridge': [
    'Hip_Abduction_Machine',
    'Cable_Glute_Kickback',
    'Cable_Hip_Abduction',
  ],
  'Hip_Abduction_Machine': [
    'Cable_Glute_Kickback',
    'Cable_Hip_Abduction',
    'Kickback_Machine_Glute',
  ],
  'Hip_Adduction_Machine': [
    'Copenhagen_Adductor_Plank',
    'Cable_Hip_Adduction',
    'Sumo_Squat_Dumbbell',
  ],
  'Copenhagen_Adductor_Plank': [
    'Cable_Hip_Adduction',
    'Sumo_Squat_Dumbbell',
    'Adductor_Slide_Board',
  ],
  'Cable_Glute_Kickback': [
    'Cable_Hip_Abduction',
    'Kickback_Machine_Glute',
    'Reverse_Lunge_Barbell',
  ],
  'Cable_Hip_Abduction': [
    'Kickback_Machine_Glute',
    'Reverse_Lunge_Barbell',
    'Deficit_Reverse_Lunge_DB',
  ],
  'Cable_Hip_Adduction': [
    'Sumo_Squat_Dumbbell',
    'Adductor_Slide_Board',
    'Kettlebell_Sumo_Deadlift',
  ],
  'Kickback_Machine_Glute': [
    'Reverse_Lunge_Barbell',
    'Deficit_Reverse_Lunge_DB',
    'Curtsy_Lunge_DB',
  ],
  'Standing_Calf_Raise_Machine': [
    'Seated_Calf_Raise_Machine',
    'Leg_Press_Calf_Raise',
    'Smith_Calf_Raise',
  ],
  'Seated_Calf_Raise_Machine': [
    'Leg_Press_Calf_Raise',
    'Smith_Calf_Raise',
    'Donkey_Calf_Raise',
  ],
  'Leg_Press_Calf_Raise': [
    'Smith_Calf_Raise',
    'Donkey_Calf_Raise',
    'Tibialis_Raise_Wall',
  ],
  'Smith_Calf_Raise': [
    'Donkey_Calf_Raise',
    'Tibialis_Raise_Wall',
    'Standing_Calf_Wall_Stretch',
  ],
  'Donkey_Calf_Raise': [
    'Tibialis_Raise_Wall',
    'Standing_Calf_Wall_Stretch',
    'Soleus_Bent_Knee_Stretch',
  ],
  'Tibialis_Raise_Wall': [
    'Standing_Calf_Wall_Stretch',
    'Soleus_Bent_Knee_Stretch',
    'Skip_Rope_Toes',
  ],
  'Zercher_Squat': [
    'Safety_Bar_Squat',
    'Pause_Back_Squat',
    'Heel_Elevated_Goblet_Squat',
  ],
  'Safety_Bar_Squat': [
    'Pause_Back_Squat',
    'Heel_Elevated_Goblet_Squat',
    'Walking_Lunges_DB',
  ],
  'Pause_Back_Squat': [
    'Heel_Elevated_Goblet_Squat',
    'Walking_Lunges_DB',
    'Trap_Bar_Deadlift',
  ],
  'Heel_Elevated_Goblet_Squat': [
    'Walking_Lunges_DB',
    'Trap_Bar_Deadlift',
    'Sissy_Squat_Weighted',
  ],
  'Walking_Lunges_DB': [
    'Trap_Bar_Deadlift',
    'Sissy_Squat_Weighted',
    'Box_Squat_Barbell',
  ],
  'Reverse_Lunge_Barbell': [
    'Deficit_Reverse_Lunge_DB',
    'Curtsy_Lunge_DB',
    'B_Stance_Hip_Thrust_DB',
  ],
  'Deficit_Reverse_Lunge_DB': [
    'Curtsy_Lunge_DB',
    'B_Stance_Hip_Thrust_DB',
    'Machine_Glute_Bridge',
  ],
  'Curtsy_Lunge_DB': [
    'B_Stance_Hip_Thrust_DB',
    'Machine_Glute_Bridge',
    'StairMaster_Climber',
  ],
  'Sumo_Squat_Dumbbell': [
    'Adductor_Slide_Board',
    'Kettlebell_Sumo_Deadlift',
    'Lateral_Lunge_DB',
  ],
  'Trap_Bar_Deadlift': [
    'Sissy_Squat_Weighted',
    'Box_Squat_Barbell',
    'Wall_Sit_Single_Leg',
  ],
  'Deficit_Deadlift_Barbell': [
    'B_Stance_RDL_DB',
    'Slider_Hamstring_Curl',
    'Swiss_Ball_Leg_Curl',
  ],
  'B_Stance_Hip_Thrust_DB': [
    'Machine_Glute_Bridge',
    'StairMaster_Climber',
    'Kettlebell_Tabata_Swing',
  ],
  'B_Stance_RDL_DB': [
    'Slider_Hamstring_Curl',
    'Swiss_Ball_Leg_Curl',
    'Hang_Power_Clean',
  ],
  'Sissy_Squat_Weighted': [
    'Box_Squat_Barbell',
    'Wall_Sit_Single_Leg',
    'Box_Jump',
  ],
  'Adductor_Slide_Board': [
    'Kettlebell_Sumo_Deadlift',
    'Lateral_Lunge_DB',
    'Copenhagen_Side_Plank_Dynamic',
  ],
  'Kettlebell_Sumo_Deadlift': [
    'Lateral_Lunge_DB',
    'Copenhagen_Side_Plank_Dynamic',
    'Seated_Butterfly_Stretch',
  ],
  'Box_Squat_Barbell': [
    'Wall_Sit_Single_Leg',
    'Box_Jump',
    'Step_Down_Eccentric',
  ],
  'Lateral_Lunge_DB': [
    'Copenhagen_Side_Plank_Dynamic',
    'Seated_Butterfly_Stretch',
    'Frog_Adductor_Stretch',
  ],
  'Wall_Sit_Single_Leg': [
    'Box_Jump',
    'Step_Down_Eccentric',
    'Power_Clean_Barbell',
  ],
  'Box_Jump': [
    'Step_Down_Eccentric',
    'Power_Clean_Barbell',
    'Barbell_Thruster',
  ],
  'Step_Down_Eccentric': [
    'Power_Clean_Barbell',
    'Barbell_Thruster',
    'Overhead_Squat_Barbell',
  ],
  'Slider_Hamstring_Curl': [
    'Swiss_Ball_Leg_Curl',
    'Hang_Power_Clean',
    'Landmine_RDL_Single',
  ],
  'Swiss_Ball_Leg_Curl': [
    'Hang_Power_Clean',
    'Landmine_RDL_Single',
    'Smith_RDL',
  ],
  'Cable_Kneeling_Crunch': [
    'Decline_Weighted_Crunch',
    'Reverse_Crunch',
    'Dragon_Flag_Progression',
  ],
  'Cable_Woodchopper': [
    'Cable_Pallof_Press',
    'Band_Pallof_Press',
    'Hanging_Oblique_Knee_Raise',
  ],
  'Cable_Pallof_Press': [
    'Band_Pallof_Press',
    'Hanging_Oblique_Knee_Raise',
    'Cable_Side_Bend',
  ],
  'Band_Pallof_Press': [
    'Hanging_Oblique_Knee_Raise',
    'Cable_Side_Bend',
    'Landmine_180_Rotation',
  ],
  'Decline_Weighted_Crunch': [
    'Reverse_Crunch',
    'Dragon_Flag_Progression',
    'Toes_To_Bar',
  ],
  'Reverse_Crunch': [
    'Dragon_Flag_Progression',
    'Toes_To_Bar',
    'Garhammer_Raise',
  ],
  'Dragon_Flag_Progression': [
    'Toes_To_Bar',
    'Garhammer_Raise',
    'Ab_Wheel_Standing',
  ],
  'Toes_To_Bar': [
    'Garhammer_Raise',
    'Ab_Wheel_Standing',
    'Stir_The_Pot_Stability',
  ],
  'Hanging_Oblique_Knee_Raise': [
    'Cable_Side_Bend',
    'Landmine_180_Rotation',
    'Suitcase_Carry_DB',
  ],
  'Cable_Side_Bend': [
    'Landmine_180_Rotation',
    'Suitcase_Carry_DB',
    'Windshield_Wipers_Floor',
  ],
  'Landmine_180_Rotation': [
    'Suitcase_Carry_DB',
    'Windshield_Wipers_Floor',
    'Machine_Rotary_Torso',
  ],
  'Garhammer_Raise': [
    'Ab_Wheel_Standing',
    'Stir_The_Pot_Stability',
    'Dead_Bug_Weighted',
  ],
  'Ab_Wheel_Standing': [
    'Stir_The_Pot_Stability',
    'Dead_Bug_Weighted',
    'Overhead_KB_Carry',
  ],
  'Stir_The_Pot_Stability': [
    'Dead_Bug_Weighted',
    'Overhead_KB_Carry',
    'Hollow_Body_Rocks',
  ],
  'Dead_Bug_Weighted': [
    'Overhead_KB_Carry',
    'Hollow_Body_Rocks',
    'Roman_Chair_Sit_Up',
  ],
  'Suitcase_Carry_DB': [
    'Windshield_Wipers_Floor',
    'Machine_Rotary_Torso',
    'Cable_Crunch_Standing_Side',
  ],
  'Overhead_KB_Carry': [
    'Hollow_Body_Rocks',
    'Roman_Chair_Sit_Up',
    'Cable_Split_Squat_Press',
  ],
  'Hollow_Body_Rocks': [
    'Roman_Chair_Sit_Up',
    'Cable_Split_Squat_Press',
    'Inchworm_Walkouts_Timed',
  ],
  'Windshield_Wipers_Floor': [
    'Machine_Rotary_Torso',
    'Cable_Crunch_Standing_Side',
    'KB_Windmill',
  ],
  'Roman_Chair_Sit_Up': [
    'Cable_Split_Squat_Press',
    'Inchworm_Walkouts_Timed',
    'Bear_Crawl_Timed',
  ],
  'Copenhagen_Side_Plank_Dynamic': [
    'Seated_Butterfly_Stretch',
    'Frog_Adductor_Stretch',
    'Deep_Squat_Primal_Hold',
  ],
  'Power_Clean_Barbell': [
    'Barbell_Thruster',
    'Overhead_Squat_Barbell',
    'Barbell_Split_Squat',
  ],
  'Hang_Power_Clean': [
    'Landmine_RDL_Single',
    'Smith_RDL',
    'Smith_Good_Morning',
  ],
  'Barbell_Thruster': [
    'Overhead_Squat_Barbell',
    'Barbell_Split_Squat',
    'Barbell_Reverse_Lunge_Front',
  ],
  'Overhead_Squat_Barbell': [
    'Barbell_Split_Squat',
    'Barbell_Reverse_Lunge_Front',
    'Landmine_Squat_Press',
  ],
  'Clean_And_Press_Barbell': [
    'Cable_Y_Raise_Standing',
    'Dumbbell_Seated_Press_Neutral',
    'Dumbbell_Lateral_Partial',
  ],
  'Barbell_Split_Squat': [
    'Barbell_Reverse_Lunge_Front',
    'Landmine_Squat_Press',
    'Smith_Split_Squat',
  ],
  'Barbell_Reverse_Lunge_Front': [
    'Landmine_Squat_Press',
    'Smith_Split_Squat',
    'Dumbbell_Split_Squat_Deficit',
  ],
  'Landmine_RDL_Single': [
    'Smith_RDL',
    'Smith_Good_Morning',
    'Dumbbell_Deadlift_Conventional',
  ],
  'Landmine_Squat_Press': [
    'Smith_Split_Squat',
    'Dumbbell_Split_Squat_Deficit',
    'Treadmill_Incline_Walk',
  ],
  'Barbell_Curl_Wide_Grip': [
    'Barbell_Curl_Close_Grip',
    'Cable_Lying_Bicep_Curl',
    'Cable_Concentration_Curl',
  ],
  'Barbell_Curl_Close_Grip': [
    'Cable_Lying_Bicep_Curl',
    'Cable_Concentration_Curl',
    'Dumbbell_Incline_Curl_Neutral',
  ],
  'Smith_RDL': [
    'Smith_Good_Morning',
    'Dumbbell_Deadlift_Conventional',
    'Dumbbell_Cross_Body_RDL',
  ],
  'Smith_Split_Squat': [
    'Dumbbell_Split_Squat_Deficit',
    'Treadmill_Incline_Walk',
    'Treadmill_Tempo_Run',
  ],
  'Smith_Inverted_Row': [
    'Machine_Seated_Chest_Supported_Row',
    'Cable_Squat_Row',
    'Rowing_Machine_Ergometer',
  ],
  'Smith_Good_Morning': [
    'Dumbbell_Deadlift_Conventional',
    'Dumbbell_Cross_Body_RDL',
    'Butt_Kicks_Timed',
  ],
  'Machine_Glute_Bridge': [
    'StairMaster_Climber',
    'Kettlebell_Tabata_Swing',
    'Single_Leg_Glute_Bridge_Hold',
  ],
  'Machine_Seated_Chest_Supported_Row': [
    'Cable_Squat_Row',
    'Rowing_Machine_Ergometer',
    'Thoracic_Foam_Roller_Stretch',
  ],
  'Machine_Assisted_Chinup': [
    'Cable_Kneeling_Lat_Pulldown',
    'Cable_Low_Row_VBar',
    'SkiErg_Machine',
  ],
  'Machine_Rotary_Torso': [
    'Cable_Crunch_Standing_Side',
    'KB_Windmill',
    'Russian_Twist_Backpack',
  ],
  'Machine_Back_Extension_Seated': [
    'Seated_Spinal_Twist',
    'Supine_Knee_To_Chest',
    'Rack_Pull_Barbell',
  ],
  'Cable_Kneeling_Lat_Pulldown': [
    'Cable_Low_Row_VBar',
    'SkiErg_Machine',
    'Lat_Wall_Stretch',
  ],
  'Cable_Low_Row_VBar': [
    'SkiErg_Machine',
    'Lat_Wall_Stretch',
    'Puppy_Pose_Shoulder_Stretch',
  ],
  'Cable_Y_Raise_Standing': [
    'Dumbbell_Seated_Press_Neutral',
    'Dumbbell_Lateral_Partial',
    'Dumbbell_Cuban_Rotation',
  ],
  'Cable_Lying_Bicep_Curl': [
    'Cable_Concentration_Curl',
    'Dumbbell_Incline_Curl_Neutral',
    'Dumbbell_Preacher_Single_Arm',
  ],
  'Cable_Concentration_Curl': [
    'Dumbbell_Incline_Curl_Neutral',
    'Dumbbell_Preacher_Single_Arm',
    'Ring_Curl_Bicep',
  ],
  'Cable_Squat_Row': [
    'Rowing_Machine_Ergometer',
    'Thoracic_Foam_Roller_Stretch',
    'KB_Gorilla_Row',
  ],
  'Cable_Split_Squat_Press': [
    'Inchworm_Walkouts_Timed',
    'Bear_Crawl_Timed',
    'L_Sit_Tuck_Hold',
  ],
  'Cable_Crunch_Standing_Side': [
    'KB_Windmill',
    'Russian_Twist_Backpack',
    'Side_Plank_Timed',
  ],
  'Dumbbell_Incline_Curl_Neutral': [
    'Dumbbell_Preacher_Single_Arm',
    'Ring_Curl_Bicep',
    'Band_Bicep_21s',
  ],
  'Dumbbell_Seated_Press_Neutral': [
    'Dumbbell_Lateral_Partial',
    'Dumbbell_Cuban_Rotation',
    'Dumbbell_Windmill_Press',
  ],
  'Dumbbell_Lateral_Partial': [
    'Dumbbell_Cuban_Rotation',
    'Dumbbell_Windmill_Press',
    'Dumbbell_Halo_Standing',
  ],
  'Dumbbell_Chest_Supported_Shrug': [
    'Upper_Trap_Side_Neck_Stretch',
    'Backpack_DB_Shrugs',
    'Smith_Shrug',
  ],
  'Dumbbell_Deadlift_Conventional': [
    'Dumbbell_Cross_Body_RDL',
    'Butt_Kicks_Timed',
    'Seated_Forward_Fold_Stretch',
  ],
  'Dumbbell_Split_Squat_Deficit': [
    'Treadmill_Incline_Walk',
    'Treadmill_Tempo_Run',
    'Stationary_Bike_Moderate',
  ],
  'Dumbbell_Cross_Body_RDL': [
    'Butt_Kicks_Timed',
    'Seated_Forward_Fold_Stretch',
    'KB_Double_Clean',
  ],
  'Dumbbell_Bench_Dip_Weighted': [
    'Overhead_Tricep_Stretch',
    'Korean_Dips_Bar',
    'Chair_Bodyweight_Skullcrusher',
  ],
  'Dumbbell_Hex_Press': [
    'Back_Lever_Tuck_Hold',
    'Ring_Dips_Strict',
    'Bar_Straight_Bar_Dip',
  ],
  'Dumbbell_Preacher_Single_Arm': [
    'Ring_Curl_Bicep',
    'Band_Bicep_21s',
    'Towel_Stepped_Curl',
  ],
  'Dumbbell_Cuban_Rotation': [
    'Dumbbell_Windmill_Press',
    'Dumbbell_Halo_Standing',
    'Battle_Ropes_Waves',
  ],
  'Dumbbell_Windmill_Press': [
    'Dumbbell_Halo_Standing',
    'Battle_Ropes_Waves',
    'Shadow_Boxing_Round',
  ],
  'Dumbbell_Halo_Standing': [
    'Battle_Ropes_Waves',
    'Shadow_Boxing_Round',
    'Cross_Body_Shoulder_Stretch',
  ],
  'Treadmill_Incline_Walk': [
    'Treadmill_Tempo_Run',
    'Stationary_Bike_Moderate',
    'Assault_Air_Bike_Intervals',
  ],
  'Treadmill_Tempo_Run': [
    'Stationary_Bike_Moderate',
    'Assault_Air_Bike_Intervals',
    'Elliptical_Trainer',
  ],
  'Stationary_Bike_Moderate': [
    'Assault_Air_Bike_Intervals',
    'Elliptical_Trainer',
    'Sled_Push_Heavy',
  ],
  'Assault_Air_Bike_Intervals': [
    'Elliptical_Trainer',
    'Sled_Push_Heavy',
    'Sled_Pull_Reverse',
  ],
  'Rowing_Machine_Ergometer': [
    'Thoracic_Foam_Roller_Stretch',
    'KB_Gorilla_Row',
    'Australian_Pullup_Wide',
  ],
  'Elliptical_Trainer': [
    'Sled_Push_Heavy',
    'Sled_Pull_Reverse',
    'Jumping_Lunges_Timed',
  ],
  'StairMaster_Climber': [
    'Kettlebell_Tabata_Swing',
    'Single_Leg_Glute_Bridge_Hold',
    'World_Greatest_Hold_Side',
  ],
  'SkiErg_Machine': [
    'Lat_Wall_Stretch',
    'Puppy_Pose_Shoulder_Stretch',
    'Muscle_Up_Bar',
  ],
  'Battle_Ropes_Waves': [
    'Shadow_Boxing_Round',
    'Cross_Body_Shoulder_Stretch',
    'KB_Snatch',
  ],
  'Sled_Push_Heavy': [
    'Sled_Pull_Reverse',
    'Jumping_Lunges_Timed',
    'Squat_Jumps_Timed',
  ],
  'Sled_Pull_Reverse': [
    'Jumping_Lunges_Timed',
    'Squat_Jumps_Timed',
    'High_Knee_Run_Timed',
  ],
  'Kettlebell_Tabata_Swing': [
    'Single_Leg_Glute_Bridge_Hold',
    'World_Greatest_Hold_Side',
    'KB_Single_Arm_Swing',
  ],
  'Shadow_Boxing_Round': [
    'Cross_Body_Shoulder_Stretch',
    'KB_Snatch',
    'Skin_The_Cat_Rings',
  ],
  'Jumping_Lunges_Timed': [
    'Squat_Jumps_Timed',
    'High_Knee_Run_Timed',
    'Wall_Sit_Hold_Timed',
  ],
  'Squat_Jumps_Timed': [
    'High_Knee_Run_Timed',
    'Wall_Sit_Hold_Timed',
    'Couch_Stretch_Quad',
  ],
  'High_Knee_Run_Timed': [
    'Wall_Sit_Hold_Timed',
    'Couch_Stretch_Quad',
    'KB_Front_Rack_Squat',
  ],
  'Butt_Kicks_Timed': [
    'Seated_Forward_Fold_Stretch',
    'KB_Double_Clean',
    'Backpack_Good_Morning',
  ],
  'Inchworm_Walkouts_Timed': [
    'Bear_Crawl_Timed',
    'L_Sit_Tuck_Hold',
    'Plank_Forearm_RKC_Timed',
  ],
  'Bear_Crawl_Timed': [
    'L_Sit_Tuck_Hold',
    'Plank_Forearm_RKC_Timed',
    'Dead_Bug_Isometric_Hold',
  ],
  'Wall_Sit_Hold_Timed': [
    'Couch_Stretch_Quad',
    'KB_Front_Rack_Squat',
    'Pistol_Squat_Full',
  ],
  'L_Sit_Tuck_Hold': [
    'Plank_Forearm_RKC_Timed',
    'Dead_Bug_Isometric_Hold',
    'KB_Turkish_Get_Up',
  ],
  'Plank_Forearm_RKC_Timed': [
    'Dead_Bug_Isometric_Hold',
    'KB_Turkish_Get_Up',
    'Slow_Bicycle_Crunch',
  ],
  'Dead_Bug_Isometric_Hold': [
    'KB_Turkish_Get_Up',
    'Slow_Bicycle_Crunch',
    'Hanging_Straight_Leg_Raise',
  ],
  'Single_Leg_Glute_Bridge_Hold': [
    'World_Greatest_Hold_Side',
    'KB_Single_Arm_Swing',
    'Band_Clamshell_Glute',
  ],
  'Farmer_Carry_Timed': [
    'Forearm_Flexor_Stretch',
    'Forearm_Extensor_Stretch',
    'Towel_Pronated_Curl',
  ],
  'Lat_Wall_Stretch': [
    'Puppy_Pose_Shoulder_Stretch',
    'Muscle_Up_Bar',
    'Muscle_Up_Rings',
  ],
  'Cross_Body_Shoulder_Stretch': [
    'KB_Snatch',
    'Skin_The_Cat_Rings',
    'Planche_Lean_Hold',
  ],
  'Overhead_Tricep_Stretch': [
    'Korean_Dips_Bar',
    'Chair_Bodyweight_Skullcrusher',
    'Chair_Dips_Backpack',
  ],
  'Forearm_Flexor_Stretch': [
    'Forearm_Extensor_Stretch',
    'Towel_Pronated_Curl',
    'Towel_Wring_Isometric',
  ],
  'Forearm_Extensor_Stretch': [
    'Towel_Pronated_Curl',
    'Towel_Wring_Isometric',
    'Fist_Plank_Hold',
  ],
  'Seated_Butterfly_Stretch': [
    'Frog_Adductor_Stretch',
    'Deep_Squat_Primal_Hold',
    'KB_Cossack_Squat',
  ],
  'Frog_Adductor_Stretch': [
    'Deep_Squat_Primal_Hold',
    'KB_Cossack_Squat',
    'Hip_Adduction_Machine',
  ],
  'Couch_Stretch_Quad': [
    'KB_Front_Rack_Squat',
    'Pistol_Squat_Full',
    'Shrimp_Squat',
  ],
  'Standing_Calf_Wall_Stretch': [
    'Soleus_Bent_Knee_Stretch',
    'Skip_Rope_Toes',
    'Ankle_Mobility_Wall',
  ],
  'Soleus_Bent_Knee_Stretch': [
    'Skip_Rope_Toes',
    'Ankle_Mobility_Wall',
    'Line_Hops_Timed',
  ],
  'Seated_Spinal_Twist': [
    'Supine_Knee_To_Chest',
    'Rack_Pull_Barbell',
    'Hyperextension_45_Back',
  ],
  'Supine_Knee_To_Chest': [
    'Rack_Pull_Barbell',
    'Hyperextension_45_Back',
    'Reverse_Hyper_Machine',
  ],
  'Thoracic_Foam_Roller_Stretch': [
    'KB_Gorilla_Row',
    'Australian_Pullup_Wide',
    'Band_Seated_Row',
  ],
  'Upper_Trap_Side_Neck_Stretch': [
    'Backpack_DB_Shrugs',
    'Smith_Shrug',
    'Cable_Shrug',
  ],
  'Deep_Squat_Primal_Hold': [
    'KB_Cossack_Squat',
    'Hip_Adduction_Machine',
    'Copenhagen_Adductor_Plank',
  ],
  'Seated_Forward_Fold_Stretch': [
    'KB_Double_Clean',
    'Backpack_Good_Morning',
    'Band_Hamstring_Curl_Prone',
  ],
  'World_Greatest_Hold_Side': [
    'KB_Single_Arm_Swing',
    'Band_Clamshell_Glute',
    'Band_Monster_Walk',
  ],
  'Puppy_Pose_Shoulder_Stretch': [
    'Muscle_Up_Bar',
    'Muscle_Up_Rings',
    'Front_Lever_Tuck_Hold',
  ],
  'KB_Turkish_Get_Up': [
    'Slow_Bicycle_Crunch',
    'Hanging_Straight_Leg_Raise',
    'Ab_Crunch_Machine',
  ],
  'KB_Single_Arm_Swing': [
    'Band_Clamshell_Glute',
    'Band_Monster_Walk',
    'Band_Donkey_Kick',
  ],
  'KB_Snatch': [
    'Skin_The_Cat_Rings',
    'Planche_Lean_Hold',
    'Backpack_Overhead_Press',
  ],
  'KB_Front_Rack_Squat': [
    'Pistol_Squat_Full',
    'Shrimp_Squat',
    'Backpack_Bulgarian_Pause',
  ],
  'KB_Double_Clean': [
    'Backpack_Good_Morning',
    'Band_Hamstring_Curl_Prone',
    'DB_Romanian_Deadlift_Home',
  ],
  'KB_Windmill': [
    'Russian_Twist_Backpack',
    'Side_Plank_Timed',
    'Band_Woodchoppers',
  ],
  'KB_Gorilla_Row': [
    'Australian_Pullup_Wide',
    'Band_Seated_Row',
    'Wall_Slides_Mobility',
  ],
  'KB_Cossack_Squat': [
    'Hip_Adduction_Machine',
    'Copenhagen_Adductor_Plank',
    'Cable_Hip_Adduction',
  ],
  'Muscle_Up_Bar': [
    'Muscle_Up_Rings',
    'Front_Lever_Tuck_Hold',
    'Clap_Pullup_Explosive',
  ],
  'Muscle_Up_Rings': [
    'Front_Lever_Tuck_Hold',
    'Clap_Pullup_Explosive',
    'L_Sit_Pullup',
  ],
  'Skin_The_Cat_Rings': [
    'Planche_Lean_Hold',
    'Backpack_Overhead_Press',
    'Towel_Shoulder_Rotations',
  ],
  'Front_Lever_Tuck_Hold': [
    'Clap_Pullup_Explosive',
    'L_Sit_Pullup',
    'Typewriter_Pullup',
  ],
  'Back_Lever_Tuck_Hold': [
    'Ring_Dips_Strict',
    'Bar_Straight_Bar_Dip',
    'Backpack_Floor_Press',
  ],
  'Planche_Lean_Hold': [
    'Backpack_Overhead_Press',
    'Towel_Shoulder_Rotations',
    'Chair_Elevated_Pike_Pushup',
  ],
  'Pistol_Squat_Full': [
    'Shrimp_Squat',
    'Backpack_Bulgarian_Pause',
    'Band_Squat_Pause',
  ],
  'Shrimp_Squat': [
    'Backpack_Bulgarian_Pause',
    'Band_Squat_Pause',
    'Lunge_Squat_Mobility_Flow',
  ],
  'Ring_Dips_Strict': [
    'Bar_Straight_Bar_Dip',
    'Backpack_Floor_Press',
    'Band_Incline_Chest_Press',
  ],
  'Bar_Straight_Bar_Dip': [
    'Backpack_Floor_Press',
    'Band_Incline_Chest_Press',
    'Pushup_Plus_Serratus',
  ],
  'Korean_Dips_Bar': [
    'Chair_Bodyweight_Skullcrusher',
    'Chair_Dips_Backpack',
    'Diamond_Pushup_Pause',
  ],
  'Australian_Pullup_Wide': [
    'Band_Seated_Row',
    'Wall_Slides_Mobility',
    'Table_Inverted_Row_Pronated',
  ],
  'Clap_Pullup_Explosive': [
    'L_Sit_Pullup',
    'Typewriter_Pullup',
    'Archer_Pullup',
  ],
  'L_Sit_Pullup': [
    'Typewriter_Pullup',
    'Archer_Pullup',
    'Table_Inverted_Row_Supinated',
  ],
  'Typewriter_Pullup': [
    'Archer_Pullup',
    'Table_Inverted_Row_Supinated',
    'Band_Assisted_Pullups',
  ],
  'Archer_Pullup': [
    'Table_Inverted_Row_Supinated',
    'Band_Assisted_Pullups',
    'Negative_Pullups',
  ],
  'Ring_Curl_Bicep': ['Band_Bicep_21s', 'Towel_Stepped_Curl', 'Hammer_Curl_DB'],
  'Backpack_Bulgarian_Pause': [
    'Band_Squat_Pause',
    'Lunge_Squat_Mobility_Flow',
    'Explosive_Chair_Step_Ups',
  ],
  'Backpack_Floor_Press': [
    'Band_Incline_Chest_Press',
    'Pushup_Plus_Serratus',
    'Decline_Backpack_Pushup',
  ],
  'Backpack_Good_Morning': [
    'Band_Hamstring_Curl_Prone',
    'DB_Romanian_Deadlift_Home',
    'Hip_Hamstring_Mobility_Stretch',
  ],
  'Backpack_Overhead_Press': [
    'Towel_Shoulder_Rotations',
    'Chair_Elevated_Pike_Pushup',
    'Pseudo_Planche_Pushup',
  ],
  'Band_Squat_Pause': [
    'Lunge_Squat_Mobility_Flow',
    'Explosive_Chair_Step_Ups',
    'Bulgarian_Split_Squat_Chair',
  ],
  'Band_Clamshell_Glute': [
    'Band_Monster_Walk',
    'Band_Donkey_Kick',
    'Hip_Swings_Dynamic',
  ],
  'Band_Monster_Walk': [
    'Band_Donkey_Kick',
    'Hip_Swings_Dynamic',
    'Skater_Jumps_Single_Leg',
  ],
  'Band_Bicep_21s': ['Towel_Stepped_Curl', 'Hammer_Curl_DB', 'Zottman_Curl_DB'],
  'Band_Incline_Chest_Press': [
    'Pushup_Plus_Serratus',
    'Decline_Backpack_Pushup',
    'Archer_Floor_Pushup',
  ],
  'Band_Seated_Row': [
    'Wall_Slides_Mobility',
    'Table_Inverted_Row_Pronated',
    'Door_Towel_Row',
  ],
  'Band_Hamstring_Curl_Prone': [
    'DB_Romanian_Deadlift_Home',
    'Hip_Hamstring_Mobility_Stretch',
    'Seated_Leg_Curl_Machine',
  ],
  'Band_Donkey_Kick': [
    'Hip_Swings_Dynamic',
    'Skater_Jumps_Single_Leg',
    'Single_Leg_Glute_Bridge_Pause',
  ],
  'Machine_Incline_Chest_Press': [
    'Machine_Chest_Press',
    'Dumbbell_Incline_Press',
  ],
  'Smith_Machine_Incline_Press': ['Barbell_Incline_Bench_Press_-_Medium_Grip'],
  'Smith_Machine_Flat_Press': ['Barbell_Bench_Press_-_Medium_Grip'],
  'Svend_Press_Standing': ['Dumbbell_Hex_Press'],
  'Deficit_Pushup_Plates': ['Pushups', 'Archer_Floor_Pushup'],
  'Chest_Supported_TBar_Row': ['Bent_Over_Barbell_Row'],
  'Single_Arm_Cable_Row': ['One_Arm_Dumbbell_Row'],
  'Straight_Arm_Cable_Pulldown': ['Pullups'],
  'Underhand_Lat_Pulldown': ['Neutral_Grip_Pullups', 'Chinups'],
  'Wide_Grip_Seated_Row': ['Chest_Supported_TBar_Row'],
  'Smith_Machine_Row': ['Bent_Over_Barbell_Row'],
  'Scapular_Pullup_Hang': ['Dead_Hang', 'Pullups'],
  'Inverted_Row_Feet_Elevated': ['Table_Inverted_Row_Pronated'],
  'Cable_Face_Pull_Rope': ['Band_Face_Pull'],
  'Arnold_Press_Seated': ['Dumbbell_Shoulder_Press'],
  'Upright_Row_EZ_Bar': ['Cable_Lateral_Raise'],
  'Reverse_Pec_Deck': ['Cable_Face_Pull_Rope'],
  'Barbell_Shrugs_Pause': ['Dumbbell_Shrug'],
  'Smith_Machine_Shrug': ['Barbell_Shrugs_Pause'],
  'Overhead_Cable_Triceps_Rope': ['Triceps_Rope_Pushdown'],
  'Straight_Bar_Pushdown': ['Overhead_Cable_Triceps_Rope'],
  'Skull_Crusher_EZ': ['Overhead_Cable_Triceps_Rope'],
  'Wrist_Curl_Forearm': ['Reverse_Wrist_Curl'],
  'Reverse_Wrist_Curl': ['Wrist_Curl_Forearm'],
  'Sissy_Squat_Support': ['Leg_Extension_Machine'],
  'Romanian_Deadlift_Smith': ['Barbell_Romanian_Deadlift'],
  'Nordic_Hamstring_Negative': ['Lying_Leg_Curl_Machine'],
  'Bulgarian_Split_Squat_DB': ['Dumbbell_Lunges'],
  'Kettlebell_Goblet_Squat': ['Bodyweight_Squat'],
  'Kettlebell_Swing_Russian': ['Kettlebell_Goblet_Squat'],
  'Cable_Woodchopper_High_Low': ['Cable_Pallof_Press_Hold'],
  'Cable_Pallof_Press_Hold': ['Cable_Woodchopper_High_Low'],
  'Ab_Wheel_Kneeling_Hold': ['Plank_Hold'],
  'Hollow_Body_Hold_Time': ['Plank_Hold'],
  'Copenhagen_Plank_Hold': ['Hip_Adduction_Machine'],
  'Cable_Crunch_Kneeling': ['Hollow_Body_Hold_Time'],
  'Battle_Ropes_Alternating': ['Burpee'],
  'Assault_Bike_Interval': ['Rowing_Ergometer_Interval'],
  'Rowing_Ergometer_Interval': ['Assault_Bike_Interval'],
  'Stair_Climber_Steady': ['Incline_Treadmill_Walk'],
  'Incline_Treadmill_Walk': ['Stair_Climber_Steady'],
  'Thoracic_Open_Book_Stretch': ['Wall_Slides_Mobility'],
};
