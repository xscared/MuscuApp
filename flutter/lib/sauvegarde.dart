part of 'main.dart';

/// Import / export JSON des programmes (Arsene, 2026-12-18).
///
/// Formats acceptés en import :
/// 1. Backup de l'ancienne app Kotlin, `version: 2` — exactement le
///    fichier qu'Arsene a fourni (`workouts[].title`,
///    `exercises[].name/detailedSets[]`, `preferredWorkoutNamesByDay`,
///    `weightUnit` KG ou LB converti en kg).
/// 2. Export de cette app (`muscuappFormat: 1`) : même squelette que
///    le v2 (donc relisible par l'ancien format) + slug du catalogue
///    par exercice pour un aller-retour sans perte.
/// 3. `programme_perso.json` local (`seances[].titre/exercices[].slug`).
///
/// L'export ne contient que les données de l'utilisateur, générées
/// sur l'appareil : aucun poids personnel n'est versionné ni embarqué
/// dans l'APK de release.
class ResultatImport {
  ResultatImport(this.seances, this.jours, this.source, this.avertissements);
  final List<Seance> seances;

  /// Jour ISO (1=lundi) -> titre de séance préférée.
  final Map<int, String> jours;

  /// Libellé humain de la source détectée.
  final String source;
  final List<String> avertissements;
}

String _normaliser(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[àâä]'), 'a')
    .replaceAll(RegExp(r'[éèêë]'), 'e')
    .replaceAll(RegExp(r'[îï]'), 'i')
    .replaceAll(RegExp(r'[ôö]'), 'o')
    .replaceAll(RegExp(r'[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll(RegExp(r'\s+'), ' ');

/// Noms de l'ancien backup (et variantes) -> slug du catalogue 45.
const _aliasExercices = <String, String>{
  'developpe assis': 'seated-chest-press',
  'developpe assis machine': 'seated-chest-press',
  'dips assis machine': 'seated-dip-machine',
  'tirage horizontale': 'seated-cable-row',
  'tirage horizontal': 'seated-cable-row',
  'tirage horizontal poulie': 'seated-cable-row',
  'developpe militaire machine': 'shoulder-press-machine',
  'extensions triceps au dessus de la tete': 'overhead-triceps-extension',
  'extension triceps au-dessus de la tete': 'overhead-triceps-extension',
  'curl poulie barre': 'cable-curl',
  'squat': 'barbell-squat',
  'squat barre': 'barbell-squat',
  'presse a cuisse': 'leg-press',
  'presse a cuisses': 'leg-press',
  'trapezes': 'shrug',
  'deltoides anterieurs': 'front-raise',
  'curl hammer poulie': 'cable-hammer-curl',
  'pec fly': 'pec-fly',
  'developpe incline': 'incline-bench-press',
  'tirage vertical': 'lat-pulldown',
  'crunch poulie haute': 'cable-crunch',
  'elevations laterales': 'lateral-raise',
};

ExerciceDef? _resoudreExercice(String? slug, String? nom) {
  if (slug != null) {
    for (final e in catalogue) {
      if (e.slug == slug) return e;
    }
  }
  if (nom == null) return null;
  final n = _normaliser(nom);
  final alias = _aliasExercices[n];
  if (alias != null) return parSlug(alias);
  for (final e in catalogue) {
    if (_normaliser(e.nom) == n) return e;
  }
  return null;
}

List<Serie> _seriesDepuisDetailedSets(List<dynamic> brut, double facteurKg) {
  final tries = [...brut]..sort((a, b) => (((a as Map)['order'] as num?) ?? 0)
      .compareTo(((b as Map)['order'] as num?) ?? 0));
  return [
    for (final x in tries.cast<Map<String, dynamic>>())
      Serie(
        reps: ((x['reps'] as num?) ?? 10).toInt(),
        poids: (((x['weight'] as num?) ?? 0) * facteurKg).toDouble(),
        echauffement: x['isWarmup'] == true,
      )..faite = x['isCompleted'] == true,
  ];
}

/// Analyse un JSON de sauvegarde. Lève [FormatException] avec un
/// message clair (français) si le fichier n'est pas exploitable.
ResultatImport analyserSauvegarde(String contenu) {
  Object? decode;
  try {
    decode = jsonDecode(contenu);
  } catch (_) {
    throw const FormatException(
        'Ce fichier n’est pas du JSON valide. Choisis un export '
        'MuscuApp (.json).');
  }
  if (decode is! Map<String, dynamic>) {
    throw const FormatException(
        'Format inconnu : la racine du JSON doit être un objet.');
  }
  final data = decode;
  final avertissements = <String>[];

  // Format 3 : programme_perso.json local.
  if (data['seances'] is List) {
    final seances = <Seance>[];
    for (final s in (data['seances'] as List).cast<Map<String, dynamic>>()) {
      final exercices = <ExerciceSeance>[];
      for (final e in (s['exercices'] as List? ?? const [])
          .cast<Map<String, dynamic>>()) {
        final def =
            _resoudreExercice(e['slug'] as String?, e['nom'] as String?);
        if (def == null) {
          avertissements
              .add('Exercice inconnu ignoré : ${e['nom'] ?? e['slug']}');
          continue;
        }
        exercices.add(ExerciceSeance(def, series: [
          for (final x in (e['series'] as List? ?? const [])
              .cast<Map<String, dynamic>>())
            Serie(
              reps: ((x['reps'] as num?) ?? 10).toInt(),
              poids: ((x['poids'] as num?) ?? 0).toDouble(),
              echauffement: x['echauffement'] == true,
            ),
        ]));
      }
      if (exercices.isNotEmpty) {
        seances.add(Seance(
            s['titre'] as String? ?? 'Séance', DateTime.now(), exercices));
      }
    }
    if (seances.isEmpty) {
      throw const FormatException('Aucune séance exploitable dans ce fichier.');
    }
    final jours = <int, String>{
      for (final e in ((data['joursPreferes'] as Map?) ?? const {}).entries)
        if (int.tryParse('${e.key}') != null)
          int.parse('${e.key}'): '${e.value}',
    };
    return ResultatImport(
        seances, jours, 'programme_perso.json', avertissements);
  }

  // Formats 1 et 2 : workouts[] (backup Kotlin v2 / export MuscuApp).
  final workouts = data['workouts'];
  if (workouts is! List || workouts.isEmpty) {
    throw const FormatException(
        'Aucune séance trouvée : ce JSON ne ressemble ni à un backup '
        'MuscuApp v2, ni à un export de cette app.');
  }
  final unite = '${data['weightUnit'] ?? 'KG'}'.toUpperCase();
  final facteurKg = unite == 'LB' || unite == 'LBS' ? 0.45359237 : 1.0;
  if (facteurKg != 1.0) {
    avertissements.add('Charges converties de livres (lb) en kilos.');
  }
  final seances = <Seance>[];
  for (final w in workouts.cast<Map<String, dynamic>>()) {
    final titre = (w['title'] as String?)?.trim();
    final exercices = <ExerciceSeance>[];
    final bruts = [...(w['exercises'] as List? ?? const [])]..sort((a, b) =>
        (((a as Map)['order'] as num?) ?? 0)
            .compareTo(((b as Map)['order'] as num?) ?? 0));
    for (final e in bruts.cast<Map<String, dynamic>>()) {
      final def = _resoudreExercice(e['slug'] as String?, e['name'] as String?);
      if (def == null) {
        avertissements
            .add('Exercice inconnu ignoré : ${e['name'] ?? e['slug'] ?? '?'}');
        continue;
      }
      var series = _seriesDepuisDetailedSets(
          (e['detailedSets'] as List?) ?? const [], facteurKg);
      if (series.isEmpty) {
        // Ancien format sans détail : setsCount × repsCount @ weight.
        final n = ((e['setsCount'] as num?) ?? 3).toInt();
        series = [
          for (var i = 0; i < n; i++)
            Serie(
              reps: ((e['repsCount'] as num?) ?? 10).toInt(),
              poids: (((e['weight'] as num?) ?? 0) * facteurKg).toDouble(),
            ),
        ];
      }
      exercices.add(ExerciceSeance(def, series: series)
        ..favori = e['isFavorite'] == true);
    }
    if (exercices.isEmpty) {
      avertissements
          .add('Séance sans exercice connu ignorée : ${titre ?? '?'}');
      continue;
    }
    final dateMs = (w['date'] as num?)?.toInt();
    seances.add(Seance(
      (titre == null || titre.isEmpty) ? 'Séance importée' : titre,
      dateMs != null
          ? DateTime.fromMillisecondsSinceEpoch(dateMs)
          : DateTime.now(),
      exercices,
      dureeMin: ((w['dureeMin'] as num?) ?? 55).toInt(),
    ));
  }
  if (seances.isEmpty) {
    throw const FormatException(
        'Aucune séance exploitable : aucun exercice reconnu dans ce fichier.');
  }
  final jours = <int, String>{
    for (final e
        in ((data['preferredWorkoutNamesByDay'] as Map?) ?? const {}).entries)
      if (int.tryParse('${e.key}') != null &&
          seances.any((s) => s.titre == '${e.value}'))
        int.parse('${e.key}'): '${e.value}',
  };
  final source = data['muscuappFormat'] != null
      ? 'Export MuscuApp (format ${data['muscuappFormat']})'
      : 'Backup MuscuApp v${data['version'] ?? '?'} (ancienne app)';
  return ResultatImport(seances, jours, source, avertissements);
}

/// Export JSON de toutes les séances + jours préférés.
/// Squelette compatible backup v2 + `muscuappFormat: 1` et slugs.
String exporterSauvegarde(List<Seance> seances, Map<int, String> jours) {
  final data = <String, dynamic>{
    'app': 'MuscuApp',
    'muscuappFormat': 1,
    'version': 2,
    'weightUnit': 'KG',
    'exportedAt': DateTime.now().toIso8601String(),
    'preferredWorkoutNamesByDay': {
      for (final e in jours.entries) '${e.key}': e.value,
    },
    'preferredWorkoutIdsByDay': <String, dynamic>{},
    'exercises': <dynamic>[],
    'sessions': <dynamic>[],
    'sets': <dynamic>[],
    'templates': <dynamic>[],
    'templateExercises': <dynamic>[],
    'templatesLegacy': <dynamic>[],
    'workouts': [
      for (final s in seances)
        {
          'title': s.titre,
          'date': s.date.millisecondsSinceEpoch,
          'dureeMin': s.dureeMin,
          'isLive': false,
          'exercises': [
            for (var i = 0; i < s.exercices.length; i++)
              {
                'slug': s.exercices[i].def.slug,
                'name': s.exercices[i].def.nom,
                'category': s.exercices[i].def.categorie,
                'exerciseDefinitionId': 'exercise:${s.exercices[i].def.slug}',
                'isFavorite': s.exercices[i].favori,
                'order': i,
                'setsCount':
                    s.exercices[i].series.where((x) => !x.echauffement).length,
                'repsCount': s.exercices[i].series
                    .where((x) => !x.echauffement)
                    .firstOrNull
                    ?.reps,
                'weight': s.exercices[i].series
                    .where((x) => !x.echauffement)
                    .firstOrNull
                    ?.poids,
                'detailedSets': [
                  for (var j = 0; j < s.exercices[i].series.length; j++)
                    {
                      'order': s.exercices[i].series[j].echauffement ? -1 : j,
                      'reps': s.exercices[i].series[j].reps,
                      'weight': s.exercices[i].series[j].poids,
                      'isWarmup': s.exercices[i].series[j].echauffement,
                      'isCompleted': s.exercices[i].series[j].faite,
                    },
                ],
              },
          ],
        },
    ],
  };
  return const JsonEncoder.withIndent('  ').convert(data);
}
