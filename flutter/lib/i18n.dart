part of 'main.dart';

/// Langues de l'app (Arsene, 2026-12-18) : FR par défaut, EN, ES, DE, IT.
/// Choix persisté (shared_preferences, clé 'langue') ; au tout premier
/// lancement (aucune langue sauvée), écran de choix de langue, puis Accueil.
class Langue {
  static final code = ValueNotifier<String>('fr');
  static bool premierLancement = false;
  static const disponibles = <String, String>{
    'fr': 'Français',
    'en': 'English',
    'es': 'Español',
    'de': 'Deutsch',
    'it': 'Italiano',
  };
  static Future<void> charger() async {
    final sp = await SharedPreferences.getInstance();
    final sauvee = sp.getString('langue');
    premierLancement = sauvee == null;
    code.value = sauvee ?? 'fr';
  }

  static Future<void> choisir(String c) async {
    code.value = c;
    premierLancement = false;
    final sp = await SharedPreferences.getInstance();
    await sp.setString('langue', c);
  }
}

/// Traduit un texte source français vers la langue courante.
/// Les motifs dynamiques (Haut 1, Preset 2, durées…) sont gérés ici.
String tr(String fr) {
  final l = Langue.code.value;
  if (l == 'fr') return fr;
  final direct = _traductions[fr]?[l];
  if (direct != null) return direct;
  // Majuscules d'un texte connu (titres affichés en .toUpperCase()).
  for (final e in _traductions.entries) {
    if (e.key.toUpperCase() == fr) {
      final v = e.value[l];
      if (v != null) return v.toUpperCase();
    }
  }
  var m = RegExp(r'^(Haut|Bas) (\d)$').firstMatch(fr);
  if (m != null) {
    final mot = {'en': m.group(1) == 'Haut' ? 'Upper' : 'Lower',
      'es': m.group(1) == 'Haut' ? 'Superior' : 'Inferior',
      'de': m.group(1) == 'Haut' ? 'Oberkörper' : 'Unterkörper',
      'it': m.group(1) == 'Haut' ? 'Parte alta' : 'Parte bassa'}[l];
    return '$mot ${m.group(2)}';
  }
  m = RegExp(r'^Preset (\d)$').firstMatch(fr);
  if (m != null) return '${tr('Preset')} ${m.group(1)}';
  // Fragments composés fréquents.
  var out = fr;
  const fragments = <String, Map<String, String>>{
    'séances/semaine': {'en': 'workouts/week', 'es': 'sesiones/semana', 'de': 'Trainings/Woche', 'it': 'allenamenti/settimana'},
    'séances': {'en': 'workouts', 'es': 'sesiones', 'de': 'Trainings', 'it': 'allenamenti'},
    'exercices': {'en': 'exercises', 'es': 'ejercicios', 'de': 'Übungen', 'it': 'esercizi'},
    'min par séance': {'en': 'min per workout', 'es': 'min por sesión', 'de': 'Min. pro Training', 'it': 'min per allenamento'},
    'MIN/SÉANCE': {'en': 'MIN/WORKOUT', 'es': 'MIN/SESIÓN', 'de': 'MIN./TRAINING', 'it': 'MIN/ALLENAMENTO'},
    'J/SEM': {'en': 'DAYS/WK', 'es': 'DÍAS/SEM', 'de': 'TAGE/WO', 'it': 'GG/SETT'},
    'JOURS/SEM': {'en': 'DAYS/WEEK', 'es': 'DÍAS/SEM', 'de': 'TAGE/WOCHE', 'it': 'GIORNI/SETT'},
    'repos': {'en': 'rest', 'es': 'descanso', 'de': 'Pause', 'it': 'riposo'},
    'entre séries': {'en': 'between sets', 'es': 'entre series', 'de': 'zwischen Sätzen', 'it': 'tra le serie'},
    'reps/jambe': {'en': 'reps/leg', 'es': 'reps/pierna', 'de': 'Wdh./Bein', 'it': 'rip/gamba'},
    'Niveau :': {'en': 'Level:', 'es': 'Nivel:', 'de': 'Level:', 'it': 'Livello:'},
    'PROGRAMME': {'en': 'PROGRAM', 'es': 'PROGRAMA', 'de': 'PROGRAMM', 'it': 'PROGRAMMA'},
    'PROGRAMMES': {'en': 'PROGRAMS', 'es': 'PROGRAMAS', 'de': 'PROGRAMME', 'it': 'PROGRAMMI'},
  };
  fragments.forEach((k, v) {
    if (v[l] != null) out = out.replaceAll(k, v[l]!);
  });
  return out;
}

Map<String, String> _t(String en, String es, String de, String it) =>
    {'en': en, 'es': es, 'de': de, 'it': it};

final _traductions = <String, Map<String, String>>{
  // Navigation / écrans
  'Accueil': _t('Home', 'Inicio', 'Start', 'Home'),
  'Exercices': _t('Exercises', 'Ejercicios', 'Übungen', 'Esercizi'),
  'EXERCICES': _t('EXERCISES', 'EJERCICIOS', 'ÜBUNGEN', 'ESERCIZI'),
  'Calendrier': _t('Calendar', 'Calendario', 'Kalender', 'Calendario'),
  'CALENDRIER': _t('CALENDAR', 'CALENDARIO', 'KALENDER', 'CALENDARIO'),
  'Stats': _t('Stats', 'Estadísticas', 'Statistik', 'Statistiche'),
  'STATS': _t('STATS', 'ESTADÍSTICAS', 'STATISTIK', 'STATISTICHE'),
  'Réglages': _t('Settings', 'Ajustes', 'Einstellungen', 'Impostazioni'),
  'RÉGLAGES': _t('SETTINGS', 'AJUSTES', 'EINSTELLUNGEN', 'IMPOSTAZIONI'),
  'Langue': _t('Language', 'Idioma', 'Sprache', 'Lingua'),
  'LANGUE': _t('LANGUAGE', 'IDIOMA', 'SPRACHE', 'LINGUA'),
  'Choisis ta langue': _t('Choose your language', 'Elige tu idioma', 'Wähle deine Sprache', 'Scegli la tua lingua'),
  // Accueil
  'AUJOURD’HUI': _t('TODAY', 'HOY', 'HEUTE', 'OGGI'),
  'COMMENCER LA SÉANCE': _t('START WORKOUT', 'EMPEZAR LA SESIÓN', 'TRAINING STARTEN', 'INIZIA ALLENAMENTO'),
  'NOUVELLE SÉANCE': _t('NEW WORKOUT', 'NUEVA SESIÓN', 'NEUES TRAINING', 'NUOVO ALLENAMENTO'),
  'TON PROGRAMME': _t('YOUR PROGRAM', 'TU PROGRAMA', 'DEIN PROGRAMM', 'IL TUO PROGRAMMA'),
  'MES SÉANCES': _t('MY WORKOUTS', 'MIS SESIONES', 'MEINE TRAININGS', 'I MIEI ALLENAMENTI'),
  'SUGGESTIONS': _t('SUGGESTIONS', 'SUGERENCIAS', 'VORSCHLÄGE', 'SUGGERIMENTI'),
  'SUGGESTIONS DE SÉANCES': _t('WORKOUT SUGGESTIONS', 'SESIONES SUGERIDAS', 'TRAININGSVORSCHLÄGE', 'ALLENAMENTI SUGGERITI'),
  'PRÊTES À LANCER': _t('READY TO START', 'LISTAS PARA EMPEZAR', 'STARTKLAR', 'PRONTI A PARTIRE'),
  'PROGRAMMES': _t('PROGRAMS', 'PROGRAMAS', 'PROGRAMME', 'PROGRAMMI'),
  'PROGRAMMES · SALLE / MAISON · PPL · SPLIT': _t('PROGRAMS · GYM / HOME · PPL · SPLIT', 'PROGRAMAS · GIMNASIO / CASA · PPL · SPLIT', 'PROGRAMME · STUDIO / ZUHAUSE · PPL · SPLIT', 'PROGRAMMI · PALESTRA / CASA · PPL · SPLIT'),
  'COMPATIBLE AVEC AUJOURD’HUI': _t('FITS TODAY', 'COMPATIBLE CON HOY', 'PASST ZU HEUTE', 'ADATTO A OGGI'),
  'Ces suggestions complètent ta semaine Haut / Bas.': _t('These suggestions complete your Upper / Lower week.', 'Estas sugerencias completan tu semana Superior / Inferior.', 'Diese Vorschläge ergänzen deine Ober-/Unterkörper-Woche.', 'Questi suggerimenti completano la tua settimana Alta / Bassa.'),
  'Choisis une suggestion selon ton énergie du jour.': _t('Pick a suggestion based on your energy today.', 'Elige una sugerencia según tu energía de hoy.', 'Wähle einen Vorschlag nach deiner heutigen Energie.', 'Scegli un suggerimento in base alla tua energia di oggi.'),
  'Une suggestion légère peut s’ajouter si tu veux bouger.': _t('A light suggestion can be added if you want to move.', 'Puedes añadir una sugerencia ligera si quieres moverte.', 'Ein leichter Vorschlag geht, wenn du dich bewegen willst.', 'Puoi aggiungere un suggerimento leggero se vuoi muoverti.'),
  // Actions
  'LANCER': _t('START', 'EMPEZAR', 'STARTEN', 'AVVIA'),
  'AJOUTER À MON PROGRAMME': _t('ADD TO MY PROGRAM', 'AÑADIR A MI PROGRAMA', 'ZU MEINEM PROGRAMM', 'AGGIUNGI AL MIO PROGRAMMA'),
  'AJOUTER CETTE SÉANCE': _t('ADD THIS WORKOUT', 'AÑADIR ESTA SESIÓN', 'DIESES TRAINING HINZUFÜGEN', 'AGGIUNGI QUESTO ALLENAMENTO'),
  'ADOPTER CE PACK': _t('ADOPT THIS PACK', 'ADOPTAR ESTE PACK', 'DIESES PAKET ÜBERNEHMEN', 'ADOTTA QUESTO PACCHETTO'),
  'ADOPTER LE PACK': _t('ADOPT THE PACK', 'ADOPTAR EL PACK', 'PAKET ÜBERNEHMEN', 'ADOTTA IL PACCHETTO'),
  'ANNULER': _t('CANCEL', 'CANCELAR', 'ABBRECHEN', 'ANNULLA'),
  'VALIDER': _t('CONFIRM', 'VALIDAR', 'BESTÄTIGEN', 'CONFERMA'),
  'PAUSE': _t('PAUSE', 'PAUSA', 'PAUSE', 'PAUSA'),
  'REPRENDRE': _t('RESUME', 'REANUDAR', 'WEITER', 'RIPRENDI'),
  'Perso': _t('Custom', 'Personalizado', 'Eigene', 'Personalizzato'),
  'Repos personnalisé': _t('Custom rest', 'Descanso personalizado', 'Eigene Pause', 'Riposo personalizzato'),
  'Preset': _t('Preset', 'Preajuste', 'Preset', 'Preset'),
  'Quel jour dans ton programme ?': _t('Which day in your program?', '¿Qué día en tu programa?', 'Welcher Tag in deinem Programm?', 'Quale giorno nel tuo programma?'),
  // Séance live
  'SÉRIE': _t('SET', 'SERIE', 'SATZ', 'SERIE'),
  'PRÉCÉDENT': _t('PREVIOUS', 'ANTERIOR', 'VORHER', 'PRECEDENTE'),
  'REPS': _t('REPS', 'REPS', 'WDH.', 'RIP'),
  '+ AJOUTER UNE SÉRIE': _t('+ ADD A SET', '+ AÑADIR UNA SERIE', '+ SATZ HINZUFÜGEN', '+ AGGIUNGI UNA SERIE'),
  'Terminer la séance ?': _t('Finish workout?', '¿Terminar la sesión?', 'Training beenden?', 'Terminare l’allenamento?'),
  'TERMINER': _t('FINISH', 'TERMINAR', 'BEENDEN', 'TERMINA'),
  'TERMINER ET ENREGISTRER': _t('FINISH AND SAVE', 'TERMINAR Y GUARDAR', 'BEENDEN UND SPEICHERN', 'TERMINA E SALVA'),
  'TIMER DE REPOS': _t('REST TIMER', 'TEMPORIZADOR DE DESCANSO', 'PAUSEN-TIMER', 'TIMER DI RIPOSO'),
  'Repos': _t('Rest', 'Descanso', 'Pause', 'Riposo'),
  'Temps par défaut': _t('Default time', 'Tiempo por defecto', 'Standardzeit', 'Tempo predefinito'),
  'Bouton rapide pendant la séance': _t('Quick button during the workout', 'Botón rápido durante la sesión', 'Schnellbutton während des Trainings', 'Pulsante rapido durante l’allenamento'),
  // Nouvelle séance
  'Séance libre': _t('Free workout', 'Sesión libre', 'Freies Training', 'Allenamento libero'),
  'Séance libre vide': _t('Empty free workout', 'Sesión libre vacía', 'Leeres freies Training', 'Allenamento libero vuoto'),
  'Libre': _t('Free', 'Libre', 'Frei', 'Libero'),
  'ENREGISTRER LA SÉANCE': _t('SAVE WORKOUT', 'GUARDAR LA SESIÓN', 'TRAINING SPEICHERN', 'SALVA ALLENAMENTO'),
  'NOM DE LA SÉANCE': _t('WORKOUT NAME', 'NOMBRE DE LA SESIÓN', 'NAME DES TRAININGS', 'NOME DELL’ALLENAMENTO'),
  'JOUR': _t('DAY', 'DÍA', 'TAG', 'GIORNO'),
  'PARTIR DE': _t('START FROM', 'PARTIR DE', 'AUSGEHEN VON', 'PARTI DA'),
  // Programmes / filtres
  'PACKS COMPLETS HEBDOMADAIRES': _t('FULL WEEKLY PACKS', 'PACKS SEMANALES COMPLETOS', 'KOMPLETTE WOCHENPAKETE', 'PACCHETTI SETTIMANALI COMPLETI'),
  'SEMAINE TYPE': _t('TYPICAL WEEK', 'SEMANA TIPO', 'TYPISCHE WOCHE', 'SETTIMANA TIPO'),
  'LIEU': _t('PLACE', 'LUGAR', 'ORT', 'LUOGO'),
  'DURÉE PAR SÉANCE': _t('DURATION PER WORKOUT', 'DURACIÓN POR SESIÓN', 'DAUER PRO TRAINING', 'DURATA PER ALLENAMENTO'),
  'JOURS / SEMAINE': _t('DAYS / WEEK', 'DÍAS / SEMANA', 'TAGE / WOCHE', 'GIORNI / SETTIMANA'),
  'TYPE': _t('TYPE', 'TIPO', 'TYP', 'TIPO'),
  'NIVEAU': _t('LEVEL', 'NIVEL', 'LEVEL', 'LIVELLO'),
  'Salle': _t('Gym', 'Gimnasio', 'Studio', 'Palestra'),
  'Maison': _t('Home', 'Casa', 'Zuhause', 'Casa'),
  'Tous': _t('All', 'Todos', 'Alle', 'Tutti'),
  'Toutes': _t('All', 'Todas', 'Alle', 'Tutte'),
  'TOUT': _t('ALL', 'TODO', 'ALLE', 'TUTTO'),
  'Tous niveaux': _t('All levels', 'Todos los niveles', 'Alle Level', 'Tutti i livelli'),
  'Débutant': _t('Beginner', 'Principiante', 'Anfänger', 'Principiante'),
  'Intermédiaire': _t('Intermediate', 'Intermedio', 'Mittelstufe', 'Intermedio'),
  'Avancé': _t('Advanced', 'Avanzado', 'Fortgeschritten', 'Avanzato'),
  'Touche TOUT pour réinitialiser.': _t('Tap ALL to reset.', 'Toca TODO para reiniciar.', 'Tippe auf ALLE zum Zurücksetzen.', 'Tocca TUTTO per azzerare.'),
  // Catégories / muscles
  'Pectoraux': _t('Chest', 'Pectorales', 'Brust', 'Pettorali'),
  'Dos': _t('Back', 'Espalda', 'Rücken', 'Schiena'),
  'Jambes': _t('Legs', 'Piernas', 'Beine', 'Gambe'),
  'Épaules': _t('Shoulders', 'Hombros', 'Schultern', 'Spalle'),
  'Bras': _t('Arms', 'Brazos', 'Arme', 'Braccia'),
  'Abdos': _t('Abs', 'Abdominales', 'Bauch', 'Addominali'),
  'Cardio': _t('Cardio', 'Cardio', 'Cardio', 'Cardio'),
  'Autre': _t('Other', 'Otro', 'Sonstige', 'Altro'),
  'Pecs': _t('Chest', 'Pectorales', 'Brust', 'Petto'),
  'Triceps': _t('Triceps', 'Tríceps', 'Trizeps', 'Tricipiti'),
  'Biceps': _t('Biceps', 'Bíceps', 'Bizeps', 'Bicipiti'),
  'Deltoïdes': _t('Deltoids', 'Deltoides', 'Deltamuskeln', 'Deltoidi'),
  'Grand dorsal': _t('Lats', 'Dorsal ancho', 'Latissimus', 'Gran dorsale'),
  'Quadriceps': _t('Quads', 'Cuádriceps', 'Quadrizeps', 'Quadricipiti'),
  'Mollets': _t('Calves', 'Gemelos', 'Waden', 'Polpacci'),
  'Trapèzes': _t('Traps', 'Trapecios', 'Trapezmuskel', 'Trapezi'),
  'Corps entier': _t('Full body', 'Cuerpo entero', 'Ganzkörper', 'Corpo intero'),
  'RÉPARTITION MUSCULAIRE': _t('MUSCLE SPLIT', 'REPARTO MUSCULAR', 'MUSKELVERTEILUNG', 'DISTRIBUZIONE MUSCOLARE'),
  // Jours / mois
  'LUN': _t('MON', 'LUN', 'MO', 'LUN'), 'MAR': _t('TUE', 'MAR', 'DI', 'MAR'),
  'MER': _t('WED', 'MIÉ', 'MI', 'MER'), 'JEU': _t('THU', 'JUE', 'DO', 'GIO'),
  'VEN': _t('FRI', 'VIE', 'FR', 'VEN'), 'SAM': _t('SAT', 'SÁB', 'SA', 'SAB'),
  'DIM': _t('SUN', 'DOM', 'SO', 'DOM'),
  'LUNDI': _t('MONDAY', 'LUNES', 'MONTAG', 'LUNEDÌ'),
  'MARDI': _t('TUESDAY', 'MARTES', 'DIENSTAG', 'MARTEDÌ'),
  'MERCREDI': _t('WEDNESDAY', 'MIÉRCOLES', 'MITTWOCH', 'MERCOLEDÌ'),
  'JEUDI': _t('THURSDAY', 'JUEVES', 'DONNERSTAG', 'GIOVEDÌ'),
  'VENDREDI': _t('FRIDAY', 'VIERNES', 'FREITAG', 'VENERDÌ'),
  'SAMEDI': _t('SATURDAY', 'SÁBADO', 'SAMSTAG', 'SABATO'),
  'DIMANCHE': _t('SUNDAY', 'DOMINGO', 'SONNTAG', 'DOMENICA'),
  'JANVIER': _t('JANUARY', 'ENERO', 'JANUAR', 'GENNAIO'),
  'FÉVRIER': _t('FEBRUARY', 'FEBRERO', 'FEBRUAR', 'FEBBRAIO'),
  'MARS': _t('MARCH', 'MARZO', 'MÄRZ', 'MARZO'),
  'AVRIL': _t('APRIL', 'ABRIL', 'APRIL', 'APRILE'),
  'MAI': _t('MAY', 'MAYO', 'MAI', 'MAGGIO'),
  'JUIN': _t('JUNE', 'JUNIO', 'JUNI', 'GIUGNO'),
  'JUILLET': _t('JULY', 'JULIO', 'JULI', 'LUGLIO'),
  'AOÛT': _t('AUGUST', 'AGOSTO', 'AUGUST', 'AGOSTO'),
  'SEPTEMBRE': _t('SEPTEMBER', 'SEPTIEMBRE', 'SEPTEMBER', 'SETTEMBRE'),
  'OCTOBRE': _t('OCTOBER', 'OCTUBRE', 'OKTOBER', 'OTTOBRE'),
  'NOVEMBRE': _t('NOVEMBER', 'NOVIEMBRE', 'NOVEMBER', 'NOVEMBRE'),
  'DÉCEMBRE': _t('DECEMBER', 'DICIEMBRE', 'DEZEMBER', 'DICEMBRE'),
  // Exercices (catalogue 45)
  'Développé assis machine': _t('Seated chest press', 'Press de pecho sentado', 'Brustpresse sitzend', 'Chest press seduto'),
  'Développé couché barre': _t('Barbell bench press', 'Press de banca con barra', 'Bankdrücken Langhantel', 'Panca piana bilanciere'),
  'Développé couché haltères': _t('Dumbbell bench press', 'Press de banca con mancuernas', 'Bankdrücken Kurzhanteln', 'Panca piana manubri'),
  'Développé incliné': _t('Incline bench press', 'Press inclinado', 'Schrägbankdrücken', 'Panca inclinata'),
  'Pec fly / pec deck': _t('Pec fly / pec deck', 'Pec fly / pec deck', 'Butterfly / Pec Deck', 'Pec fly / pec deck'),
  'Écarté poulie': _t('Cable fly', 'Aperturas en polea', 'Kabelzug Fly', 'Croci ai cavi'),
  'Dips': _t('Dips', 'Fondos', 'Dips', 'Dip'),
  'Dips assis machine': _t('Seated dip machine', 'Fondos en máquina sentado', 'Dip-Maschine sitzend', 'Dip machine seduto'),
  'Pompes': _t('Push-ups', 'Flexiones', 'Liegestütze', 'Flessioni'),
  'Tractions': _t('Pull-ups', 'Dominadas', 'Klimmzüge', 'Trazioni'),
  'Tirage vertical': _t('Lat pulldown', 'Jalón al pecho', 'Latzug', 'Lat machine'),
  'Tirage horizontal poulie': _t('Seated cable row', 'Remo en polea sentado', 'Rudern am Kabel sitzend', 'Rematore ai cavi seduto'),
  'Rowing barre': _t('Barbell row', 'Remo con barra', 'Langhantelrudern', 'Rematore bilanciere'),
  'Rowing haltère un bras': _t('One-arm dumbbell row', 'Remo con mancuerna a un brazo', 'Einarmiges Kurzhantelrudern', 'Rematore manubrio un braccio'),
  'Rowing machine': _t('Machine row', 'Remo en máquina', 'Rudermaschine', 'Rematore machine'),
  'Soulevé de terre': _t('Deadlift', 'Peso muerto', 'Kreuzheben', 'Stacco da terra'),
  'Squat barre': _t('Barbell squat', 'Sentadilla con barra', 'Kniebeuge Langhantel', 'Squat bilanciere'),
  'Presse à cuisses': _t('Leg press', 'Prensa de piernas', 'Beinpresse', 'Leg press'),
  'Leg extension': _t('Leg extension', 'Extensión de piernas', 'Beinstrecker', 'Leg extension'),
  'Leg curl': _t('Leg curl', 'Curl femoral', 'Beinbeuger', 'Leg curl'),
  'Hack squat': _t('Hack squat', 'Hack squat', 'Hackenschmidt-Kniebeuge', 'Hack squat'),
  'Fentes': _t('Lunges', 'Zancadas', 'Ausfallschritte', 'Affondi'),
  'Mollets debout': _t('Standing calf raise', 'Gemelos de pie', 'Wadenheben stehend', 'Calf raise in piedi'),
  'Développé militaire barre': _t('Barbell overhead press', 'Press militar con barra', 'Schulterdrücken Langhantel', 'Military press bilanciere'),
  'Développé militaire machine': _t('Shoulder press machine', 'Press de hombros en máquina', 'Schulterpresse Maschine', 'Shoulder press machine'),
  'Développé épaules haltères': _t('Dumbbell shoulder press', 'Press de hombros con mancuernas', 'Schulterdrücken Kurzhanteln', 'Shoulder press manubri'),
  'Élévations latérales': _t('Lateral raises', 'Elevaciones laterales', 'Seitheben', 'Alzate laterali'),
  'Oiseau': _t('Rear delt fly', 'Pájaros', 'Reverse Fly', 'Alzate posteriori'),
  'Deltoïdes antérieurs': _t('Front raises', 'Elevaciones frontales', 'Frontheben', 'Alzate frontali'),
  'Curl barre': _t('Barbell curl', 'Curl con barra', 'Langhantel-Curl', 'Curl bilanciere'),
  'Curl haltères': _t('Dumbbell curl', 'Curl con mancuernas', 'Kurzhantel-Curl', 'Curl manubri'),
  'Curl poulie barre': _t('Cable bar curl', 'Curl en polea con barra', 'Kabel-Curl Stange', 'Curl ai cavi barra'),
  'Curl hammer poulie': _t('Cable hammer curl', 'Curl martillo en polea', 'Hammer-Curl am Kabel', 'Curl hammer ai cavi'),
  'Extension triceps poulie': _t('Triceps pushdown', 'Extensión de tríceps en polea', 'Trizepsdrücken am Kabel', 'Pushdown tricipiti'),
  'Extension triceps au-dessus de la tête': _t('Overhead triceps extension', 'Extensión de tríceps sobre la cabeza', 'Trizepsstrecken über Kopf', 'Estensione tricipiti sopra la testa'),
  'Barre au front': _t('Skull crusher', 'Press francés', 'French Press', 'French press'),
  'Crunch poulie haute': _t('Cable crunch', 'Crunch en polea alta', 'Kabel-Crunch', 'Crunch ai cavi'),
  'Crunch machine': _t('Machine crunch', 'Crunch en máquina', 'Crunch-Maschine', 'Crunch machine'),
  'Crunch au sol': _t('Floor crunch', 'Crunch en el suelo', 'Crunch am Boden', 'Crunch a terra'),
  'Relevé de jambes suspendu': _t('Hanging leg raise', 'Elevación de piernas colgado', 'Beinheben hängend', 'Sollevamento gambe appeso'),
  'Planche': _t('Plank', 'Plancha', 'Plank', 'Plank'),
  'Trapèzes (shrug)': _t('Shrug', 'Encogimientos', 'Shrugs', 'Scrollate'),
  'Rameur': _t('Rowing machine', 'Remo ergómetro', 'Rudergerät', 'Vogatore'),
  'Vélo': _t('Stationary bike', 'Bicicleta estática', 'Fahrrad-Ergometer', 'Cyclette'),
  'Tapis de course': _t('Treadmill', 'Cinta de correr', 'Laufband', 'Tapis roulant'),
};
