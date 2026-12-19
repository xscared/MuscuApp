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


/// Premier départ (Arsene, 2026-12-19) : installation fraîche =
/// aucun programme pré-rempli, choix zéro / pack / import après la
/// langue. Utilisateur existant (langue, état ou séances déjà là) :
/// rien n'est effacé, l'ancien programme est conservé.
class Depart {
  static bool aFaire = false;
  static Future<void> charger() async {
    final sp = await SharedPreferences.getInstance();
    if (sp.getBool('depart_fait') == true) {
      aFaire = false;
      return;
    }
    final frais = sp.getString('langue') == null &&
        sp.getString('etat_v1') == null &&
        sp.getString('seances_perso') == null;
    aFaire = frais || sp.getBool('depart_a_faire') == true;
    if (!aFaire) {
      // Existant d'avant cette version : on marque, on ne touche à rien.
      await sp.setBool('depart_fait', true);
    } else {
      await sp.setBool('depart_a_faire', true);
    }
  }

  static Future<void> terminer(String mode) async {
    aFaire = false;
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('depart_fait', true);
    await sp.remove('depart_a_faire');
    await sp.setString('programme_mode', mode);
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
    final mot = {
      'en': m.group(1) == 'Haut' ? 'Upper' : 'Lower',
      'es': m.group(1) == 'Haut' ? 'Superior' : 'Inferior',
      'de': m.group(1) == 'Haut' ? 'Oberkörper' : 'Unterkörper',
      'it': m.group(1) == 'Haut' ? 'Parte alta' : 'Parte bassa'
    }[l];
    return '$mot ${m.group(2)}';
  }
  m = RegExp(r'^Preset (\d)$').firstMatch(fr);
  if (m != null) return '${tr('Preset')} ${m.group(1)}';
  // Phrases dynamiques (contexte, dialogues, compteurs) : motifs.
  final dyn = _traduireDynamique(fr, l);
  if (dyn != null) return dyn;
  // Composés « A · B · C » (muscles, catégories) : traduire chaque part.
  if (fr.contains(' · ')) {
    return fr.split(' · ').map(tr).join(' · ');
  }
  // Fragments composés fréquents.
  var out = fr;
  const fragments = <String, Map<String, String>>{
    'séances/semaine': {
      'en': 'workouts/week',
      'es': 'sesiones/semana',
      'de': 'Trainings/Woche',
      'it': 'allenamenti/settimana'
    },
    'séances': {
      'en': 'workouts',
      'es': 'sesiones',
      'de': 'Trainings',
      'it': 'allenamenti'
    },
    'exercices': {
      'en': 'exercises',
      'es': 'ejercicios',
      'de': 'Übungen',
      'it': 'esercizi'
    },
    'min par séance': {
      'en': 'min per workout',
      'es': 'min por sesión',
      'de': 'Min. pro Training',
      'it': 'min per allenamento'
    },
    'MIN/SÉANCE': {
      'en': 'MIN/WORKOUT',
      'es': 'MIN/SESIÓN',
      'de': 'MIN./TRAINING',
      'it': 'MIN/ALLENAMENTO'
    },
    'J/SEM': {
      'en': 'DAYS/WK',
      'es': 'DÍAS/SEM',
      'de': 'TAGE/WO',
      'it': 'GG/SETT'
    },
    'JOURS/SEM': {
      'en': 'DAYS/WEEK',
      'es': 'DÍAS/SEM',
      'de': 'TAGE/WOCHE',
      'it': 'GIORNI/SETT'
    },
    'repos': {'en': 'rest', 'es': 'descanso', 'de': 'Pause', 'it': 'riposo'},
    'entre séries': {
      'en': 'between sets',
      'es': 'entre series',
      'de': 'zwischen Sätzen',
      'it': 'tra le serie'
    },
    'reps/jambe': {
      'en': 'reps/leg',
      'es': 'reps/pierna',
      'de': 'Wdh./Bein',
      'it': 'rip/gamba'
    },
    'Niveau :': {
      'en': 'Level:',
      'es': 'Nivel:',
      'de': 'Level:',
      'it': 'Livello:'
    },
    'PROGRAMME': {
      'en': 'PROGRAM',
      'es': 'PROGRAMA',
      'de': 'PROGRAMM',
      'it': 'PROGRAMMA'
    },
    'PROGRAMMES': {
      'en': 'PROGRAMS',
      'es': 'PROGRAMAS',
      'de': 'PROGRAMME',
      'it': 'PROGRAMMI'
    },
  };
  fragments.forEach((k, v) {
    if (v[l] != null) out = out.replaceAll(k, v[l]!);
  });
  return out;
}

/// Motifs dynamiques : phrases de contexte des suggestions, dialogues
/// d'ajout/adoption/fin de séance, snackbars, compteurs, titres de packs.
/// Retourne null si aucun motif ne correspond.
String? _traduireDynamique(String fr, String l) {
  String pick(Map<String, String> m) => m[l]!;
  RegExpMatch? m;
  m = RegExp(r'^(LUNDI|MARDI|MERCREDI|JEUDI|VENDREDI|SAMEDI|DIMANCHE) : (.+)$')
      .firstMatch(fr);
  if (m != null) return '${tr(m.group(1)!)} : ${tr(m.group(2)!)}';
  m = RegExp(r'^(.+) · (LUNDI|MARDI|MERCREDI|JEUDI|VENDREDI|SAMEDI|DIMANCHE)$')
      .firstMatch(fr);
  if (m != null) return '${tr(m.group(1)!)} · ${tr(m.group(2)!)}';
  m = RegExp(r'^Ton programme — (\d+) séances$').firstMatch(fr);
  if (m != null) {
    final mot = pick({
      'en': 'Your program — ${m.group(1)} workouts',
      'es': 'Tu programa — ${m.group(1)} sesiones',
      'de': 'Dein Programm — ${m.group(1)} Trainings',
      'it': 'Il tuo programma — ${m.group(1)} sessioni'
    });
    return mot;
  }
  // Titres de packs « PPL 3 jours », « Maison haltères · 4 jours »…
  m = RegExp(r'^(.+?) (\d+) jours$').firstMatch(fr);
  if (m != null) {
    final jours =
        pick({'en': 'days', 'es': 'días', 'de': 'Tage', 'it': 'giorni'});
    return '${tr(m.group(1)!)} ${m.group(2)} $jours';
  }
  // Contexte suggestions
  m = RegExp(
          r'^Aujourd’hui : (Haut|Bas) (\d) prévu — jambes lourdes déconseillées avant (Haut|Bas) (\d) demain\.$')
      .firstMatch(fr);
  if (m != null) {
    final a = tr('${m.group(1)} ${m.group(2)}');
    final b = tr('${m.group(3)} ${m.group(4)}');
    return pick({
      'en':
          'Today: $a planned — heavy legs not recommended before $b tomorrow.',
      'es':
          'Hoy: $a previsto — piernas pesadas no recomendadas antes de $b mañana.',
      'de': 'Heute: $a geplant — schwere Beine vor $b morgen nicht empfohlen.',
      'it':
          'Oggi: $a previsto — gambe pesanti sconsigliate prima di $b domani.',
    });
  }
  m = RegExp(
          r'^Aujourd’hui : (Haut|Bas) (\d) prévu\. Ces suggestions complètent ta semaine Haut / Bas\.$')
      .firstMatch(fr);
  if (m != null) {
    final a = tr('${m.group(1)} ${m.group(2)}');
    return pick({
      'en':
          'Today: $a planned. These suggestions complete your Upper / Lower week.',
      'es':
          'Hoy: $a previsto. Estas sugerencias completan tu semana Superior / Inferior.',
      'de':
          'Heute: $a geplant. Diese Vorschläge ergänzen deine Ober-/Unterkörper-Woche.',
      'it':
          'Oggi: $a previsto. Questi suggerimenti completano la tua settimana Alta / Bassa.',
    });
  }
  m = RegExp(
          r'^Repos aujourd’hui — (Haut|Bas) (\d) demain\. Une suggestion légère peut s’ajouter si tu veux bouger\.$')
      .firstMatch(fr);
  if (m != null) {
    final a = tr('${m.group(1)} ${m.group(2)}');
    return pick({
      'en':
          'Rest today — $a tomorrow. A light suggestion can be added if you want to move.',
      'es':
          'Descanso hoy — $a mañana. Puedes añadir una sugerencia ligera si quieres moverte.',
      'de':
          'Heute Pause — morgen $a. Ein leichter Vorschlag geht, wenn du dich bewegen willst.',
      'it':
          'Riposo oggi — $a domani. Puoi aggiungere un suggerimento leggero se vuoi muoverti.',
    });
  }
  m = RegExp(r'^À PLACER LOIN DE (HAUT|BAS) (\d)$').firstMatch(fr);
  if (m != null) {
    final a = tr('${m.group(1) == 'HAUT' ? 'Haut' : 'Bas'} ${m.group(2)}')
        .toUpperCase();
    return pick({
      'en': 'KEEP AWAY FROM $a',
      'es': 'LEJOS DE $a',
      'de': 'WEIT VON $a',
      'it': 'LONTANO DA $a',
    });
  }
  m = RegExp(r'^(\d+) séances importées\.$').firstMatch(fr);
  if (m != null) {
    return pick({
      'en': '${m.group(1)} workouts imported.',
      'es': '${m.group(1)} sesiones importadas.',
      'de': '${m.group(1)} Trainings importiert.',
      'it': '${m.group(1)} allenamenti importati.',
    });
  }
  // Ajout suggestion / adoption pack
  m = RegExp(r'^AJOUTER « (.+) »$').firstMatch(fr);
  if (m != null) {
    final t = tr(m.group(1)!);
    return pick({
      'en': 'ADD “$t”',
      'es': 'AÑADIR «$t»',
      'de': '„$t“ HINZUFÜGEN',
      'it': 'AGGIUNGI «$t»'
    });
  }
  m = RegExp(r'^« (.+) » ajoutée le (\w+) à ton programme\.$').firstMatch(fr);
  if (m != null) {
    final t = tr(m.group(1)!);
    final j = tr(m.group(2)!);
    return pick({
      'en': '“$t” added on $j to your program.',
      'es': '«$t» añadida el $j a tu programa.',
      'de': '„$t“ am $j zu deinem Programm hinzugefügt.',
      'it': '«$t» aggiunta $j al tuo programma.',
    });
  }
  m = RegExp(r'^Adopter « (.+) » \?$').firstMatch(fr);
  if (m != null) {
    final t = tr(m.group(1)!);
    return pick({
      'en': 'Adopt “$t”?',
      'es': '¿Adoptar «$t»?',
      'de': '„$t“ übernehmen?',
      'it': 'Adottare «$t»?'
    });
  }
  m = RegExp(
          r'^(\d+) séances/semaine \((.+)\), (\d+) min par séance\.\n\nTon programme perso Haut / Bas est conservé : le pack s’ajoute à ton programme, il ne l’écrase pas\.$')
      .firstMatch(fr);
  if (m != null) {
    final jours = m.group(2)!.split(', ').map(tr).join(', ');
    return pick({
      'en':
          '${m.group(1)} workouts/week ($jours), ${m.group(3)} min per workout.\n\nYour personal Upper / Lower program is kept: the pack is added to your program, it does not overwrite it.',
      'es':
          '${m.group(1)} sesiones/semana ($jours), ${m.group(3)} min por sesión.\n\nTu programa personal Superior / Inferior se conserva: el pack se añade a tu programa, no lo sobrescribe.',
      'de':
          '${m.group(1)} Trainings/Woche ($jours), ${m.group(3)} Min. pro Training.\n\nDein persönliches Ober-/Unterkörper-Programm bleibt erhalten: Das Paket wird hinzugefügt, es überschreibt nichts.',
      'it':
          '${m.group(1)} allenamenti/settimana ($jours), ${m.group(3)} min per allenamento.\n\nIl tuo programma personale Alta / Bassa è conservato: il pacchetto si aggiunge, non lo sovrascrive.',
    });
  }
  m = RegExp(
          r'^Pack « (.+) » adopté : (\d+) séances ajoutées à ton programme\.$')
      .firstMatch(fr);
  if (m != null) {
    final t = tr(m.group(1)!);
    return pick({
      'en': 'Pack “$t” adopted: ${m.group(2)} workouts added to your program.',
      'es':
          'Pack «$t» adoptado: ${m.group(2)} sesiones añadidas a tu programa.',
      'de':
          'Paket „$t“ übernommen: ${m.group(2)} Trainings zu deinem Programm hinzugefügt.',
      'it':
          'Pacchetto «$t» adottato: ${m.group(2)} allenamenti aggiunti al tuo programma.',
    });
  }
  // Fin de séance
  m = RegExp(
          r'^(.+) · (\d+:\d\d)\n(\d+) exercices · (\d+)/(\d+) séries faites\n\nLa séance sera enregistrée\. Tu peux aussi annuler et continuer sans rien perdre\.$')
      .firstMatch(fr);
  if (m != null) {
    final t = tr(m.group(1)!);
    return pick({
      'en':
          '$t · ${m.group(2)}\n${m.group(3)} exercises · ${m.group(4)}/${m.group(5)} sets done\n\nThe workout will be saved. You can also cancel and keep going without losing anything.',
      'es':
          '$t · ${m.group(2)}\n${m.group(3)} ejercicios · ${m.group(4)}/${m.group(5)} series hechas\n\nLa sesión se guardará. También puedes cancelar y seguir sin perder nada.',
      'de':
          '$t · ${m.group(2)}\n${m.group(3)} Übungen · ${m.group(4)}/${m.group(5)} Sätze fertig\n\nDas Training wird gespeichert. Du kannst auch abbrechen und ohne Verlust weitermachen.',
      'it':
          '$t · ${m.group(2)}\n${m.group(3)} esercizi · ${m.group(4)}/${m.group(5)} serie fatte\n\nL’allenamento sarà salvato. Puoi anche annullare e continuare senza perdere nulla.',
    });
  }
  // Compteurs et libellés composés
  m = RegExp(r'^(\d+) exercices · (\d+) min$').firstMatch(fr);
  if (m != null) {
    final ex = pick({
      'en': 'exercises',
      'es': 'ejercicios',
      'de': 'Übungen',
      'it': 'esercizi'
    });
    return '${m.group(1)} $ex · ${m.group(2)} min';
  }
  m = RegExp(r'^(\d+) mouvements · silhouette et vidéo sur chaque fiche$')
      .firstMatch(fr);
  if (m != null) {
    return pick({
      'en': '${m.group(1)} movements · silhouette and video on every card',
      'es': '${m.group(1)} movimientos · silueta y vídeo en cada ficha',
      'de': '${m.group(1)} Bewegungen · Silhouette und Video auf jeder Karte',
      'it': '${m.group(1)} movimenti · silhouette e video su ogni scheda',
    });
  }
  m = RegExp(r'^EXERCICES · (\d+) CHOISIS?$').firstMatch(fr);
  if (m != null) {
    return pick({
      'en': 'EXERCISES · ${m.group(1)} SELECTED',
      'es': 'EJERCICIOS · ${m.group(1)} ELEGIDOS',
      'de': 'ÜBUNGEN · ${m.group(1)} AUSGEWÄHLT',
      'it': 'ESERCIZI · ${m.group(1)} SCELTI',
    });
  }
  m = RegExp(r'^(\d+) PROGRAMMES?$').firstMatch(fr);
  if (m != null) {
    final w = pick({
      'en': 'PROGRAMS',
      'es': 'PROGRAMAS',
      'de': 'PROGRAMME',
      'it': 'PROGRAMMI'
    });
    return '${m.group(1)} $w';
  }
  m = RegExp(r'^(\S+) (\d{4}) · (\d+) séances$').firstMatch(fr);
  if (m != null) {
    final mois = tr(m.group(1)!);
    final w = pick({
      'en': 'workouts',
      'es': 'sesiones',
      'de': 'Trainings',
      'it': 'allenamenti'
    });
    return '$mois ${m.group(2)} · ${m.group(3)} $w';
  }
  m = RegExp(r'^(\d+) min · repos (\d+) s entre séries$').firstMatch(fr);
  if (m != null) {
    return pick({
      'en': '${m.group(1)} min · ${m.group(2)} s rest between sets',
      'es': '${m.group(1)} min · ${m.group(2)} s de descanso entre series',
      'de': '${m.group(1)} Min. · ${m.group(2)} s Pause zwischen Sätzen',
      'it': '${m.group(1)} min · ${m.group(2)} s di riposo tra le serie',
    });
  }
  m = RegExp(r'^Fin dans (\d+:\d\d)$').firstMatch(fr);
  if (m != null) {
    return pick({
      'en': 'Ends in ${m.group(1)}',
      'es': 'Termina en ${m.group(1)}',
      'de': 'Ende in ${m.group(1)}',
      'it': 'Finisce tra ${m.group(1)}',
    });
  }
  m = RegExp(r'^(\d+)/(\d+) · (\d+) ex\.$').firstMatch(fr);
  if (m != null) return fr; // date + compteur, neutre
  return null;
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
  // Thème + jours de séances (2026-12-19)
  'Thème': _t('Theme', 'Tema', 'Design', 'Tema'),
  'THÈME': _t('THEME', 'TEMA', 'DESIGN', 'TEMA'),
  'Système': _t('System', 'Sistema', 'System', 'Sistema'),
  'Sombre': _t('Dark', 'Oscuro', 'Dunkel', 'Scuro'),
  'Clair': _t('Light', 'Claro', 'Hell', 'Chiaro'),
  'Changer le jour':
      _t('Change day', 'Cambiar el día', 'Tag ändern', 'Cambia giorno'),
  'JOUR DE LA SÉANCE': _t('WORKOUT DAY', 'DÍA DE LA SESIÓN',
      'TRAININGSTAG', 'GIORNO DELL’ALLENAMENTO'),
  'JOUR DANS TON PROGRAMME': _t('DAY IN YOUR PROGRAM',
      'DÍA EN TU PROGRAMA', 'TAG IN DEINEM PROGRAMM',
      'GIORNO NEL TUO PROGRAMMA'),
  'Ce jour est déjà pris': _t('This day is already taken',
      'Este día ya está ocupado', 'Dieser Tag ist schon belegt',
      'Questo giorno è già occupato'),
  'Séance déjà dans ta semaine': _t('Workout already in your week',
      'Sesión ya en tu semana', 'Training schon in deiner Woche',
      'Allenamento già nella tua settimana'),
  'Échanger les jours': _t('Swap days', 'Intercambiar los días',
      'Tage tauschen', 'Scambia i giorni'),
  'Les deux séances échangent leur jour': _t(
      'The two workouts swap days',
      'Las dos sesiones intercambian su día',
      'Die beiden Trainings tauschen ihren Tag',
      'I due allenamenti si scambiano il giorno'),
  'Remplacer': _t('Replace', 'Reemplazar', 'Ersetzen', 'Sostituisci'),
  'L’autre séance reste dans ton programme, sans jour fixe': _t(
      'The other workout stays in your program, without a fixed day',
      'La otra sesión queda en tu programa, sin día fijo',
      'Das andere Training bleibt in deinem Programm, ohne festen Tag',
      'L’altro allenamento resta nel tuo programma, senza giorno fisso'),
  'Déplacer': _t('Move', 'Mover', 'Verschieben', 'Sposta'),
  'Elle quitte son jour actuel pour celui-ci': _t(
      'It leaves its current day for this one',
      'Deja su día actual por este',
      'Es verlässt seinen aktuellen Tag für diesen',
      'Lascia il suo giorno attuale per questo'),
  'Aussi ce jour': _t('Also this day', 'También este día',
      'Auch an diesem Tag', 'Anche questo giorno'),
  'Elle aura lieu les deux jours': _t('It will happen on both days',
      'Será los dos días', 'Es findet an beiden Tagen statt',
      'Si farà in entrambi i giorni'),
  'Sans jour récurrent': _t('No recurring day', 'Sin día recurrente',
      'Ohne festen Wochentag', 'Senza giorno ricorrente'),
  'Séance créée à cette date, semaine type inchangée': _t(
      'Workout created on this date, typical week unchanged',
      'Sesión creada en esta fecha, semana tipo sin cambios',
      'Training an diesem Datum erstellt, typische Woche unverändert',
      'Allenamento creato in questa data, settimana tipo invariata'),
  'Ne rien changer': _t('Change nothing', 'No cambiar nada',
      'Nichts ändern', 'Non cambiare nulla'),
  'Retirer de la semaine type': _t('Remove from typical week',
      'Quitar de la semana tipo', 'Aus typischer Woche entfernen',
      'Rimuovi dalla settimana tipo'),
  'La séance et son historique sont conservés': _t(
      'The workout and its history are kept',
      'La sesión y su historial se conservan',
      'Training und Verlauf bleiben erhalten',
      'Allenamento e storico vengono conservati'),
  'Retirée de la semaine type': _t('Removed from typical week',
      'Quitada de la semana tipo', 'Aus typischer Woche entfernt',
      'Rimossa dalla settimana tipo'),
  'Séance déplacée': _t('Workout moved', 'Sesión movida',
      'Training verschoben', 'Allenamento spostato'),
  'Placer une séance ce jour': _t('Place a workout on this day',
      'Colocar una sesión este día', 'Training an diesem Tag platzieren',
      'Metti un allenamento in questo giorno'),
  'Sans jour fixe': _t('No fixed day', 'Sin día fijo',
      'Ohne festen Tag', 'Senza giorno fisso'),
  'jour libre': _t('free day', 'día libre', 'freier Tag', 'giorno libero'),
  'LANGUE': _t('LANGUAGE', 'IDIOMA', 'SPRACHE', 'LINGUA'),
  'Choisis ta langue': _t('Choose your language', 'Elige tu idioma',
      'Wähle deine Sprache', 'Scegli la tua lingua'),
  // Navigation centrale + réglages discrets (2026-12-18)
  'COMMENCER': _t('START', 'EMPEZAR', 'STARTEN', 'INIZIA'),
  'REPOS AUJOURD’HUI':
      _t('REST TODAY', 'DESCANSO HOY', 'HEUTE PAUSE', 'RIPOSO OGGI'),
  'Choisis une séance': _t('Pick a workout', 'Elige una sesión',
      'Wähle ein Training', 'Scegli un allenamento'),
  'Ouvrir les réglages': _t('Open settings', 'Abrir ajustes',
      'Einstellungen öffnen', 'Apri impostazioni'),
  // Accueil
  'AUJOURD’HUI': _t('TODAY', 'HOY', 'HEUTE', 'OGGI'),
  'COMMENCER LA SÉANCE': _t('START WORKOUT', 'EMPEZAR LA SESIÓN',
      'TRAINING STARTEN', 'INIZIA ALLENAMENTO'),
  'NOUVELLE SÉANCE':
      _t('NEW WORKOUT', 'NUEVA SESIÓN', 'NEUES TRAINING', 'NUOVO ALLENAMENTO'),
  'TON PROGRAMME':
      _t('YOUR PROGRAM', 'TU PROGRAMA', 'DEIN PROGRAMM', 'IL TUO PROGRAMMA'),
  'MES SÉANCES': _t(
      'MY WORKOUTS', 'MIS SESIONES', 'MEINE TRAININGS', 'I MIEI ALLENAMENTI'),
  'SUGGESTIONS': _t('SUGGESTIONS', 'SUGERENCIAS', 'VORSCHLÄGE', 'SUGGERIMENTI'),
  'SUGGESTIONS DE SÉANCES': _t('WORKOUT SUGGESTIONS', 'SESIONES SUGERIDAS',
      'TRAININGSVORSCHLÄGE', 'ALLENAMENTI SUGGERITI'),
  'PRÊTES À LANCER': _t(
      'READY TO START', 'LISTAS PARA EMPEZAR', 'STARTKLAR', 'PRONTI A PARTIRE'),
  'PROGRAMMES': _t('PROGRAMS', 'PROGRAMAS', 'PROGRAMME', 'PROGRAMMI'),
  'PROGRAMMES · SALLE / MAISON · PPL · SPLIT': _t(
      'PROGRAMS · GYM / HOME · PPL · SPLIT',
      'PROGRAMAS · GIMNASIO / CASA · PPL · SPLIT',
      'PROGRAMME · STUDIO / ZUHAUSE · PPL · SPLIT',
      'PROGRAMMI · PALESTRA / CASA · PPL · SPLIT'),
  'COMPATIBLE AVEC AUJOURD’HUI':
      _t('FITS TODAY', 'COMPATIBLE CON HOY', 'PASST ZU HEUTE', 'ADATTO A OGGI'),
  'Ces suggestions complètent ta semaine Haut / Bas.': _t(
      'These suggestions complete your Upper / Lower week.',
      'Estas sugerencias completan tu semana Superior / Inferior.',
      'Diese Vorschläge ergänzen deine Ober-/Unterkörper-Woche.',
      'Questi suggerimenti completano la tua settimana Alta / Bassa.'),
  'Choisis une suggestion selon ton énergie du jour.': _t(
      'Pick a suggestion based on your energy today.',
      'Elige una sugerencia según tu energía de hoy.',
      'Wähle einen Vorschlag nach deiner heutigen Energie.',
      'Scegli un suggerimento in base alla tua energia di oggi.'),
  'Une suggestion légère peut s’ajouter si tu veux bouger.': _t(
      'A light suggestion can be added if you want to move.',
      'Puedes añadir una sugerencia ligera si quieres moverte.',
      'Ein leichter Vorschlag geht, wenn du dich bewegen willst.',
      'Puoi aggiungere un suggerimento leggero se vuoi muoverti.'),
  // Actions
  'LANCER': _t('START', 'EMPEZAR', 'STARTEN', 'AVVIA'),
  'AJOUTER À MON PROGRAMME': _t('ADD TO MY PROGRAM', 'AÑADIR A MI PROGRAMA',
      'ZU MEINEM PROGRAMM', 'AGGIUNGI AL MIO PROGRAMMA'),
  'AJOUTER CETTE SÉANCE': _t('ADD THIS WORKOUT', 'AÑADIR ESTA SESIÓN',
      'DIESES TRAINING HINZUFÜGEN', 'AGGIUNGI QUESTO ALLENAMENTO'),
  'ADOPTER CE PACK': _t('ADOPT THIS PACK', 'ADOPTAR ESTE PACK',
      'DIESES PAKET ÜBERNEHMEN', 'ADOTTA QUESTO PACCHETTO'),
  'ADOPTER LE PACK': _t('ADOPT THE PACK', 'ADOPTAR EL PACK', 'PAKET ÜBERNEHMEN',
      'ADOTTA IL PACCHETTO'),
  'ANNULER': _t('CANCEL', 'CANCELAR', 'ABBRECHEN', 'ANNULLA'),
  'VALIDER': _t('CONFIRM', 'VALIDAR', 'BESTÄTIGEN', 'CONFERMA'),
  'PAUSE': _t('PAUSE', 'PAUSA', 'PAUSE', 'PAUSA'),
  'REPRENDRE': _t('RESUME', 'REANUDAR', 'WEITER', 'RIPRENDI'),
  'Par où commencer ?': _t('Where do you want to start?', '¿Por dónde empezar?', 'Womit möchtest du starten?', 'Da dove vuoi iniziare?'),
  'Aucun programme imposé : choisis ton point de départ.': _t('No imposed program: choose your starting point.', 'Ningún programa impuesto: elige tu punto de partida.', 'Kein vorgegebenes Programm: wähle deinen Startpunkt.', 'Nessun programma imposto: scegli il tuo punto di partenza.'),
  'Partir de zéro': _t('Start from scratch', 'Empezar de cero', 'Von vorne beginnen', 'Partire da zero'),
  'Crée tes séances une par une': _t('Create your workouts one by one', 'Crea tus sesiones una a una', 'Erstelle deine Trainings einzeln', 'Crea le tue sessioni una a una'),
  'Choisir un programme': _t('Choose a program', 'Elegir un programa', 'Programm wählen', 'Scegli un programma'),
  'Packs salle / maison, PPL, split…': _t('Gym / home packs, PPL, split…', 'Packs gimnasio / casa, PPL, split…', 'Studio- / Zuhause-Pakete, PPL, Split…', 'Pacchetti palestra / casa, PPL, split…'),
  'Importer un JSON': _t('Import a JSON', 'Importar un JSON', 'JSON importieren', 'Importa un JSON'),
  'Backup ancienne app ou export MuscuApp': _t('Old app backup or MuscuApp export', 'Copia de la app antigua o exportación MuscuApp', 'Backup der alten App oder MuscuApp-Export', 'Backup vecchia app o export MuscuApp'),
  'IMPORTER': _t('IMPORT', 'IMPORTAR', 'IMPORTIEREN', 'IMPORTA'),
  'À toi de jouer': _t('Your move', 'Te toca', 'Du bist dran', 'Tocca a te'),
  'Crée ta première séance ou choisis un programme': _t('Create your first workout or choose a program', 'Crea tu primera sesión o elige un programa', 'Erstelle dein erstes Training oder wähle ein Programm', 'Crea la tua prima sessione o scegli un programma'),
  'Aucune séance pour le moment.': _t('No workouts yet.', 'Ninguna sesión por el momento.', 'Noch keine Trainings.', 'Nessuna sessione per ora.'),
  'REPOS APRÈS LA SÉRIE': _t('REST AFTER THE SET', 'DESCANSO TRAS LA SERIE', 'PAUSE NACH DEM SATZ', 'RIPOSO DOPO LA SERIE'),
  'Défaut': _t('Default', 'Por defecto', 'Standard', 'Predefinito'),
  'Sans repos': _t('No rest', 'Sin descanso', 'Keine Pause', 'Nessun riposo'),
  'Choisir le repos après chaque série': _t('Choose rest after each set', 'Elegir el descanso tras cada serie', 'Pause nach jedem Satz wählen', 'Scegli il riposo dopo ogni serie'),
  'Fenêtre défaut / presets / perso, sinon lancement direct': _t('Default / presets / custom sheet, otherwise starts directly', 'Ventana por defecto / preajustes / personalizado, si no inicio directo', 'Standard / Presets / Eigene, sonst Direktstart', 'Finestra predefinito / preset / personalizzato, altrimenti avvio diretto'),
  'Repos proposé en premier (1:30 d\'origine)': _t('Rest offered first (1:30 originally)', 'Descanso propuesto primero (1:30 de origen)', 'Zuerst vorgeschlagene Pause (ursprünglich 1:30)', 'Riposo proposto per primo (1:30 in origine)'),
  'Perso': _t('Custom', 'Personalizado', 'Eigene', 'Personalizzato'),
  'Repos personnalisé': _t('Custom rest', 'Descanso personalizado',
      'Eigene Pause', 'Riposo personalizzato'),
  'Preset': _t('Preset', 'Preajuste', 'Preset', 'Preset'),
  'Quel jour dans ton programme ?': _t(
      'Which day in your program?',
      '¿Qué día en tu programa?',
      'Welcher Tag in deinem Programm?',
      'Quale giorno nel tuo programma?'),
  // Séance live
  'SÉRIE': _t('SET', 'SERIE', 'SATZ', 'SERIE'),
  'PRÉCÉDENT': _t('PREVIOUS', 'ANTERIOR', 'VORHER', 'PRECEDENTE'),
  'REPS': _t('REPS', 'REPS', 'WDH.', 'RIP'),
  '+ AJOUTER UNE SÉRIE': _t('+ ADD A SET', '+ AÑADIR UNA SERIE',
      '+ SATZ HINZUFÜGEN', '+ AGGIUNGI UNA SERIE'),
  'Terminer la séance ?': _t('Finish workout?', '¿Terminar la sesión?',
      'Training beenden?', 'Terminare l’allenamento?'),
  'TERMINER': _t('FINISH', 'TERMINAR', 'BEENDEN', 'TERMINA'),
  'TERMINER ET ENREGISTRER': _t('FINISH AND SAVE', 'TERMINAR Y GUARDAR',
      'BEENDEN UND SPEICHERN', 'TERMINA E SALVA'),
  'Séance en cours': _t('Workout in progress', 'Sesión en curso',
      'Training läuft', 'Allenamento in corso'),
  'REPRENDRE LA SÉANCE': _t('RESUME WORKOUT', 'REANUDAR LA SESIÓN',
      'TRAINING FORTSETZEN', 'RIPRENDI L’ALLENAMENTO'),
  'Réduire la séance': _t('Minimize workout', 'Minimizar la sesión',
      'Training minimieren', 'Riduci l’allenamento'),
  'Abandonner la séance': _t('Discard workout', 'Descartar la sesión',
      'Training verwerfen', 'Scarta l’allenamento'),
  'Abandonner la séance ?': _t('Discard workout?', '¿Descartar la sesión?',
      'Training verwerfen?', 'Scartare l’allenamento?'),
  'La séance en cours sera abandonnée sans être enregistrée.': _t(
      'The current workout will be discarded without being saved.',
      'La sesión actual se descartará sin guardarse.',
      'Das aktuelle Training wird ohne Speichern verworfen.',
      'L’allenamento in corso sarà scartato senza essere salvato.'),
  'ABANDONNER': _t('DISCARD', 'DESCARTAR', 'VERWERFEN', 'SCARTA'),
  'Nombre de répétitions': _t('Number of reps', 'Número de repeticiones',
      'Anzahl der Wiederholungen', 'Numero di ripetizioni'),
  'Diminuer les répétitions': _t('Decrease reps', 'Reducir repeticiones',
      'Wiederholungen verringern', 'Diminuisci le ripetizioni'),
  'Augmenter les répétitions': _t('Increase reps', 'Aumentar repeticiones',
      'Wiederholungen erhöhen', 'Aumenta le ripetizioni'),
  'Modifier les répétitions': _t('Edit reps', 'Editar repeticiones',
      'Wiederholungen bearbeiten', 'Modifica le ripetizioni'),
  'TIMER DE REPOS': _t('REST TIMER', 'TEMPORIZADOR DE DESCANSO', 'PAUSEN-TIMER',
      'TIMER DI RIPOSO'),
  'Repos': _t('Rest', 'Descanso', 'Pause', 'Riposo'),
  'Temps par défaut': _t('Default time', 'Tiempo por defecto', 'Standardzeit',
      'Tempo predefinito'),
  'Bouton rapide pendant la séance': _t(
      'Quick button during the workout',
      'Botón rápido durante la sesión',
      'Schnellbutton während des Trainings',
      'Pulsante rapido durante l’allenamento'),
  // Nouvelle séance
  'Séance libre': _t(
      'Free workout', 'Sesión libre', 'Freies Training', 'Allenamento libero'),
  'Séance libre vide': _t('Empty free workout', 'Sesión libre vacía',
      'Leeres freies Training', 'Allenamento libero vuoto'),
  'Libre': _t('Free', 'Libre', 'Frei', 'Libero'),
  'ENREGISTRER LA SÉANCE': _t('SAVE WORKOUT', 'GUARDAR LA SESIÓN',
      'TRAINING SPEICHERN', 'SALVA ALLENAMENTO'),
  'NOM DE LA SÉANCE': _t('WORKOUT NAME', 'NOMBRE DE LA SESIÓN',
      'NAME DES TRAININGS', 'NOME DELL’ALLENAMENTO'),
  'JOUR': _t('DAY', 'DÍA', 'TAG', 'GIORNO'),
  'PARTIR DE': _t('START FROM', 'PARTIR DE', 'AUSGEHEN VON', 'PARTI DA'),
  // Programmes / filtres
  'PACKS COMPLETS HEBDOMADAIRES': _t(
      'FULL WEEKLY PACKS',
      'PACKS SEMANALES COMPLETOS',
      'KOMPLETTE WOCHENPAKETE',
      'PACCHETTI SETTIMANALI COMPLETI'),
  'SEMAINE TYPE':
      _t('TYPICAL WEEK', 'SEMANA TIPO', 'TYPISCHE WOCHE', 'SETTIMANA TIPO'),
  'LIEU': _t('PLACE', 'LUGAR', 'ORT', 'LUOGO'),
  'DURÉE PAR SÉANCE': _t('DURATION PER WORKOUT', 'DURACIÓN POR SESIÓN',
      'DAUER PRO TRAINING', 'DURATA PER ALLENAMENTO'),
  'JOURS / SEMAINE':
      _t('DAYS / WEEK', 'DÍAS / SEMANA', 'TAGE / WOCHE', 'GIORNI / SETTIMANA'),
  'TYPE': _t('TYPE', 'TIPO', 'TYP', 'TIPO'),
  'NIVEAU': _t('LEVEL', 'NIVEL', 'LEVEL', 'LIVELLO'),
  'Salle': _t('Gym', 'Gimnasio', 'Studio', 'Palestra'),
  'Maison': _t('Home', 'Casa', 'Zuhause', 'Casa'),
  'Tous': _t('All', 'Todos', 'Alle', 'Tutti'),
  'Toutes': _t('All', 'Todas', 'Alle', 'Tutte'),
  'TOUT': _t('ALL', 'TODO', 'ALLE', 'TUTTO'),
  'Tous niveaux':
      _t('All levels', 'Todos los niveles', 'Alle Level', 'Tutti i livelli'),
  'Débutant': _t('Beginner', 'Principiante', 'Anfänger', 'Principiante'),
  'Intermédiaire':
      _t('Intermediate', 'Intermedio', 'Mittelstufe', 'Intermedio'),
  'Avancé': _t('Advanced', 'Avanzado', 'Fortgeschritten', 'Avanzato'),
  'Touche TOUT pour réinitialiser.': _t(
      'Tap ALL to reset.',
      'Toca TODO para reiniciar.',
      'Tippe auf ALLE zum Zurücksetzen.',
      'Tocca TUTTO per azzerare.'),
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
  'Corps entier':
      _t('Full body', 'Cuerpo entero', 'Ganzkörper', 'Corpo intero'),
  'RÉPARTITION MUSCULAIRE': _t('MUSCLE SPLIT', 'REPARTO MUSCULAR',
      'MUSKELVERTEILUNG', 'DISTRIBUZIONE MUSCOLARE'),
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
  'Développé assis machine': _t('Seated chest press', 'Press de pecho sentado',
      'Brustpresse sitzend', 'Chest press seduto'),
  'Développé couché barre': _t(
      'Barbell bench press',
      'Press de banca con barra',
      'Bankdrücken Langhantel',
      'Panca piana bilanciere'),
  'Développé couché haltères': _t(
      'Dumbbell bench press',
      'Press de banca con mancuernas',
      'Bankdrücken Kurzhanteln',
      'Panca piana manubri'),
  'Développé incliné': _t('Incline bench press', 'Press inclinado',
      'Schrägbankdrücken', 'Panca inclinata'),
  'Pec fly / pec deck': _t('Pec fly / pec deck', 'Pec fly / pec deck',
      'Butterfly / Pec Deck', 'Pec fly / pec deck'),
  'Écarté poulie':
      _t('Cable fly', 'Aperturas en polea', 'Kabelzug Fly', 'Croci ai cavi'),
  'Dips': _t('Dips', 'Fondos', 'Dips', 'Dip'),
  'Dips assis machine': _t('Seated dip machine', 'Fondos en máquina sentado',
      'Dip-Maschine sitzend', 'Dip machine seduto'),
  'Pompes': _t('Push-ups', 'Flexiones', 'Liegestütze', 'Flessioni'),
  'Tractions': _t('Pull-ups', 'Dominadas', 'Klimmzüge', 'Trazioni'),
  'Tirage vertical':
      _t('Lat pulldown', 'Jalón al pecho', 'Latzug', 'Lat machine'),
  'Tirage horizontal poulie': _t('Seated cable row', 'Remo en polea sentado',
      'Rudern am Kabel sitzend', 'Rematore ai cavi seduto'),
  'Rowing barre': _t('Barbell row', 'Remo con barra', 'Langhantelrudern',
      'Rematore bilanciere'),
  'Rowing haltère un bras': _t(
      'One-arm dumbbell row',
      'Remo con mancuerna a un brazo',
      'Einarmiges Kurzhantelrudern',
      'Rematore manubrio un braccio'),
  'Rowing machine':
      _t('Machine row', 'Remo en máquina', 'Rudermaschine', 'Rematore machine'),
  'Soulevé de terre':
      _t('Deadlift', 'Peso muerto', 'Kreuzheben', 'Stacco da terra'),
  'Squat barre': _t('Barbell squat', 'Sentadilla con barra',
      'Kniebeuge Langhantel', 'Squat bilanciere'),
  'Presse à cuisses':
      _t('Leg press', 'Prensa de piernas', 'Beinpresse', 'Leg press'),
  'Leg extension': _t(
      'Leg extension', 'Extensión de piernas', 'Beinstrecker', 'Leg extension'),
  'Leg curl': _t('Leg curl', 'Curl femoral', 'Beinbeuger', 'Leg curl'),
  'Hack squat':
      _t('Hack squat', 'Hack squat', 'Hackenschmidt-Kniebeuge', 'Hack squat'),
  'Fentes': _t('Lunges', 'Zancadas', 'Ausfallschritte', 'Affondi'),
  'Mollets debout': _t('Standing calf raise', 'Gemelos de pie',
      'Wadenheben stehend', 'Calf raise in piedi'),
  'Développé militaire barre': _t(
      'Barbell overhead press',
      'Press militar con barra',
      'Schulterdrücken Langhantel',
      'Military press bilanciere'),
  'Développé militaire machine': _t(
      'Shoulder press machine',
      'Press de hombros en máquina',
      'Schulterpresse Maschine',
      'Shoulder press machine'),
  'Développé épaules haltères': _t(
      'Dumbbell shoulder press',
      'Press de hombros con mancuernas',
      'Schulterdrücken Kurzhanteln',
      'Shoulder press manubri'),
  'Élévations latérales': _t('Lateral raises', 'Elevaciones laterales',
      'Seitheben', 'Alzate laterali'),
  'Oiseau': _t('Rear delt fly', 'Pájaros', 'Reverse Fly', 'Alzate posteriori'),
  'Deltoïdes antérieurs': _t(
      'Front raises', 'Elevaciones frontales', 'Frontheben', 'Alzate frontali'),
  'Curl barre': _t(
      'Barbell curl', 'Curl con barra', 'Langhantel-Curl', 'Curl bilanciere'),
  'Curl haltères': _t('Dumbbell curl', 'Curl con mancuernas', 'Kurzhantel-Curl',
      'Curl manubri'),
  'Curl poulie barre': _t('Cable bar curl', 'Curl en polea con barra',
      'Kabel-Curl Stange', 'Curl ai cavi barra'),
  'Curl hammer poulie': _t('Cable hammer curl', 'Curl martillo en polea',
      'Hammer-Curl am Kabel', 'Curl hammer ai cavi'),
  'Extension triceps poulie': _t(
      'Triceps pushdown',
      'Extensión de tríceps en polea',
      'Trizepsdrücken am Kabel',
      'Pushdown tricipiti'),
  'Extension triceps au-dessus de la tête': _t(
      'Overhead triceps extension',
      'Extensión de tríceps sobre la cabeza',
      'Trizepsstrecken über Kopf',
      'Estensione tricipiti sopra la testa'),
  'Barre au front':
      _t('Skull crusher', 'Press francés', 'French Press', 'French press'),
  'Crunch poulie haute': _t(
      'Cable crunch', 'Crunch en polea alta', 'Kabel-Crunch', 'Crunch ai cavi'),
  'Crunch machine': _t('Machine crunch', 'Crunch en máquina', 'Crunch-Maschine',
      'Crunch machine'),
  'Crunch au sol': _t('Floor crunch', 'Crunch en el suelo', 'Crunch am Boden',
      'Crunch a terra'),
  'Relevé de jambes suspendu': _t(
      'Hanging leg raise',
      'Elevación de piernas colgado',
      'Beinheben hängend',
      'Sollevamento gambe appeso'),
  'Planche': _t('Plank', 'Plancha', 'Plank', 'Plank'),
  'Trapèzes (shrug)': _t('Shrug', 'Encogimientos', 'Shrugs', 'Scrollate'),
  'Rameur': _t('Rowing machine', 'Remo ergómetro', 'Rudergerät', 'Vogatore'),
  'Vélo': _t(
      'Stationary bike', 'Bicicleta estática', 'Fahrrad-Ergometer', 'Cyclette'),
  'Tapis de course':
      _t('Treadmill', 'Cinta de correr', 'Laufband', 'Tapis roulant'),

  // --- Finition traductions (2026-12-18) : packs, suggestions, dialogues ---
  'ARRÊTER': _t('STOP', 'DETENER', 'STOPPEN', 'FERMA'),
  'REPOS': _t('REST', 'DESCANSO', 'PAUSE', 'RIPOSO'),
  'MUSCLES CIBLÉS': _t(
      'TARGET MUSCLES', 'MÚSCULOS OBJETIVO', 'ZIELMUSKELN', 'MUSCOLI TARGET'),
  'DÉMONSTRATION':
      _t('DEMONSTRATION', 'DEMOSTRACIÓN', 'DEMONSTRATION', 'DIMOSTRAZIONE'),
  'EXÉCUTION': _t('EXECUTION', 'EJECUCIÓN', 'AUSFÜHRUNG', 'ESECUZIONE'),
  'VOIR LES SUGGESTIONS': _t('SEE SUGGESTIONS', 'VER SUGERENCIAS',
      'VORSCHLÄGE ANSEHEN', 'VEDI SUGGERIMENTI'),
  'Ton programme Haut / Bas — 4 séances': _t(
      'Your Upper / Lower program — 4 workouts',
      'Tu programa Superior / Inferior — 4 sesiones',
      'Dein Ober-/Unterkörper-Programm — 4 Trainings',
      'Il tuo programma Alta / Bassa — 4 allenamenti'),
  'MAR · MER · VEN · SAM': _t('TUE · WED · FRI · SAT', 'MAR · MIÉ · VIE · SÁB',
      'DI · MI · FR · SA', 'MAR · MER · VEN · SAB'),
  'Ex. Haut 3, Bras, Séance libre…': _t(
      'E.g. Upper 3, Arms, Free workout…',
      'Ej. Superior 3, Brazos, Sesión libre…',
      'Z. B. Oberkörper 3, Arme, Freies Training…',
      'Es. Parte alta 3, Braccia, Allenamento libero…'),
  'CHOISIS AU MOINS 1 EXERCICE': _t(
      'PICK AT LEAST 1 EXERCISE',
      'ELIGE AL MENOS 1 EJERCICIO',
      'WÄHLE MINDESTENS 1 ÜBUNG',
      'SCEGLI ALMENO 1 ESERCIZIO'),
  'SÉANCES': _t('WORKOUTS', 'SESIONES', 'TRAININGS', 'ALLENAMENTI'),
  'MINUTES': _t('MINUTES', 'MINUTOS', 'MINUTEN', 'MINUTI'),
  'Repos terminé':
      _t('Rest over', 'Descanso terminado', 'Pause vorbei', 'Riposo finito'),
  'À toi de jouer.':
      _t('Your turn.', 'Te toca.', 'Du bist dran.', 'Tocca a te.'),
  'Repos en cours':
      _t('Resting', 'Descanso en curso', 'Pause läuft', 'Riposo in corso'),
  'Fin de repos':
      _t('Rest finished', 'Fin del descanso', 'Pausenende', 'Fine riposo'),
  'Pause': _t('Pause', 'Pausa', 'Pause', 'Pausa'),
  'Reprendre': _t('Resume', 'Reanudar', 'Weiter', 'Riprendi'),
  'Arrêter': _t('Stop', 'Detener', 'Stopp', 'Ferma'),
  'restantes': _t('remaining', 'restantes', 'übrig', 'rimanenti'),
  'Notifications du chrono': _t('Timer notifications', 'Notificaciones del temporizador', 'Timer-Benachrichtigungen', 'Notifiche del timer'),
  'Autoriser les notifications MuscuApp': _t('Allow MuscuApp notifications', 'Permitir notificaciones de MuscuApp', 'MuscuApp-Benachrichtigungen erlauben', 'Consenti le notifiche MuscuApp'),
  'Hyper Island / Live Updates': _t('Hyper Island / Live Updates', 'Hyper Island / Live Updates', 'Hyper Island / Live Updates', 'Hyper Island / Live Updates'),
  'Activer les mises à jour en direct du chrono': _t('Enable live timer updates', 'Activar actualizaciones en directo del temporizador', 'Live-Updates des Timers aktivieren', 'Attiva gli aggiornamenti live del timer'),
  'Bulle par-dessus les applis': _t('Bubble over other apps', 'Burbuja sobre otras apps', 'Blase über anderen Apps', 'Bolla sopra le altre app'),
  'Afficher la bulle flottante hors de MuscuApp': _t('Show the floating bubble outside MuscuApp', 'Mostrar la burbuja flotante fuera de MuscuApp', 'Schwebende Blase außerhalb von MuscuApp anzeigen', 'Mostra la bolla fluttuante fuori da MuscuApp'),
  'Batterie et démarrage Xiaomi': _t('Xiaomi battery and autostart', 'Batería y arranque Xiaomi', 'Xiaomi Akku und Autostart', 'Batteria e avvio Xiaomi'),
  'Sans restriction, démarrage automatique activé': _t('No restrictions, autostart enabled', 'Sin restricciones, arranque automático activado', 'Keine Einschränkungen, Autostart aktiviert', 'Nessuna restrizione, avvio automatico attivo'),
  'Jambes lourdes : évite si possible la veille de Bas 1 (mer) et Bas 2 (sam).': _t(
      'Heavy legs: avoid if possible the day before Lower 1 (Wed) and Lower 2 (Sat).',
      'Piernas pesadas: evita si es posible la víspera de Inferior 1 (mié) e Inferior 2 (sáb).',
      'Schwere Beine: möglichst nicht am Tag vor Unterkörper 1 (Mi) und Unterkörper 2 (Sa).',
      'Gambe pesanti: evita se possibile il giorno prima di Parte bassa 1 (mer) e Parte bassa 2 (sab).'),
  'Échauffe-toi avec une série légère, sans aller à l’échec.': _t(
      'Warm up with a light set, without going to failure.',
      'Calienta con una serie ligera, sin llegar al fallo.',
      'Wärme dich mit einem leichten Satz auf, ohne bis zum Versagen zu gehen.',
      'Riscaldati con una serie leggera, senza arrivare al cedimento.'),
  'Contrôle la phase excentrique, 2 secondes de descente.': _t(
      'Control the eccentric phase, 2 seconds down.',
      'Controla la fase excéntrica, 2 segundos de bajada.',
      'Kontrolliere die exzentrische Phase, 2 Sekunden abwärts.',
      'Controlla la fase eccentrica, 2 secondi di discesa.'),
  'Note chaque série : c’est ce qui fait progresser tes charges.': _t(
      'Log every set: that is what makes your weights go up.',
      'Anota cada serie: es lo que hace progresar tus cargas.',
      'Notiere jeden Satz: So steigen deine Gewichte.',
      'Annota ogni serie: è così che i tuoi carichi salgono.'),
  'Lancé quand tu termines une série (1:30 d\'origine)': _t(
      'Starts when you finish a set (1:30 by default)',
      'Empieza cuando terminas una serie (1:30 por defecto)',
      'Startet, wenn du einen Satz beendest (standardmäßig 1:30)',
      'Parte quando finisci una serie (1:30 di default)'),
  'Dès que tu lances un repos, le chrono passe automatiquement en bulle flottante. En arrière-plan sur Android, il reste visible en notification avec compte à rebours. Autorise les notifications quand l\'app le demande.': _t(
      'As soon as you start a rest, the timer automatically becomes a floating bubble. In the background on Android, it stays visible as a countdown notification. Allow notifications when the app asks.',
      'En cuanto empiezas un descanso, el temporizador se convierte automáticamente en una burbuja flotante. En segundo plano en Android, sigue visible como notificación con cuenta atrás. Permite las notificaciones cuando la app lo pida.',
      'Sobald du eine Pause startest, wird der Timer automatisch zur schwebenden Blase. Im Hintergrund bleibt er auf Android als Countdown-Benachrichtigung sichtbar. Erlaube Benachrichtigungen, wenn die App fragt.',
      'Appena avvii un riposo, il timer diventa automaticamente una bolla fluttuante. In background su Android resta visibile come notifica con conto alla rovescia. Consenti le notifiche quando l’app lo chiede.'),
  'Salle ou maison, 30 min à 1 h 30, PPL, split, upper/lower, full body… Filtre, ouvre un pack, lance une séance ou adopte la semaine complète.': _t(
      'Gym or home, 30 min to 1 h 30, PPL, split, upper/lower, full body… Filter, open a pack, start a workout or adopt the full week.',
      'Gimnasio o casa, de 30 min a 1 h 30, PPL, split, upper/lower, full body… Filtra, abre un pack, empieza una sesión o adopta la semana completa.',
      'Studio oder Zuhause, 30 Min. bis 1 Std. 30, PPL, Split, Upper/Lower, Full Body… Filtern, Paket öffnen, Training starten oder die ganze Woche übernehmen.',
      'Palestra o casa, da 30 min a 1 h 30, PPL, split, upper/lower, full body… Filtra, apri un pacchetto, avvia un allenamento o adotta l’intera settimana.'),
  'Aucun programme avec ces filtres. Touche TOUT pour réinitialiser.': _t(
      'No program with these filters. Tap ALL to reset.',
      'Ningún programa con estos filtros. Toca TODO para reiniciar.',
      'Kein Programm mit diesen Filtern. Tippe auf ALLE zum Zurücksetzen.',
      'Nessun programma con questi filtri. Tocca TUTTO per azzerare.'),
  'Confirmation demandée. Ton programme perso Haut / Bas est conservé, le pack s’ajoute aux jours indiqués.': _t(
      'Confirmation required. Your personal Upper / Lower program is kept, the pack is added on the days shown.',
      'Se pide confirmación. Tu programa personal Superior / Inferior se conserva, el pack se añade en los días indicados.',
      'Bestätigung erforderlich. Dein persönliches Ober-/Unterkörper-Programm bleibt erhalten, das Paket wird an den angegebenen Tagen hinzugefügt.',
      'Conferma richiesta. Il tuo programma personale Alta / Bassa è conservato, il pacchetto si aggiunge nei giorni indicati.'),
  'Jour de repos dans ton programme Haut / Bas. Choisis une suggestion selon ton énergie du jour.': _t(
      'Rest day in your Upper / Lower program. Pick a suggestion based on your energy today.',
      'Día de descanso en tu programa Superior / Inferior. Elige una sugerencia según tu energía de hoy.',
      'Ruhetag in deinem Ober-/Unterkörper-Programm. Wähle einen Vorschlag nach deiner heutigen Energie.',
      'Giorno di riposo nel tuo programma Alta / Bassa. Scegli un suggerimento in base alla tua energia di oggi.'),
  // Muscles / parties de composés
  'Pecs haut':
      _t('Upper chest', 'Pectoral superior', 'Obere Brust', 'Petto alto'),
  'Pecs bas':
      _t('Lower chest', 'Pectoral inferior', 'Untere Brust', 'Petto basso'),
  'Dos épaisseur': _t('Back thickness', 'Espesor de espalda', 'Rückendicke',
      'Spessore schiena'),
  'Dorsaux': _t('Lats', 'Dorsales', 'Latissimus', 'Dorsali'),
  'Lombaires': _t('Lower back', 'Lumbares', 'Unterer Rücken', 'Lombari'),
  'Chaîne postérieure': _t('Posterior chain', 'Cadena posterior',
      'Hintere Kette', 'Catena posteriore'),
  'Fessiers': _t('Glutes', 'Glúteos', 'Gesäß', 'Glutei'),
  'Ischio-jambiers':
      _t('Hamstrings', 'Isquiotibiales', 'Beinbeuger', 'Femorali'),
  'Ischios': _t('Hamstrings', 'Isquiotibiales', 'Beinbeuger', 'Femorali'),
  'Deltoïdes moyens': _t('Side delts', 'Deltoides medios',
      'Seitliche Deltamuskeln', 'Deltoidi laterali'),
  'Deltoïdes avant': _t('Front delts', 'Deltoides anteriores',
      'Vordere Deltamuskeln', 'Deltoidi anteriori'),
  'Deltoïdes arrière': _t('Rear delts', 'Deltoides posteriores',
      'Hintere Deltamuskeln', 'Deltoidi posteriori'),
  'Arrière épaules': _t('Rear delts', 'Deltoides posteriores',
      'Hintere Schulter', 'Deltoidi posteriori'),
  'Brachial': _t('Brachialis', 'Braquial', 'Brachialis', 'Brachiale'),
  'Triceps (longue portion)': _t(
      'Triceps (long head)',
      'Tríceps (porción larga)',
      'Trizeps (langer Kopf)',
      'Tricipiti (capo lungo)'),
  'Grand droit': _t('Rectus abdominis', 'Recto abdominal',
      'Gerader Bauchmuskel', 'Retto addominale'),
  'Bas des abdos': _t('Lower abs', 'Abdominales inferiores',
      'Untere Bauchmuskeln', 'Addominali bassi'),
  'Gainage': _t('Core', 'Core', 'Rumpf', 'Core'),
  'Haut du corps':
      _t('Upper body', 'Tren superior', 'Oberkörper', 'Parte alta'),
  'Haltères': _t('Dumbbells', 'Mancuernas', 'Kurzhanteln', 'Manubri'),
  'Poids du corps':
      _t('Bodyweight', 'Peso corporal', 'Körpergewicht', 'Corpo libero'),
  'Sans machine':
      _t('No machine', 'Sin máquina', 'Ohne Maschine', 'Senza macchina'),
  // Titres suggestions / séances de packs
  'Bras + épaules': _t('Arms + shoulders', 'Brazos + hombros',
      'Arme + Schultern', 'Braccia + spalle'),
  'Full body express': _t('Full body express', 'Full body exprés',
      'Full Body Express', 'Full body express'),
  'Abdos + cardio': _t('Abs + cardio', 'Abdominales + cardio', 'Bauch + Cardio',
      'Addominali + cardio'),
  'Express maison':
      _t('Home express', 'Exprés en casa', 'Express zuhause', 'Express casa'),
  'Push express':
      _t('Push express', 'Push exprés', 'Push Express', 'Push express'),
  'Pull express':
      _t('Pull express', 'Pull exprés', 'Pull Express', 'Pull express'),
  'Legs express':
      _t('Legs express', 'Legs exprés', 'Legs Express', 'Legs express'),
  'Épaules + bras': _t('Shoulders + arms', 'Hombros + brazos',
      'Schultern + Arme', 'Spalle + braccia'),
  'Torse': _t('Torso', 'Torso', 'Torso', 'Torso'),
  'Full body maison': _t('Home full body', 'Full body en casa',
      'Full Body zuhause', 'Full body casa'),
  'Haut maison': _t('Home upper', 'Tren superior en casa', 'Oberkörper zuhause',
      'Parte alta casa'),
  'Bas maison': _t('Home lower', 'Tren inferior en casa', 'Unterkörper zuhause',
      'Parte bassa casa'),
  'Upper haltères': _t('Dumbbell upper', 'Tren superior con mancuernas',
      'Oberkörper Kurzhanteln', 'Parte alta manubri'),
  'Lower haltères': _t('Dumbbell lower', 'Tren inferior con mancuernas',
      'Unterkörper Kurzhanteln', 'Parte bassa manubri'),
  // Préfixes de titres de packs (motif « … N jours »)
  'Express 30 min ·': _t('Express 30 min ·', 'Exprés 30 min ·',
      'Express 30 Min. ·', 'Express 30 min ·'),
  'Long 1 h 30 ·': _t(
      'Long 1 h 30 ·', 'Largo 1 h 30 ·', 'Lang 1 Std. 30 ·', 'Lungo 1 h 30 ·'),
  'Maison sans matériel ·': _t('Home, no equipment ·', 'Casa sin material ·',
      'Zuhause ohne Geräte ·', 'Casa senza attrezzi ·'),
  'Maison express 30 min ·': _t('Home express 30 min ·', 'Casa exprés 30 min ·',
      'Zuhause Express 30 Min. ·', 'Casa express 30 min ·'),
  'Maison haltères ·': _t('Home dumbbells ·', 'Casa con mancuernas ·',
      'Zuhause Kurzhanteln ·', 'Casa manubri ·'),
  'PPL maison haltères ·': _t(
      'Home dumbbell PPL ·',
      'PPL en casa con mancuernas ·',
      'PPL zuhause Kurzhanteln ·',
      'PPL casa manubri ·'),
  'Débutant salle ·': _t('Gym beginner ·', 'Principiante gimnasio ·',
      'Studio-Anfänger ·', 'Principiante palestra ·'),
  'Arnold split':
      _t('Arnold split', 'Arnold split', 'Arnold Split', 'Arnold split'),
  'Torse / Bras':
      _t('Torso / Arms', 'Torso / Brazos', 'Torso / Arme', 'Torso / Braccia'),
  // Descriptions des 16 packs
  'Push / Pull / Legs une fois par semaine.': _t(
      'Push / Pull / Legs once a week.',
      'Push / Pull / Legs una vez por semana.',
      'Push / Pull / Legs einmal pro Woche.',
      'Push / Pull / Legs una volta a settimana.'),
  'Push / Pull / Legs deux fois par semaine.': _t(
      'Push / Pull / Legs twice a week.',
      'Push / Pull / Legs dos veces por semana.',
      'Push / Pull / Legs zweimal pro Woche.',
      'Push / Pull / Legs due volte a settimana.'),
  'Haut et bas du corps, deux fois chacun.': _t(
      'Upper and lower body, twice each.',
      'Tren superior e inferior, dos veces cada uno.',
      'Ober- und Unterkörper, je zweimal.',
      'Parte alta e bassa, due volte ciascuna.'),
  'Corps entier trois fois, séances de 45 min.': _t(
      'Full body three times, 45 min workouts.',
      'Cuerpo entero tres veces, sesiones de 45 min.',
      'Ganzkörper dreimal, 45 Min. pro Training.',
      'Corpo intero tre volte, allenamenti da 45 min.'),
  'Deux grosses séances corps entier par semaine.': _t(
      'Two big full-body workouts a week.',
      'Dos sesiones grandes de cuerpo entero por semana.',
      'Zwei große Ganzkörper-Trainings pro Woche.',
      'Due grandi allenamenti full body a settimana.'),
  'Pecs/triceps, dos/biceps, jambes, épaules/bras.': _t(
      'Chest/triceps, back/biceps, legs, shoulders/arms.',
      'Pectorales/tríceps, espalda/bíceps, piernas, hombros/brazos.',
      'Brust/Trizeps, Rücken/Bizeps, Beine, Schultern/Arme.',
      'Petto/tricipiti, schiena/bicipiti, gambe, spalle/braccia.'),
  'Un groupe musculaire par jour, cinq jours.': _t(
      'One muscle group a day, five days.',
      'Un grupo muscular por día, cinco días.',
      'Eine Muskelgruppe pro Tag, fünf Tage.',
      'Un gruppo muscolare al giorno, cinque giorni.'),
  'Torse / bras / jambes, deux fois par semaine.': _t(
      'Torso / arms / legs, twice a week.',
      'Torso / brazos / piernas, dos veces por semana.',
      'Torso / Arme / Beine, zweimal pro Woche.',
      'Torso / braccia / gambe, due volte a settimana.'),
  'Torse et bras alternés avec les jambes.': _t(
      'Torso and arms alternating with legs.',
      'Torso y brazos alternados con piernas.',
      'Torso und Arme im Wechsel mit Beinen.',
      'Torso e braccia alternati con le gambe.'),
  'Séances courtes de 30 min, quatre fois par semaine.': _t(
      'Short 30 min workouts, four times a week.',
      'Sesiones cortas de 30 min, cuatro veces por semana.',
      'Kurze 30-Min.-Trainings, viermal pro Woche.',
      'Allenamenti brevi da 30 min, quattro volte a settimana.'),
  'Gros volume, séances longues de 1 h 30.': _t(
      'High volume, long 1 h 30 workouts.',
      'Gran volumen, sesiones largas de 1 h 30.',
      'Viel Volumen, lange Trainings von 1 Std. 30.',
      'Alto volume, allenamenti lunghi da 1 h 30.'),
  'Poids du corps, aucun matériel.': _t(
      'Bodyweight, no equipment.',
      'Peso corporal, sin material.',
      'Körpergewicht, keine Geräte.',
      'Corpo libero, nessun attrezzo.'),
  'Haut/bas à la maison en 30 min.': _t(
      'Upper/lower at home in 30 min.',
      'Tren superior/inferior en casa en 30 min.',
      'Ober-/Unterkörper zuhause in 30 Min.',
      'Parte alta/bassa a casa in 30 min.'),
  'Une paire d’haltères suffit.': _t(
      'One pair of dumbbells is enough.',
      'Un par de mancuernas basta.',
      'Ein Paar Kurzhanteln reicht.',
      'Basta un paio di manubri.'),
  'Push/pull/legs à la maison avec haltères.': _t(
      'Push/pull/legs at home with dumbbells.',
      'Push/pull/legs en casa con mancuernas.',
      'Push/Pull/Legs zuhause mit Kurzhanteln.',
      'Push/pull/legs a casa con manubri.'),
  'Machines guidées pour démarrer en salle.': _t(
      'Guided machines to get started at the gym.',
      'Máquinas guiadas para empezar en el gimnasio.',
      'Geführte Maschinen für den Start im Studio.',
      'Macchine guidate per iniziare in palestra.'),
  // Jours longs minuscules (dialogue adoption)
  'lundi': _t('Monday', 'lunes', 'Montag', 'lunedì'),
  'mardi': _t('Tuesday', 'martes', 'Dienstag', 'martedì'),
  'mercredi': _t('Wednesday', 'miércoles', 'Mittwoch', 'mercoledì'),
  'jeudi': _t('Thursday', 'jueves', 'Donnerstag', 'giovedì'),
  'vendredi': _t('Friday', 'viernes', 'Freitag', 'venerdì'),
  'samedi': _t('Saturday', 'sábado', 'Samstag', 'sabato'),
  'dimanche': _t('Sunday', 'domingo', 'Sonntag', 'domenica'),
  // Mois courts (accueil)
  'JANV': _t('JAN', 'ENE', 'JAN', 'GEN'),
  'FÉVR': _t('FEB', 'FEB', 'FEB', 'FEB'),
  'MARS.': _t('MAR', 'MAR', 'MÄR', 'MAR'),
  'MAI.': _t('MAY', 'MAY', 'MAI', 'MAG'),
  'JUIN.': _t('JUN', 'JUN', 'JUN', 'GIU'),
  'AOÛT.': _t('AUG', 'AGO', 'AUG', 'AGO'),
  'AVR': _t('APR', 'ABR', 'APR', 'APR'),
  'JUIL': _t('JUL', 'JUL', 'JUL', 'LUG'),
  'SEPT': _t('SEP', 'SEP', 'SEP', 'SET'),
  'OCT': _t('OCT', 'OCT', 'OKT', 'OTT'),
  'NOV': _t('NOV', 'NOV', 'NOV', 'NOV'),
  'DÉC': _t('DEC', 'DIC', 'DEZ', 'DIC'),

  'Tout': _t('All', 'Todo', 'Alle', 'Tutto'),
  'É': _t('W', 'C', 'A', 'R'),
  '/ jambe': _t('/ leg', '/ pierna', '/ Bein', '/ gamba'),
  '2 j': _t('2 d', '2 días', '2 Tage', '2 gg'),
  '3 j': _t('3 d', '3 días', '3 Tage', '3 gg'),
  '4 j': _t('4 d', '4 días', '4 Tage', '4 gg'),
  '5 j': _t('5 d', '5 días', '5 Tage', '5 gg'),
  '6 j': _t('6 d', '6 días', '6 Tage', '6 gg'),

  // Import / export JSON (release 0.1.0)
  'MES PROGRAMMES (JSON)': _t('MY PROGRAMS (JSON)', 'MIS PROGRAMAS (JSON)',
      'MEINE PROGRAMME (JSON)', 'I MIEI PROGRAMMI (JSON)'),
  'Exporter mes programmes': _t('Export my programs', 'Exportar mis programas',
      'Meine Programme exportieren', 'Esporta i miei programmi'),
  'Fichier .json partageable : séances, exercices, séries, charges, jours.': _t(
      'Shareable .json file: workouts, exercises, sets, weights, days.',
      'Archivo .json compartible: sesiones, ejercicios, series, cargas, días.',
      'Teilbare .json-Datei: Trainings, Übungen, Sätze, Gewichte, Tage.',
      'File .json condivisibile: allenamenti, esercizi, serie, carichi, giorni.'),
  'Importer un programme': _t('Import a program', 'Importar un programa',
      'Programm importieren', 'Importa un programma'),
  'Backup de l’ancienne app (v2) ou export MuscuApp .json. Aperçu avant confirmation.': _t(
      'Old app backup (v2) or MuscuApp .json export. Preview before confirming.',
      'Copia de la app antigua (v2) o exportación MuscuApp .json. Vista previa antes de confirmar.',
      'Backup der alten App (v2) oder MuscuApp-.json-Export. Vorschau vor der Bestätigung.',
      'Backup della vecchia app (v2) o export MuscuApp .json. Anteprima prima della conferma.'),
  'Import impossible': _t('Import failed', 'Importación imposible',
      'Import nicht möglich', 'Importazione non riuscita'),
  'COMPRIS': _t('GOT IT', 'ENTENDIDO', 'VERSTANDEN', 'CAPITO'),
  'Importer ce programme ?': _t(
      'Import this program?',
      '¿Importar este programa?',
      'Dieses Programm importieren?',
      'Importare questo programma?'),
  'Remplacer écrase ton programme actuel. Ajouter le conserve et met les séances importées en plus.': _t(
      'Replace overwrites your current program. Add keeps it and puts the imported workouts on top.',
      'Reemplazar sobrescribe tu programa actual. Añadir lo conserva y agrega las sesiones importadas.',
      'Ersetzen überschreibt dein aktuelles Programm. Hinzufügen behält es und ergänzt die importierten Trainings.',
      'Sostituisci sovrascrive il programma attuale. Aggiungi lo conserva e aggiunge gli allenamenti importati.'),
  'AJOUTER': _t('ADD', 'AÑADIR', 'HINZUFÜGEN', 'AGGIUNGI'),
  'REMPLACER': _t('REPLACE', 'REEMPLAZAR', 'ERSETZEN', 'SOSTITUISCI'),
};
