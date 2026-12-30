// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'Inicio';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSearch => 'Buscar';

  @override
  String get topBarSettings => 'Ajustes';

  @override
  String get topBarMenuStats => 'Estadísticas';

  @override
  String get topBarMore => 'Más opciones';

  @override
  String get topBarRescanStarted => 'Revisando tus carpetas de música…';

  @override
  String get back => 'Atrás';

  @override
  String get close => 'Cerrar';

  @override
  String get moreOptions => 'Más opciones';

  @override
  String get pageSettings => 'Ajustes';

  @override
  String get pageStats => 'Tus estadísticas';

  @override
  String get unknownArtist => 'Artista desconocido';

  @override
  String get unknownAlbum => 'Álbum desconocido';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Sin canciones',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount con voz',
      zero: 'sin voz',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'Tranquilo';

  @override
  String get mixMoodEnergetic => 'Enérgico';

  @override
  String get mixOnHome => 'En Inicio';

  @override
  String aiTagSure(String styles) {
    return 'Suena a: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'Quizá $styles';
  }

  @override
  String get aiTagUnsure => 'Estilo: no está claro';

  @override
  String aiTagFixedByYou(String styles) {
    return 'Suena a: $styles. Corregido por ti';
  }

  @override
  String songMoreFor(String title) {
    return 'Más para $title';
  }

  @override
  String get songNowPlaying => 'Sonando ahora';

  @override
  String get miniPlayerOpen => 'Abrir Sonando ahora';

  @override
  String get play => 'Reproducir';

  @override
  String get pause => 'Pausar';

  @override
  String get next => 'Siguiente';

  @override
  String get previous => 'Anterior';

  @override
  String get undoFailed => 'No se pudo deshacer.';

  @override
  String get undoTryAgain => 'Reintentar';

  @override
  String get saveFailed => 'No se pudo guardar. No se cambió nada.';

  @override
  String get soundSaveFailed =>
      'No se pudo guardar. Es posible que Suzu olvide este cambio al cerrarse.';

  @override
  String get undo => 'Deshacer';

  @override
  String get loading => 'Cargando';

  @override
  String get sheetDragHandle => 'Arrastra para cerrar';

  @override
  String get libraryTabSongs => 'Canciones';

  @override
  String get libraryTabAlbums => 'Álbumes';

  @override
  String get libraryTabArtists => 'Artistas';

  @override
  String get libraryTabFolders => 'Carpetas';

  @override
  String get libraryTabStyles => 'Estilos';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown de $total canciones',
      one: '$shown de 1 canción',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'Orden: $choice. Cambiar';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'Ordenar canciones';

  @override
  String get librarySortTitle => 'Título';

  @override
  String get librarySortTitleHint => 'El nombre de la canción';

  @override
  String get librarySortArtist => 'Artista';

  @override
  String get librarySortArtistHint => 'Las canciones sin artista van al final';

  @override
  String get librarySortAlbum => 'Álbum';

  @override
  String get librarySortAlbumHint => 'Las canciones sin álbum van al final';

  @override
  String get librarySortDateAdded => 'Fecha de adición';

  @override
  String get librarySortDateAddedHint => 'Cuándo llegó el archivo al teléfono';

  @override
  String get librarySortYear => 'Año de publicación';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total canciones tienen',
      one: '1 canción tiene',
    );
    return '$withYear de $_temp0 año en las etiquetas. El resto va al final.';
  }

  @override
  String get librarySortLength => 'Duración';

  @override
  String get librarySortLengthHint => 'Cuánto dura cada canción';

  @override
  String get librarySortOrder => 'Orden';

  @override
  String get librarySortAToZ => 'De la A a la Z';

  @override
  String get librarySortZToA => 'De la Z a la A';

  @override
  String get librarySortOldestFirst => 'Más antiguas primero';

  @override
  String get librarySortNewestFirst => 'Más recientes primero';

  @override
  String get librarySortShortestFirst => 'Más cortas primero';

  @override
  String get librarySortLongestFirst => 'Más largas primero';

  @override
  String get libraryDone => 'Listo';

  @override
  String get libraryNoYear => 'Sin año';

  @override
  String get libraryFilter => 'Filtrar';

  @override
  String libraryFilterOn(int count) {
    return 'Filtrar, $count activos';
  }

  @override
  String libraryFilterRemove(String name) {
    return 'Quitar el filtro $name';
  }

  @override
  String get libraryFilterClearAll => 'Borrar todo';

  @override
  String get libraryFiltersCleared => 'Filtros borrados';

  @override
  String get libraryFilterEmptyTitle => 'Ninguna canción coincide con estos filtros';

  @override
  String get libraryFilterEmptyText => 'Quita un filtro de arriba o bórralos todos.';

  @override
  String get libraryFilterClearFilters => 'Borrar filtros';

  @override
  String get libraryFilterSheetTitle => 'Filtrar canciones';

  @override
  String get libraryFilterSheetSubtitle =>
      'Dentro de un grupo, las canciones pueden coincidir con cualquiera de tus opciones. Entre grupos, deben coincidir con todos.';

  @override
  String get libraryFilterAnalysingNote =>
      'Solo las canciones ya analizadas tienen estilo, ánimo, tempo y otras etiquetas. Las demás se suman cuando termine el análisis.';

  @override
  String get libraryFilterName => 'Nombre';

  @override
  String get libraryFilterNameHint => 'Título o artista';

  @override
  String get libraryFilterNameLabel => 'El título o el artista contiene';

  @override
  String libraryFilterNameChip(String name) {
    return '“$name”';
  }

  @override
  String get libraryFilterAnyTime => 'En cualquier momento';

  @override
  String get libraryFilterThisYear => 'Este año';

  @override
  String get libraryFilterLastYear => 'El año pasado';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year y anteriores';
  }

  @override
  String get libraryFilterAddedThisYear => 'Añadidas este año';

  @override
  String get libraryFilterAddedLastYear => 'Añadidas el año pasado';

  @override
  String libraryFilterAddedYear(String year) {
    return 'Añadidas en $year';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return 'Añadidas en $year y antes';
  }

  @override
  String get libraryFilterRating => 'Valoración';

  @override
  String get libraryFilterRatingGroup => 'Valoración mínima';

  @override
  String get libraryFilterRatingAny => 'Cualquier valoración';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars estrellas o más',
      one: '1 estrella o más',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 estrellas';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'ninguna canción',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone =>
      'Aquí aún no hay canciones valoradas. Pon estrellas a una canción en Información de la canción.';

  @override
  String get libraryFilterStyle => 'Estilo';

  @override
  String get libraryFilterFindStyle => 'Buscar un estilo';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return 'Se muestran los $shown estilos más grandes de $total. Escribe para encontrar el resto.';
  }

  @override
  String get libraryFilterKeepTyping => 'Sigue escribiendo para ver más.';

  @override
  String libraryFilterNoStyle(String query) {
    return 'Ningún estilo tiene “$query” en su nombre.';
  }

  @override
  String get libraryFilterLanguage => 'Idioma cantado';

  @override
  String get libraryFilterVoice => 'Voz';

  @override
  String get libraryFilterVocals => 'Con voz';

  @override
  String get libraryFilterInstrumental => 'Instrumental';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'Relajado',
      'happy': 'Alegre',
      'sad': 'Triste',
      'aggressive': 'Agresivo',
      'party': 'Fiesta',
      'other': 'Acústico',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'relajado',
      'happy': 'alegre',
      'sad': 'triste',
      'aggressive': 'agresivo',
      'party': 'fiesta',
      'other': 'acústico',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'Ánimo';

  @override
  String get libraryFilterTempo => 'Tempo';

  @override
  String get libraryTempoAny => 'Cualquier tempo';

  @override
  String libraryTempoUnder(int bpm) {
    return 'Menos de $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM o más';
  }

  @override
  String libraryTempoRange(int low, int high) {
    return '$low–$high BPM';
  }

  @override
  String libraryTempoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get libraryTempoSlow => 'Lento';

  @override
  String get libraryTempoMedium => 'Medio';

  @override
  String get libraryTempoFast => 'Rápido';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return 'menos de $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm o más';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver las $count canciones',
      one: 'Ver la canción',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count canciones',
      one: 'Ver 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'Ninguna canción coincide';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders carpetas',
      one: '1 carpeta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(Raíz de la música)';

  @override
  String get libraryPlayNext => 'Reproducir a continuación';

  @override
  String get libraryAddToEndOfQueue => 'Añadir al final de la cola';

  @override
  String get libraryAddToPlaylist => 'Añadir a una playlist…';

  @override
  String get libraryGoToAlbum => 'Ir al álbum';

  @override
  String get libraryGoToArtist => 'Ir al artista';

  @override
  String get libraryLoadError => 'No se pudieron cargar tus canciones.';

  @override
  String get libraryTryAgain => 'Reintentar';

  @override
  String get stylesAnalysingText =>
      'Los números cuentan las canciones analizadas hasta ahora. Crecen a medida que avanza el análisis.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done de $total canciones listas. Los números cuentan las analizadas hasta ahora.',
      zero: 'Los números cuentan las canciones analizadas hasta ahora.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'El análisis no está en marcha, así que los números solo cuentan estas canciones. Inícialo en Ajustes › Funciones de IA.';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones por ahora',
      one: '1 canción por ahora',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'Fijados';

  @override
  String get stylesPickLabels => 'Elegir etiquetas';

  @override
  String get stylesNothingPinned =>
      'No hay nada fijado. Toca Elegir etiquetas para escoger los estilos que te interesan.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'Idioma cantado';

  @override
  String get stylesMoreStyles => 'Más estilos';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estilos',
      one: '1 estilo',
    );
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'Ver los $count estilos, por grupo';
  }

  @override
  String get stylesShowFewer => 'Ver menos';

  @override
  String get stylesLanguagesSung => 'Idiomas cantados';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count idiomas',
      one: '1 idioma',
    );
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'Ocultos por ti';

  @override
  String get stylesShowAgain => 'Volver a mostrar';

  @override
  String stylesShowsAgain(String label) {
    return '$label vuelve a aparecer en Estilos';
  }

  @override
  String get stylesBeforeTitle => 'Los estilos aparecen tras el análisis';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '0 de $total canciones',
      one: '0 de 1 canción',
    );
    return 'La app escucha cada canción una vez, en tu teléfono, y la clasifica en estilos como J-pop o Ambient. Aún no ha empezado: $_temp0 por ahora.';
  }

  @override
  String get stylesBeforeStartedText =>
      'La app escucha cada canción una vez, en tu teléfono, y la clasifica en estilos como J-pop o Ambient. Los primeros aparecerán aquí pronto.';

  @override
  String get stylesBeforeCheck =>
      'Canciones, álbumes, artistas y carpetas funcionan con normalidad.';

  @override
  String get stylesMoveUp => 'Subir';

  @override
  String get stylesMoveDown => 'Bajar';

  @override
  String stylesDragHandle(String label) {
    return 'Reordenar $label';
  }

  @override
  String get stylesPickerSubtitle =>
      'Las etiquetas fijadas aparecen primero en la pestaña Estilos. Solo se listan las etiquetas que tienen tus canciones.';

  @override
  String get stylesPickerSearch => 'Escribe un estilo o idioma, como K-pop';

  @override
  String get stylesPickerFieldLabel => 'Buscar estilos e idiomas';

  @override
  String get stylesPickerMostSongs => 'Más canciones';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas',
      one: '1 etiqueta',
    );
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'Aún no hay canciones con esta etiqueta';

  @override
  String get stylesPickerNoMatchText =>
      'Solo se listan los estilos e idiomas que tienen tus canciones.';

  @override
  String get stylesPin => 'Fijar';

  @override
  String get stylesPinToStyles => 'Fijar en Estilos';

  @override
  String get stylesUnpinFromStyles => 'Quitar de Estilos';

  @override
  String get stylesHideLabel => 'Ocultar esta etiqueta';

  @override
  String stylesHidden(String label) {
    return '$label se ocultó de Estilos';
  }

  @override
  String stylesTip(String label) {
    return '¿Hay una canción equivocada? Toca ⋮ a su lado y luego “No es $label”.';
  }

  @override
  String stylesNotLabel(String label) {
    return 'No es $label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return 'Quitada de $label';
  }

  @override
  String get stylesRemovedByYou => 'Quitadas por ti';

  @override
  String stylesYouSaidNot(String label) {
    return 'Dijiste: no es $label';
  }

  @override
  String get stylesPutBack => 'Devolver';

  @override
  String stylesPutBackIn(String label) {
    return 'Devolver a $label';
  }

  @override
  String get stylesChangesStay => 'Tus cambios se conservan. Un nuevo análisis nunca los deshace.';

  @override
  String get stylesNotStartedTitle => 'Analizando…';

  @override
  String get stylesNotStartedText =>
      'Las canciones aparecen aquí cuando la app las haya escuchado.';

  @override
  String get stylesEmptyText => 'Las quitaste todas. Puedes devolver cualquiera abajo.';

  @override
  String get stylesSortTitle => 'Ordenar estilos';

  @override
  String get stylesSortSubtitle => 'Para Más estilos en la pestaña Estilos';

  @override
  String get stylesSortMost => 'Más canciones';

  @override
  String get stylesSortMostHint => 'Los estilos más grandes primero';

  @override
  String get stylesSortFewest => 'Menos canciones';

  @override
  String get stylesSortFewestHint => 'Los estilos más pequeños primero';

  @override
  String get stylesSortAToZ => 'De la A a la Z';

  @override
  String get stylesSortAToZHint => 'Por nombre';

  @override
  String get stylesSortFamily => 'Por familia de estilos';

  @override
  String get stylesSortFamilyHint => 'Agrupados, como Pop o Clásica';

  @override
  String stylesSortButtonLabel(String order) {
    return 'Ordenar estilos: $order. Cambiar';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'Ver los $count estilos';
  }

  @override
  String get stylesHoldToHide => 'Mantén pulsado un idioma para ocultarlo.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se ocultó “$label”. Sus $count canciones se quedan.',
      one: 'Se ocultó “$label”. Su canción se queda.',
      zero: 'Se ocultó “$label”.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'No hay canciones aquí';

  @override
  String get stylesEmptyYet => 'Aún no hay canciones aquí';

  @override
  String get mixesAllTitle => 'Todas las mezclas por sonido';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Tus $_temp0, agrupadas en tu teléfono según cómo suenan. Cada canción está en una mezcla.';
  }

  @override
  String get mixesOnHomeNow => 'Ahora en Inicio';

  @override
  String get mixesMore => 'Más mezclas';

  @override
  String get mixesHiddenFromHome => 'Ocultas de Inicio';

  @override
  String get mixesShowOnHome => 'Volver a mostrar en Inicio';

  @override
  String mixesShowOnHomeLabel(String title) {
    return 'Volver a mostrar $title en Inicio';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '“$title” puede volver a aparecer en Inicio';
  }

  @override
  String get mixesFootnote =>
      'Inicio las cambia según lo último que escuchaste y la hora del día. A altas horas de la noche salen primero las más tranquilas.';

  @override
  String mixesNamesTitle(String names) {
    return '$names y más';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names y más';
  }

  @override
  String mixesFullTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String mixMoodWithStyle(String mood, String style) {
    return '$style $mood';
  }

  @override
  String mixesGuessStyles(String styles) {
    return 'Suena a $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'Sobre todo en $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'Suena a $styles · sobre todo en $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount con voz',
      zero: 'sin voz',
    );
    return '$_temp0 · $_temp1 · elegidas por su sonido';
  }

  @override
  String get mixesSoundsLike => 'Suena a';

  @override
  String get mixesPlay => 'Reproducir';

  @override
  String get mixesPlayNext => 'Reproducir a continuación';

  @override
  String get mixesAddToEnd => 'Añadir al final de la cola';

  @override
  String get mixesAddedToEnd => 'Añadida al final de la cola';

  @override
  String get mixesSongIsPlaying => 'Esta canción está sonando ahora';

  @override
  String get mixesEmptyTitle => 'Aún no hay mezclas por sonido';

  @override
  String get mixesEmptyMessage =>
      'Las mezclas por sonido aparecen aquí cuando se analicen tus canciones.';

  @override
  String get mixesLoadError => 'No se pudieron cargar las mezclas por sonido';

  @override
  String get mixesTryAgain => 'Reintentar';

  @override
  String get mixesOneTitle => 'Mezcla por sonido';

  @override
  String get libraryScanFindingSongs => 'Buscando canciones…';

  @override
  String get libraryScanSavingChanges => 'Actualizando tu biblioteca…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones encontradas',
      one: '1 canción encontrada',
      zero: 'No se encontraron canciones',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones nuevas añadidas',
      one: '1 canción nueva añadida',
      zero: 'No se encontraron canciones nuevas',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Sin cambios. $_temp0. Revisado a las $time.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Biblioteca actualizada. Ahora hay $_temp0.';
  }

  @override
  String get libraryScanFailed => 'No se pudo revisar tu música. Inténtalo de nuevo.';

  @override
  String get libraryScanAccessLostTitle => 'Se desactivó el acceso a la música';

  @override
  String get libraryScanAccessLostMessage =>
      'Android lo desactivó, normalmente tras una actualización del sistema. Hasta que vuelva, la app no puede reproducir ni encontrar canciones.';

  @override
  String get libraryScanTurnBackOn => 'Volver a activarlo';

  @override
  String get libraryScanTryAgain => 'Reintentar';

  @override
  String get libraryScanRescan => 'Reescanear biblioteca';

  @override
  String get libraryScanRescanToApply => 'Reescanear con estas carpetas';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'Canciones directamente en $folder';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 · omitida';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'Ver las $count carpetas';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'Carpetas · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'No se encontró música';

  @override
  String get libraryScanNoFoldersMessage =>
      'Todavía no hay canciones en este teléfono. Copia música en la carpeta Music o Download y vuelve a intentarlo.';

  @override
  String get libraryScanFoldersFailed => 'No se pudieron listar tus carpetas.';

  @override
  String get libraryScanFoldersPageTitle => 'Carpetas de música';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'canciones en tu biblioteca',
      one: 'canción en tu biblioteca',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'De las $count carpetas. Desmarca una carpeta para dejar fuera sus canciones.',
      one: 'De 1 carpeta.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: 'Omitidas: $folderCount carpetas',
      one: 'Omitida: 1 carpeta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount canciones',
      one: '1 canción',
    );
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: 'Sus canciones quedan',
      one: 'Sus canciones quedan',
    );
    return '$_temp0 con $_temp1. $_temp2 fuera de la app, pero no se eliminan.';
  }

  @override
  String get libraryScanTickAll => 'Marcar todas las carpetas';

  @override
  String get libraryScanNoFolderTicked => 'Marca al menos una carpeta.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 tras reescanear con estas carpetas.';
  }

  @override
  String get libraryScanLeaveTitle => '¿Reescanear con estas carpetas?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 tras reescanear. Descartar deja tu biblioteca como está.';
  }

  @override
  String get libraryScanLeaveRescan => 'Reescanear';

  @override
  String get libraryScanLeaveDiscard => 'Descartar';

  @override
  String get musicPlacesHeader => 'Dónde buscar música';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Almacenamiento interno · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'Almacenamiento interno · no se encontraron canciones';

  @override
  String get musicPlacesNoneYet => 'Aún no se encontraron canciones';

  @override
  String musicPlacesStop(String name) {
    return 'Dejar de buscar en $name';
  }

  @override
  String get musicPlacesAdd => 'Añadir una carpeta';

  @override
  String get musicPlacesAddHint => 'Como una carpeta de una tarjeta SD';

  @override
  String musicPlacesAddBack(String name) {
    return 'Volver a añadir $name';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return 'Se busca de nuevo en $name.';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return 'Se dejó de buscar en $name. Botón Deshacer disponible.';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'Deshacer: buscar en $name otra vez';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Download no está en la lista y el selector de carpetas de Android no puede elegirla. Añádela aquí o elige otra carpeta.';

  @override
  String get musicPlacesMusicOffLine =>
      'Music no está en la lista. Añádela aquí o elige otra carpeta.';

  @override
  String get musicPlacesBothOff =>
      'Music y Download no están en la lista, y el selector de carpetas de Android no puede elegir Download. Añádelas aquí o elige otra carpeta.';

  @override
  String get musicPlacesChooseFolder => 'Elegir una carpeta';

  @override
  String get musicPlacesMusicOff =>
      'La app ya no busca en Music, así que sus canciones no aparecen. No se han eliminado.';

  @override
  String get musicPlacesNoSongs =>
      'La app no encontró canciones en los lugares donde busca. Añade la carpeta donde está tu música.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones encontradas.',
      one: '1 canción encontrada.',
      zero: 'No se encontraron canciones nuevas.',
    );
    return 'Ahora también se busca en $name. $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones encontradas ahí.',
      one: '1 canción encontrada ahí.',
      zero: 'No se encontraron canciones ahí.',
    );
    return 'Ahora también se busca en $name. $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return 'Se dejó de buscar en $name';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La app ya busca en $name y encontró $count canciones ahí.',
      one: 'La app ya busca en $name y encontró 1 canción ahí.',
      zero: 'La app ya busca en $name, pero no encontró canciones ahí.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'No se puede usar esa carpeta. Elige una carpeta del almacenamiento del teléfono o de una tarjeta SD.';

  @override
  String get musicPlacesPickAgain => 'Elegir otra';

  @override
  String get musicPlacesOtherHeader => 'Otros lugares';

  @override
  String get musicPlacesOtherAdd => 'Añadir carpeta';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Paso $step de $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Tu música, en tu teléfono';

  @override
  String get onboardingGetStarted => 'Empezar';

  @override
  String get onboardingPermissionTitle => 'Permite el acceso a la música';

  @override
  String get onboardingAllowAccess => 'Permitir acceso';

  @override
  String get onboardingDeniedTitle => 'Sin acceso a la música';

  @override
  String get onboardingOpenAppSettings => 'Abrir ajustes de la app';

  @override
  String get onboardingTryAgain => 'Reintentar';

  @override
  String get onboardingFoldersTitle => 'Elige carpetas de música';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingAnalysisTitle => 'Análisis de canciones';

  @override
  String get onboardingAnalysisQuestion => '¿Cuándo debe ejecutarse?';

  @override
  String get onboardingAnalysisStartNow => 'Empezar ahora';

  @override
  String get onboardingAnalysisStartNowHint =>
      'Funciona en segundo plano. Va más rápido mientras se carga.';

  @override
  String get onboardingAnalysisWhileCharging => 'Solo mientras se carga';

  @override
  String get onboardingAnalysisWhileChargingHint => 'Ahorra batería, pero tarda más.';

  @override
  String get onboardingAnalysisNotNow => 'Ahora no';

  @override
  String get onboardingAnalysisNotNowHint =>
      'Puedes iniciarlo más tarde en Ajustes › Funciones de IA.';

  @override
  String get onboardingAnalysisNotificationsNote =>
      'Al tocar Listo, Android pregunta si la app puede enviarte notificaciones: ahí se ve el avance del análisis.';

  @override
  String get onboardingDone => 'Listo';

  @override
  String get settingsGroupLibrary => 'Biblioteca';

  @override
  String get settingsMusicFolders => 'Carpetas de música';

  @override
  String get settingsMusicFoldersSubtitle => 'Elige qué carpetas escanear';

  @override
  String get settingsRescan => 'Reescanear biblioteca';

  @override
  String get settingsRescanRunning => 'Revisando tu música…';

  @override
  String get settingsRescanAccessLost =>
      'El acceso a la música está desactivado. Toca para activarlo de nuevo.';

  @override
  String get settingsRescanFailed => 'No se pudo revisar tu música. Toca para reintentar.';

  @override
  String get settingsDeleteWithoutAsking => 'Eliminar sin preguntar';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'Desactivado. Android pregunta antes de cada eliminación y cada Deshacer. Permite esta app en Gestión de contenido multimedia (Samsung: Administrar contenido multimedia).';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle =>
      'Desactivado. Suzu pregunta antes de cada eliminación.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'Las canciones van a la papelera del teléfono sin aviso. Deshacer las recupera igualmente.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'No se pudieron abrir los ajustes. Abre la app Ajustes y busca Gestión de contenido multimedia o Administrar contenido multimedia.';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      'Eliminar sin preguntar está activado. Las canciones eliminadas siguen yendo a la papelera del teléfono.';

  @override
  String get settingsGroupAi => 'Funciones de IA';

  @override
  String get settingsAiSwitch => 'Análisis de canciones y sugerencias';

  @override
  String get settingsAiOnSubtitle => 'Se muestran etiquetas, sugerencias y mezclas por sonido.';

  @override
  String get settingsAiOffSubtitle =>
      'Desactivado. Las etiquetas, sugerencias y mezclas por sonido están ocultas.';

  @override
  String get settingsAiOnPhone => 'El análisis se hace en tu teléfono. No se envía nada.';

  @override
  String get settingsAiOffSnack =>
      'Funciones de IA desactivadas. Las etiquetas, sugerencias y mezclas por sonido están ocultas.';

  @override
  String get settingsAiOnSnack => 'Funciones de IA activadas';

  @override
  String get settingsGroupLook => 'Apariencia';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeSystem => 'Según el sistema';

  @override
  String get settingsThemeCandy => 'Caramelo';

  @override
  String get settingsThemeSky => 'Cielo';

  @override
  String get settingsThemeCloud => 'Nube';

  @override
  String get settingsThemeFox => 'Zorro';

  @override
  String get settingsColoursFollowSong => 'Colores según la canción';

  @override
  String get settingsColoursFollowSongNote =>
      'El fondo y los botones toman sus colores de la carátula de la canción que suena.';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'Los botones y Sonando ahora toman sus colores de la carátula de la canción que suena.';

  @override
  String get settingsColoursFollowSongNoteOff =>
      'Desactivado. Los colores son los mismos para todas las canciones.';

  @override
  String get allFeaturesTitle => 'Todas las funciones';

  @override
  String get allFeaturesRowSubtitle => 'Lo que Suzu puede hacer';

  @override
  String allFeaturesIntro(int count) {
    return 'Lo que Suzu puede hacer, en $count funciones.';
  }

  @override
  String get featureGroupUnderstands => 'Entiende tu música';

  @override
  String get featureGroupSound => 'Sonido';

  @override
  String get featureGroupPlayAlong => 'Toca con la música';

  @override
  String get featureGroupLibrary => 'Tu biblioteca';

  @override
  String get featureGroupPhone => 'En todo tu teléfono';

  @override
  String get featureSongAnalysisName => 'Análisis de canciones';

  @override
  String get featureSongAnalysisLine =>
      'La IA del teléfono etiqueta el estilo, ánimo, tempo, tonalidad e idioma de cada canción.';

  @override
  String get featureSearchName => 'Buscar por sensaciones';

  @override
  String get featureSearchLine => 'Busca por ánimo, estilo, idioma, voz e instrumento.';

  @override
  String get featureSmartPlaylistsName => 'Playlists inteligentes';

  @override
  String get featureSmartPlaylistsLine =>
      'Define las reglas una vez; las canciones que encajan se suman solas.';

  @override
  String get featureSoundMixesName => 'Mezclas por sonido';

  @override
  String get featureSoundMixesLine =>
      'Inicio agrupa tu biblioteca en mezclas de canciones que suenan parecido.';

  @override
  String get featureMusicMapName => 'Mapa musical';

  @override
  String get featureMusicMapLine =>
      'Tu música como un pueblito, con un barrio para cada tipo de música.';

  @override
  String get featureMoreLikeThisName => 'Más como esta';

  @override
  String get featureMoreLikeThisLine =>
      'Canciones de tu biblioteca que suenan parecido a la actual.';

  @override
  String get featureShuffleSimilarityName => 'Aleatorio por similitud';

  @override
  String get featureShuffleSimilarityLine => 'Cada canción siguiente suena como la anterior.';

  @override
  String get featureEqualizerName => 'Ecualizador';

  @override
  String get featureEqualizerLine =>
      'Simple o Avanzado, con 8850 correcciones de auriculares incluidas.';

  @override
  String get featureLoudnessName => 'Nivelación de volumen';

  @override
  String get featureLoudnessLine =>
      'Todas las canciones suenan a un volumen parecido: Bajo, Normal o Alto.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine =>
      'Once efectos y sonidos listos para usar. Guarda tus propios sonidos.';

  @override
  String get featureSongFileLine =>
      'Un archivo nuevo con tus efectos, velocidad y tono. El original se queda igual.';

  @override
  String get featureSpeedPitchName => 'Velocidad y tono';

  @override
  String get featureSpeedPitchLine =>
      'De la mitad al doble de velocidad, y seis semitonos arriba o abajo.';

  @override
  String get featureChordsName => 'Acordes';

  @override
  String get featureChordsLine =>
      'Los acordes mientras suena la canción, para guitarra, piano, bajo y ukelele.';

  @override
  String get featureProgressionsName => 'Progresiones de acordes';

  @override
  String get featureProgressionsLine =>
      'Los acordes que se repiten, por su nombre. Salta a ellos y mira qué canciones los comparten.';

  @override
  String get featureLyricsName => 'Letras karaoke';

  @override
  String get featureLyricsLine =>
      'La letra sigue la canción línea por línea o palabra por palabra.';

  @override
  String get featureTrimName => 'Recortar canción';

  @override
  String get featureTrimLine =>
      'Quita el silencio o el ruido del principio o del final de una canción.';

  @override
  String get featureEditTagsName => 'Editar etiquetas';

  @override
  String get featureEditTagsLine => 'Título, artista, álbum, carátula, letra y más, con Deshacer.';

  @override
  String get featureStatsName => 'Tus estadísticas';

  @override
  String get featureStatsLine => 'Cuánto escuchaste, cuándo y a quién. Se cuenta en tu teléfono.';

  @override
  String get featureFavouritesName => 'Favoritos y valoraciones';

  @override
  String get featureFavouritesLine =>
      'Un corazón y de 1 a 5 estrellas. Ambos sirven como reglas de playlist.';

  @override
  String get featurePlaylistFilesName => 'Importar y exportar playlists';

  @override
  String get featurePlaylistFilesLine =>
      'Importa M3U y M3U8; exporta solo la lista o un zip con las canciones.';

  @override
  String get featureBackupName => 'Copia de seguridad';

  @override
  String get featureBackupLine =>
      'Playlists, ajustes y análisis de canciones, en la carpeta que elijas.';

  @override
  String get featureDeleteName => 'Eliminar con Deshacer';

  @override
  String get featureDeleteLine =>
      'Las canciones eliminadas van primero a la papelera del teléfono.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine =>
      'Tus playlists, mezclas por sonido, carpetas y artistas en el coche.';

  @override
  String get featureWidgetsName => 'Widgets';

  @override
  String get featureWidgetsLine =>
      'Dos widgets para la pantalla de inicio: reproducir y saltar, y Me gusta en el grande.';

  @override
  String get featureSleepTimerName => 'Temporizador de apagado';

  @override
  String get featureSleepTimerLine =>
      'Se apaga poco a poco tras unos minutos, o para al terminar la canción.';

  @override
  String get featureThemesName => 'Temas';

  @override
  String get featureThemesLine => 'Claro, Oscuro, negro AMOLED y cuatro temas pastel.';

  @override
  String get featureLanguagesName => 'Once idiomas';

  @override
  String get featureLanguagesLine => 'Elige el idioma de la app en Ajustes.';

  @override
  String get featureTourLabel => 'Lo que Suzu puede hacer';

  @override
  String get featureTourSkip => 'Omitir';

  @override
  String get featureTourNext => 'Siguiente';

  @override
  String get featureTourDone => 'Muy bien, vamos';

  @override
  String get featureTourSeeAll => 'Ver todas las funciones';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number de $count: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu entiende tus canciones';

  @override
  String get featureTourAnalysisText =>
      'La IA del teléfono escucha cada canción una vez y etiqueta su estilo, ánimo, tempo, tonalidad e idioma cantado.';

  @override
  String get featureTourMapTitle => 'Tu música como un pueblito';

  @override
  String get featureTourMapText =>
      'Cada barrio es uno de tus estilos. Visita uno, o dibuja un paseo y Suzu pone canciones por el camino.';

  @override
  String get featureTourMapCaption => 'Las canciones suenan en el orden de tu paseo';

  @override
  String get featureTourSmartTitle => 'Playlists que se actualizan solas';

  @override
  String get featureTourSmartText =>
      'Define las reglas una vez, como un ánimo y un tempo. Las canciones nuevas que encajan se suman solas.';

  @override
  String get featureTourEffectsTitle => 'Haz que cualquier canción suene a tu manera';

  @override
  String get featureTourEffectsText =>
      'EQ & FX tiene once efectos y sonidos listos para usar. Guarda tus propios sonidos, o la canción como archivo nuevo.';

  @override
  String get featureTourChordsTitle => 'Toca con los acordes';

  @override
  String get featureTourChordsText =>
      'Mira los acordes mientras suena la canción, para guitarra, piano, bajo o ukelele. Suzu nombra la progresión que se repite, y con un toque saltas a ella.';

  @override
  String get featureTourSimilarTitle => 'Más como esta';

  @override
  String get featureTourSimilarText =>
      'Escucha canciones que suenan parecido a tu favorita, o usa el aleatorio para que cada una lleve a la siguiente.';

  @override
  String featureTourSampleSong(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {
      'a': 'Faroles de papel',
      'b': 'Puerto en calma',
      'c': 'Paraguas de lata',
      'd': 'Tranvía matutino',
      'e': 'Órbita serena',
      'other': 'Jardín de cristal',
    });
    return '$_temp0';
  }

  @override
  String featureTourSampleArtist(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {'a': 'Mira Vale', 'other': 'The Low Tides'});
    return '$_temp0';
  }

  @override
  String get featureTourSampleStyle => 'Dream pop';

  @override
  String get featureTourSampleSound => 'Viaje nocturno';

  @override
  String featureTourRuleMood(String mood) {
    return 'El ánimo es $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'Tempo menor que $tempo';
  }

  @override
  String get featureTourJoinCaption => 'Las canciones nuevas que encajan se suman solas';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return 'Más como $title';
  }

  @override
  String get featureTourShuffleCaption =>
      'Aleatorio por similitud: cada canción siguiente suena como la anterior';

  @override
  String get settingsGroupAbout => 'Acerca de';

  @override
  String get settingsAbout => 'Acerca de y créditos';

  @override
  String get settingsAboutSubtitle => 'Novedades, licencias';

  @override
  String get settingsEssentiaCredit =>
      'Análisis musical de Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get settingsOpenSourceTitle => 'Código abierto (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'Créditos';

  @override
  String get settingsCreditEssentiaModels => 'Modelos de Essentia';

  @override
  String get settingsCreditEssentiaModelsText =>
      'Estilo, voz, ánimo, bailabilidad, fiesta, acústica, electrónica e instrumentos. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Biblioteca Essentia';

  @override
  String get settingsCreditEssentiaLibraryText => 'Tempo y tonalidad. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'El idioma cantado, con el modelo “base” de OpenAI ejecutado con whisper.cpp. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText =>
      'Acordes, con el modelo BTC de Jonggwon Park y otros. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'Acordes detallados. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'Fuentes e iconos';

  @override
  String get settingsFontFigtree => 'Figtree';

  @override
  String get settingsFontRobotoFlex => 'Roboto Flex';

  @override
  String get settingsLicenceOfl => 'SIL Open Font License 1.1';

  @override
  String get settingsIconsMaterialSymbols => 'Material Symbols';

  @override
  String get settingsLicenceApache => 'Apache License 2.0';

  @override
  String get settingsAllLicences => 'Todas las licencias de código abierto';

  @override
  String get settingsOpenSourceRowSubtitle => 'Ver el código';

  @override
  String get aboutSourceSheetTitle => 'Gratis y de código abierto';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'Cualquiera puede leer el código';

  @override
  String get aboutSourceFactReadText =>
      'Así cualquiera puede comprobar lo que hace la app con tu música y tus datos.';

  @override
  String get aboutSourceFactShare => 'Cualquiera puede cambiarlo y compartirlo';

  @override
  String get aboutSourceFactShareText =>
      'Las versiones modificadas deben seguir abiertas con la misma licencia.';

  @override
  String get aboutSourceClose => 'Cerrar';

  @override
  String get aboutSourceOpenCode => 'Abrir el código';

  @override
  String get aboutPrivacyPolicy => 'Política de privacidad';

  @override
  String get aboutPrivacyPolicySubtitle => 'Lo que Suzu lee, guarda y envía';

  @override
  String aboutSourceNotOpened(String address) {
    return 'Ninguna app pudo abrir $address';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return 'Novedades de $version';
  }

  @override
  String get aboutWhatsNewSeeAll => 'Ver todas las novedades';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Corrección de auriculares de Jaakko Pasanen, con mediciones de oratory1990 y crinacle. MIT';

  @override
  String get settingsReanalyse => 'Reanalizar la biblioteca';

  @override
  String get settingsReanalyseSubtitle => 'Escuchar todas las canciones otra vez';

  @override
  String get settingsReanalyseTitle => '¿Reanalizar tu biblioteca?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'La app escucha las $count canciones otra vez y vuelve a estimar estilo, idioma, ánimo, instrumentos, tempo y tonalidad.',
      one:
          'La app escucha tu canción otra vez y vuelve a estimar estilo, idioma, ánimo, instrumentos, tempo y tonalidad.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'Esto lleva un rato';

  @override
  String get settingsReanalyseFactTimeText =>
      'Escucha cada canción, así que una biblioteca grande tarda más';

  @override
  String get settingsReanalyseFactBackground => 'Funciona en segundo plano';

  @override
  String get settingsReanalyseFactBackgroundText => 'Puedes seguir escuchando.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'Solo mientras el teléfono se carga, como elegiste. Puedes seguir escuchando.';

  @override
  String get settingsReanalyseFactFixes => 'Tus correcciones se conservan';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones con etiquetas que cambiaste conservan tu respuesta. Un nuevo análisis nunca sobrescribe una corrección.',
      one:
          '1 canción con etiquetas que cambiaste conserva tu respuesta. Un nuevo análisis nunca sobrescribe una corrección.',
      zero: 'Las etiquetas que cambies nunca se sobrescriben.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'Cancelar';

  @override
  String get settingsReanalyseConfirm => 'Reanalizar';

  @override
  String get settingsReanalyseStarted => 'Nuevo análisis iniciado. Funciona en segundo plano.';

  @override
  String get settingsReanalyseStop => 'Cancelar';

  @override
  String get settingsReanalyseStopped =>
      'Análisis detenido. Las canciones a las que no llegó conservan sus etiquetas.';

  @override
  String get settingsThemeAmoled => 'Negro AMOLED';

  @override
  String get settingsThemeSheetSubtitle => 'Cambia los colores de toda la app.';

  @override
  String get settingsThemeDone => 'Listo';

  @override
  String get settingsThemeSystemNoteNowDark =>
      'Claro u oscuro, igual que tu teléfono. Ahora: oscuro.';

  @override
  String get settingsThemeSystemNoteNowLight =>
      'Claro u oscuro, igual que tu teléfono. Ahora: claro.';

  @override
  String get settingsThemeSystemNowDark => 'Según el sistema · ahora oscuro';

  @override
  String get settingsThemeSystemNowLight => 'Según el sistema · ahora claro';

  @override
  String get settingsAppLanguage => 'Idioma de la app';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'Idioma del teléfono ($language)';
  }

  @override
  String get appLanguageOwnName => 'Español';

  @override
  String get appLanguagePhoneTitle => 'Idioma del teléfono';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, según los ajustes del teléfono';
  }

  @override
  String get appLanguageSearchHint => 'Buscar un idioma';

  @override
  String appLanguageNoMatch(String query) {
    return 'Ningún idioma coincide con “$query”';
  }

  @override
  String get appLanguageNoMatchHint => 'Prueba su nombre en inglés, como German.';

  @override
  String get settingsCreditInstruments => 'Modelo de instrumentos';

  @override
  String get settingsCreditInstrumentsText =>
      'Entrenado con el conjunto de datos MTG-Jamendo por Pablo Alonso (MTG). CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'Bibliotecas';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'Dominio público';

  @override
  String get settingsLicenceAgpl3 => 'GNU Affero General Public License 3.0';

  @override
  String get settingsLicenceBsd2 => 'BSD 2-Clause License';

  @override
  String get settingsLicenceMpl2 => 'Mozilla Public License 2.0';

  @override
  String get settingsLicenceLgpl20 => 'GNU Library General Public License 2';

  @override
  String get settingsLicenceLgpl21 => 'GNU Lesser General Public License 2.1';

  @override
  String get settingsLicenceIsc => 'ISC License';

  @override
  String sentencesJoined(String first, String second) {
    return '$first $second';
  }

  @override
  String onboardingStepNumber(int number) {
    return '$number.';
  }

  @override
  String playlistsNewNumbered(int number) {
    return 'Nueva playlist $number';
  }

  @override
  String get homeRecentlyPlayed => 'Escuchadas recientemente';

  @override
  String get homeRecentEmpty => 'Las canciones que reproduzcas aparecen aquí.';

  @override
  String get homeFavourites => 'Favoritos';

  @override
  String get homeFavouritesEmpty => 'Toca el corazón en cualquier canción para guardarla aquí.';

  @override
  String get homeMostPlayed => 'Lo más escuchado este mes';

  @override
  String get homeMostPlayedEmpty =>
      'Tus canciones más escuchadas aparecen aquí tras unos días de uso.';

  @override
  String get homeMostPlayedNoHistory =>
      'Tus canciones más escuchadas aparecen aquí cuando empieces a escuchar.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones',
      one: '1 reproducción',
    );
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return 'Reproducir $title';
  }

  @override
  String get homeMoreLikeTitle => 'Más como lo que escuchaste';

  @override
  String homeMoreLikeSubtitle(String title) {
    return 'Suena parecido a $title';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names y más';
  }

  @override
  String homeMixTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String homeMixSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 · elegidas por su sonido';
  }

  @override
  String get homeMixWhyLibrary => 'Elegidas por su sonido en tu biblioteca.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'esta mañana',
      'afternoon': 'esta tarde',
      'other': 'esta noche',
    });
    return 'Suenan como tus últimas canciones, para $_temp0.';
  }

  @override
  String get homeMixWhyLateNight =>
      'Mezclas más tranquilas para la noche, según tus últimas canciones.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver las $count mezclas',
      one: 'Ver 1 mezcla',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'Ocultar esta fila';

  @override
  String homeMixHidden(String title) {
    return '“$title” está oculta. No volverá a Inicio.';
  }

  @override
  String homeRowHidden(String title) {
    return '“$title” está oculta';
  }

  @override
  String homeCollapseRow(String title) {
    return 'Contraer $title';
  }

  @override
  String homeExpandRow(String title) {
    return 'Expandir $title';
  }

  @override
  String homeRowMoreFor(String title) {
    return 'Más para $title';
  }

  @override
  String get homeAccessLostTitle => 'Se desactivó el acceso a la música';

  @override
  String get homeAccessLostMessage =>
      'Android lo desactivó, normalmente tras una actualización del sistema. Hasta que vuelva, la app no puede reproducir ni encontrar canciones.';

  @override
  String get homeAccessTurnOn => 'Volver a activarlo';

  @override
  String get homeNoMusicTitle => 'No se encontró música en este teléfono';

  @override
  String get homeNoMusicMessage =>
      'La app buscó en Music y Download. Pon canciones ahí o elige la carpeta donde está tu música.';

  @override
  String get homeChooseFolder => 'Elegir carpeta de música';

  @override
  String get homeScanAgain => 'Escanear de nuevo';

  @override
  String get homeLoadError => 'No se pudo cargar Inicio';

  @override
  String get homeTryAgain => 'Reintentar';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'esta mañana',
      'afternoon': 'esta tarde',
      'other': 'esta noche',
    });
    return 'Suenan como tus últimas canciones de $style, para $_temp0.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'Mezclas más tranquilas para la noche, según tus canciones de $style.';
  }

  @override
  String get homeYourLibrary => 'Tu biblioteca';

  @override
  String get homeTileShuffleAll => 'Todo en aleatorio';

  @override
  String get homeTileFavouritesHint => 'Tus corazones';

  @override
  String get homeTileFolders => 'Carpetas';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas',
      one: '1 carpeta',
    );
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en tus canciones',
      zero: 'Ninguna aún',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'Exportar todas las playlists';

  @override
  String get playlistsNew => 'Nueva playlist';

  @override
  String get playlistsFavourites => 'Favoritos';

  @override
  String get playlistsFavouritesHint =>
      'Canciones que te gustan · toca el corazón en cualquier canción';

  @override
  String get playlistsNone => 'Aún no hay playlists. Toca Nueva playlist para crear una.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Sin canciones aún',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String playlistsPlay(String name) {
    return 'Reproducir $name';
  }

  @override
  String playlistsPlaying(String name) {
    return 'Reproduciendo “$name”';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return 'Aún no hay canciones en “$name”';
  }

  @override
  String get playlistsOpenMenu => 'Abrir menú';

  @override
  String get playlistsAddSongs => 'Añadir canciones';

  @override
  String addSongsTitle(String name) {
    return 'Añadir canciones a “$name”';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 ahora';
  }

  @override
  String get addSongsSearch => 'Busca en tus canciones';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · Ya incluida';
  }

  @override
  String addSongsNone(String query) {
    return 'Ninguna canción coincide con “$query”.';
  }

  @override
  String addSongsMore(int shown, int count) {
    return 'Se muestran $shown de $count canciones. Escribe para encontrar más.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'añadieron $count canciones',
      one: 'añadió 1 canción',
    );
    return 'Se $_temp0 a “$name”';
  }

  @override
  String get addSongsPick => 'Elige canciones para añadir';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Añadir $count canciones',
      one: 'Añadir 1 canción',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones aquí',
      one: '1 canción aquí',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones · Ya incluidas',
      one: '1 canción · Ya incluida',
    );
    return '$_temp0';
  }

  @override
  String get playlistsRename => 'Cambiar nombre';

  @override
  String get playlistsReorder => 'Reordenar';

  @override
  String get playlistsSelectSongs => 'Seleccionar canciones';

  @override
  String get playlistsShuffleOptions => 'Opciones de aleatorio';

  @override
  String get playlistsSortMyOrder => 'Mi orden';

  @override
  String get playlistsSortMyOrderHint =>
      'Mantén pulsada una canción y arrástrala para cambiar este orden';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total canciones',
      one: '1 canción',
    );
    return '$shown de $_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total canciones',
      one: '1 canción',
    );
    return '$shown de $_temp0 por ahora';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'Creada con las reglas que definas. Se actualiza sola.';

  @override
  String get smartNoteAiTags =>
      'Creada con las reglas que definas. Usa etiquetas de IA, con tus correcciones, y se actualiza sola cuando cambian las etiquetas.';

  @override
  String get playlistsExport => 'Exportar';

  @override
  String get playlistsDelete => 'Eliminar';

  @override
  String playlistsCreated(String name) {
    return 'Se creó “$name”';
  }

  @override
  String get playlistsOpen => 'Abrir';

  @override
  String playlistsDeleted(String name) {
    return 'Se eliminó la playlist “$name”';
  }

  @override
  String playlistsRenamed(String name) {
    return 'Nuevo nombre: “$name”';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'No se pudo deshacer. Ahora hay otra playlist llamada “$name”.';
  }

  @override
  String playlistsRemoved(String title) {
    return 'Se quitó “$title”';
  }

  @override
  String get playlistsDone => 'Listo';

  @override
  String get playlistsOrderSaved => 'Nuevo orden guardado';

  @override
  String playlistsSortedBy(String sort) {
    return 'Las canciones están ordenadas por $sort';
  }

  @override
  String get playlistsFilterIsOn => 'Hay un filtro activo';

  @override
  String get playlistsUseMyOrder => 'Usar mi orden';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'Modo arrastrar. $songs en $name. Listo está arriba a la derecha.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, posición $place de $total';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return 'Posición $place de $total';
  }

  @override
  String get playlistsMoveSongs => 'Mover canciones';

  @override
  String get playlistsOrderUp => 'Subir';

  @override
  String get playlistsOrderDown => 'Bajar';

  @override
  String get playlistsRemoveFromPlaylist => 'Quitar de la playlist';

  @override
  String get playlistsEmptyTitle => 'Aún no hay canciones';

  @override
  String get playlistsEmptyText => 'Usa ⋮ › Añadir a una playlist en cualquier canción.';

  @override
  String get playlistsGoToSongs => 'Ir a tus canciones';

  @override
  String get playlistsFavouritesEmptyTitle => 'Aún no hay favoritos';

  @override
  String get playlistsFavouritesEmptyText =>
      'Toca el corazón en cualquier canción para guardarla aquí.';

  @override
  String get playlistsLoadFailed => 'No se pudieron cargar tus playlists';

  @override
  String get playlistsTryAgain => 'Reintentar';

  @override
  String get playlistsNameNewTitle => 'Nueva playlist';

  @override
  String get playlistsNameRenameTitle => 'Renombrar playlist';

  @override
  String get playlistsNameNewSubtitle =>
      'Empieza vacía. Añade canciones con ⋮ › Añadir a una playlist en cualquier canción.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '“$title” entra primero.';
  }

  @override
  String get playlistsNameField => 'Nombre';

  @override
  String get playlistsNameEmpty => 'Primero escribe un nombre.';

  @override
  String playlistsNameTaken(String name) {
    return 'Ya tienes una playlist llamada “$name”.';
  }

  @override
  String get playlistsCancel => 'Cancelar';

  @override
  String get playlistsCreate => 'Crear';

  @override
  String get playlistsAddTitle => 'Añadir a una playlist';

  @override
  String get playlistsAddNewHint => 'Ponle nombre y esta canción entra primero';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'quitaron $count canciones',
      one: 'quitó 1 canción',
    );
    return 'Se $_temp0 de “$name”';
  }

  @override
  String get smartSectionTitle => 'Playlists inteligentes';

  @override
  String get smartSectionSubtitle => 'Creadas con las reglas que definas.';

  @override
  String get smartNew => 'Nueva playlist inteligente';

  @override
  String get smartNewHint => 'Elige reglas, como que el idioma sea japonés';

  @override
  String get smartNewHintAiOff => 'Elige reglas, como que la valoración sea de 4 estrellas o más';

  @override
  String get smartNeedsAi => 'Necesita funciones de IA. Están desactivadas en Ajustes.';

  @override
  String get smartNeedsAiTitle => 'Esta playlist necesita funciones de IA';

  @override
  String smartNewNumbered(int number) {
    return 'Nueva playlist inteligente $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Ninguna canción coincide',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones por ahora',
      one: '1 canción por ahora',
      zero: 'Ninguna coincide por ahora',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' y ';

  @override
  String get smartValuesOr => ' o ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Estilo',
      'mood': 'Ánimo',
      'energy': 'Energía',
      'instrument': 'Instrumento',
      'bpm': 'Tempo (BPM)',
      'key': 'Tonalidad',
      'vocals': 'Voz',
      'language': 'Idioma',
      'artist': 'Artista',
      'album': 'Álbum',
      'folder': 'Carpeta',
      'progression': 'Progresión de acordes',
      'year': 'Año de publicación',
      'length': 'Duración',
      'plays': 'Reproducciones',
      'liked': 'Favorita',
      'other': 'Valoración',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Estilo',
      'mood': 'Ánimo',
      'energy': 'Energía',
      'instrument': 'Instrumento',
      'bpm': 'BPM',
      'key': 'Tonalidad',
      'vocals': 'Voz',
      'language': 'Idioma',
      'artist': 'Artista',
      'album': 'Álbum',
      'folder': 'Carpeta',
      'progression': 'Progresión de acordes',
      'year': 'Año',
      'length': 'Duración',
      'plays': 'Reproducida',
      'liked': 'Favorita',
      'other': 'Valoración',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'es',
      'isNot': 'no es',
      'has': 'tiene',
      'hasNo': 'no tiene',
      'isIn': 'está en',
      'isNotIn': 'no está en',
      'below': 'menor que',
      'orMore': 'o más',
      'between': 'entre',
      'before': 'antes de',
      'from': 'desde',
      'moreThan': 'más de',
      'longerThan': 'Más larga que',
      'shorterThan': 'Más corta que',
      'other': 'menos de',
    });
    return '$_temp0';
  }

  @override
  String smartOpChip(String field, String op) {
    return '$field $op';
  }

  @override
  String smartRule(String name, String op, String value) {
    return '$name $op $value';
  }

  @override
  String smartRuleWithoutName(String op, String value) {
    return '$op $value';
  }

  @override
  String smartRuleWithoutOp(String name, String value) {
    return '$name $value';
  }

  @override
  String smartFieldSub(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Como K-pop o Barroco',
      'mood': 'Relajado, alegre, triste, agresivo, fiesta, acústico',
      'energy': 'Calmada, estable o enérgica',
      'instrument': 'Piano, sintetizador, batería, guitarra, violín',
      'bpm': 'Como menos de 100, o 120 o más',
      'key': 'Como Do mayor',
      'vocals': 'Con voz o instrumental',
      'language': 'Idioma cantado, como japonés',
      'artist': 'Uno o más artistas',
      'album': 'Uno o más álbumes',
      'folder': 'Dónde están los archivos',
      'progression': 'Como 1-5-6-4 · progresión Axis',
      'year': 'Como desde 2015',
      'length': 'Como más corta que 5:00',
      'plays': 'Como más de 10 veces',
      'liked': 'Te gusta o no',
      'other': 'Como 4 estrellas o más',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'Calmada',
      'steady': 'Estable',
      'other': 'Enérgica',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'calmada',
      'steady': 'estable',
      'other': 'enérgica',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'Sí, con voz';

  @override
  String get smartVocalsNo => 'No, instrumental';

  @override
  String get smartLikedYes => 'Me gusta';

  @override
  String get smartLikedNo => 'Sin me gusta';

  @override
  String get smartYes => 'sí';

  @override
  String get smartNo => 'no';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 estrellas',
      'fourOrMore': '4 estrellas o más',
      'threeOrMore': '3 estrellas o más',
      'twoOrMore': '2 estrellas o más',
      'rated': 'Valorada',
      'other': 'Sin valorar',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 estrellas',
      'fourOrMore': '4 estrellas o más',
      'threeOrMore': '3 estrellas o más',
      'twoOrMore': '2 estrellas o más',
      'rated': 'cualquiera',
      'other': 'ninguna',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (carpeta principal)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count veces',
      one: '1 vez',
    );
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from y $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number o más';
  }

  @override
  String smartLengthRange(String from, String to) {
    return 'de $from a $to';
  }

  @override
  String get smartLengthAny => 'Cualquier duración';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'Sin duración mínima';

  @override
  String get smartLengthNoLongest => 'Sin duración máxima';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds segundos',
      one: '1 segundo',
    );
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'Editar reglas';

  @override
  String get smartRename => 'Cambiar nombre';

  @override
  String get smartDelete => 'Eliminar';

  @override
  String get smartEmptyTitle => 'Ahora mismo ninguna canción coincide';

  @override
  String get smartEmptyText => 'Cambia las reglas para que entren más canciones.';

  @override
  String get smartAnalysisRunning =>
      'El análisis sigue en marcha, así que puede que más canciones coincidan después.';

  @override
  String get smartBuilderEditTitle => 'Editar reglas';

  @override
  String get smartAiOffNote =>
      'Las funciones de IA están desactivadas, así que no se pueden añadir ni cambiar reglas de estilo, ánimo, instrumentos, tempo, tonalidad, voz e idioma.';

  @override
  String get smartRulesHeading => 'Canciones que cumplen todas las reglas';

  @override
  String get smartAiTag => 'Etiqueta de IA';

  @override
  String get smartRuleOff => 'No se puede cambiar con las funciones de IA desactivadas';

  @override
  String smartChangeRule(String rule) {
    return 'Cambiar regla: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'Quitar regla: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return 'Se quitó “$rule”';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Aún no hay reglas, así que las $count canciones coinciden. Añade una regla para acotar.',
      one: 'Aún no hay reglas, así que la canción coincide. Añade una regla para acotar.',
      zero: 'Aún no hay reglas. Añade una para elegir las canciones.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'Añadir una regla';

  @override
  String get smartNone => '0';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'canciones coinciden',
      one: 'canción coincide',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'canciones coinciden por ahora',
      one: 'canción coincide por ahora',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…y $count canciones más',
      one: '…y 1 canción más',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'Ninguna canción coincide';

  @override
  String get smartNoMatchText => 'Quita una regla o elige más valores en alguna.';

  @override
  String get smartNoMusicTitle => 'Aún no hay música en tu biblioteca';

  @override
  String get smartNoMusicText =>
      'Las canciones que cumplan tus reglas aparecen aquí cuando la app encuentre música.';

  @override
  String get smartNoMatchTextSoFar =>
      'El análisis sigue en marcha, así que puede que más canciones coincidan después. Quita una regla o elige más valores en alguna.';

  @override
  String get smartSave => 'Guardar';

  @override
  String get smartSaveChanges => 'Guardar cambios';

  @override
  String get smartNeedRule => 'Primero añade al menos una regla';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Se guardó “$name” · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return 'Se guardó “$name”';
  }

  @override
  String get smartOpen => 'Abrir';

  @override
  String get smartAddRuleSubtitle => 'Las canciones deben cumplir todas las reglas.';

  @override
  String get smartGroupAi => 'Etiquetas de IA';

  @override
  String get smartGroupChords => 'De los acordes';

  @override
  String get smartGroupFiles => 'Tus archivos y tu escucha';

  @override
  String get smartAiOffGroupNote =>
      'Las funciones de IA están desactivadas. Actívalas en Ajustes para usar estas reglas.';

  @override
  String get smartFieldInUse => 'En uso · toca para cambiar';

  @override
  String get smartFieldOffAi => 'No disponible sin las funciones de IA';

  @override
  String get smartFromFiles => 'De tus archivos de música.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'Una canción puede tener varios ánimos, como alegre y fiesta.',
      'energy': 'Según la bailabilidad y el ánimo, en una escala de Calmada a Enérgica.',
      'language': 'Idioma cantado. Solo se muestra cuando la IA está segura.',
      'folder': 'Las canciones de las subcarpetas también cuentan.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'Pulsaciones por minuto. Lento es menos de $mediumFrom, rápido es $fastFrom o más.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones tienen un año en sus etiquetas. El resto nunca coincide.',
      one: '1 canción tiene un año en sus etiquetas. El resto nunca coincide.',
    );
    return '$withYear de $_temp0';
  }

  @override
  String get smartNoPlays =>
      'Aún no hay historial de reproducción. Cuenta desde la primera vez que escuches.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Buscar estilos',
      'key': 'Buscar tonalidades',
      'language': 'Buscar idiomas',
      'artist': 'Buscar artistas',
      'album': 'Buscar álbumes',
      'other': 'Buscar carpetas',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '$count más. Escribe para encontrarlos.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'Aún no se ha detectado ninguno en tus canciones.',
      'other': 'Aún no hay ninguno en tus canciones.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return 'No hay nada llamado “$query”.';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'Veces', 'other': 'Año'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'Desde';

  @override
  String get smartTo => 'Hasta';

  @override
  String get smartAnd => 'y';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'canciones coinciden con esta regla',
      one: 'canción coincide con esta regla',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'canciones coinciden con esta regla por ahora',
      one: 'canción coincide con esta regla por ahora',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'Elige al menos uno para ver cuántas canciones coinciden';

  @override
  String get smartPickNumberToCount => 'Elige un número para ver cuántas canciones coinciden';

  @override
  String get smartPickLengthToCount => 'Mueve un control para ver cuántas canciones coinciden';

  @override
  String get smartCancel => 'Cancelar';

  @override
  String get smartAddRuleButton => 'Añadir regla';

  @override
  String get smartDone => 'Listo';

  @override
  String get smartSongsWith => 'Canciones con';

  @override
  String get smartAnyOfThese => 'Cualquiera de estos';

  @override
  String get smartAllOfThese => 'Todos estos';

  @override
  String get smartHowItMatches => 'Cómo coincide';

  @override
  String get exportPlaylistTitle => 'Exportar playlist';

  @override
  String get exportAllTitle => 'Exportar todas las playlists';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '“$name” · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlists',
      one: '1 playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount canciones',
      one: '1 canción',
    );
    return '$_temp0, $_temp1. Un archivo por cada playlist.';
  }

  @override
  String get exportWhoOpens => '¿Quién abrirá el archivo?';

  @override
  String get exportForPhone => 'Para otra app de este teléfono';

  @override
  String get exportForPhoneHint => 'Incluye la ruta completa de cada canción en el teléfono';

  @override
  String get exportForComputer => 'Para un ordenador';

  @override
  String get exportForComputerHint => 'Funciona si copias toda tu carpeta Music';

  @override
  String get exportFileLooks => 'Cómo se ve el archivo';

  @override
  String get exportFirstFile => 'Primer archivo';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones más',
      one: '1 canción más',
    );
    return '…y $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'Guardar en';

  @override
  String get exportChange => 'Cambiar';

  @override
  String exportChangeFolder(String folder) {
    return 'Cambiar carpeta, ahora $folder';
  }

  @override
  String get exportUtf8Note =>
      'Se guarda como texto M3U8, así los nombres de canciones en japonés y coreano se ven bien.';

  @override
  String get exportShare => 'Compartir';

  @override
  String get exportSave => 'Guardar';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Se exportó “$name” ($_temp0) a “$folder”';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: 'exportaron $playlistCount playlists',
      one: 'exportó 1 playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount canciones',
      one: '1 canción',
    );
    return 'Se $_temp0 ($_temp1) a “$folder”';
  }

  @override
  String get exportFailed => 'No se pudo guardar el archivo. Inténtalo de nuevo.';

  @override
  String get exportLoadFailed => 'No se pudieron cargar las canciones para exportar.';

  @override
  String get exportNothing => 'No hay canciones para exportar.';

  @override
  String get exportFallbackFileName => 'Playlist';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'las $count canciones que tiene ahora',
      one: 'la canción que tiene ahora',
    );
    return 'Guarda $_temp0. El archivo no cambiará después.';
  }

  @override
  String get exportSnapshotNoteAll =>
      'Las playlists inteligentes guardan las canciones que tienen ahora. Los archivos no cambiarán después.';

  @override
  String exportChoiceTitle(String name) {
    return 'Exportar “$name”';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0. ¿Qué quieres guardar?';
  }

  @override
  String get exportChoiceFile => 'Solo el archivo de la playlist';

  @override
  String get exportChoiceFileHint =>
      'Un archivo .m3u8 pequeño. Las canciones se quedan donde están.';

  @override
  String get exportChoiceZip => 'La playlist y sus canciones';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'los $count archivos de canciones',
      one: '1 archivo de canción',
    );
    return 'Un .zip con el archivo de la playlist y $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'los $count archivos de canciones',
      one: '1 archivo de canción',
    );
    return 'Un .zip con el archivo de la playlist y $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'las $count canciones que tiene ahora',
      one: 'la canción que tiene ahora',
    );
    return 'Guarda $_temp0.';
  }

  @override
  String exportMegabytes(int count) {
    return '$count MB';
  }

  @override
  String exportGigabytes(String amount) {
    return '$amount GB';
  }

  @override
  String exportZipTitle(String file) {
    return 'Guardar “$file”';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '1 archivo',
    );
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => 'Dentro del .zip';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos de canciones más',
      one: '1 archivo de canción más',
    );
    return '…y $_temp0';
  }

  @override
  String get exportZipNote =>
      'El archivo de la playlist apunta a las canciones que tiene al lado, así funciona donde sea que se descomprima el .zip.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'Cancelar';

  @override
  String exportZipSaving(String done, String total) {
    return 'Guardando… $done de $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return 'Se guardó “$file” en “$folder”';
  }

  @override
  String get exportZipStopped => 'Exportación detenida. No se guardó nada.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos de canciones no se pueden leer, así que quedan fuera.',
      one: '1 archivo de canción no se puede leer, así que queda fuera.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return 'No hay espacio suficiente para $size. No se guardó nada.';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'Este almacenamiento no admite un archivo de $size. No se guardó nada.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return 'No se pudo leer “$file”. No se guardó nada.';
  }

  @override
  String get exportZipFolderGone => 'No se pudo guardar en esta carpeta. No se guardó nada.';

  @override
  String get exportZipFailed => 'No se pudo guardar el .zip. No se guardó nada.';

  @override
  String exportZipInterrupted(String file) {
    return 'La app se cerró antes de guardar “$file”. Expórtalo de nuevo.';
  }

  @override
  String get searchFieldLabel => 'Busca canciones, artistas, álbumes, playlists y letras';

  @override
  String get searchFieldHint => 'Canciones, artistas, álbumes, letras';

  @override
  String get searchClearField => 'Borrar búsqueda';

  @override
  String get searchRecent => 'Búsquedas recientes';

  @override
  String get searchClear => 'Borrar';

  @override
  String get searchRecentEmpty =>
      'Las búsquedas que hagas aparecen aquí. Se quedan en este teléfono.';

  @override
  String searchRemoveRecent(String query) {
    return 'Quitar $query de las búsquedas recientes';
  }

  @override
  String get searchRecentCleared => 'Se borraron las búsquedas recientes';

  @override
  String get searchBrowseBy => 'Explorar por';

  @override
  String get searchBrowseStyles => 'Estilos';

  @override
  String get searchBrowseLanguages => 'Idiomas cantados';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'Canciones';

  @override
  String get searchGroupArtists => 'Artistas';

  @override
  String get searchGroupAlbums => 'Álbumes';

  @override
  String get searchGroupPlaylists => 'Playlists';

  @override
  String get searchSeeAll => 'Ver todo';

  @override
  String get searchShowLess => 'Ver menos';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return 'Sin resultados para “$query”';
  }

  @override
  String get searchNoResultsHint =>
      'Revisa la ortografía o prueba con menos palabras, un nombre de artista o una línea de la letra.';

  @override
  String get searchClearSearch => 'Borrar búsqueda';

  @override
  String get searchLoadFailed => 'No se pudo cargar tu biblioteca para buscar';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Artista · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Álbum · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Tus canciones con corazón',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Sin canciones aún',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Playlist inteligente · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Mezcla por sonido · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing =>
      'Los números cuentan las canciones analizadas hasta ahora.';

  @override
  String get searchBrowseHoldHint => 'Mantén pulsado un idioma para ocultarlo.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sus $count canciones se quedan',
      one: 'Su canción se queda',
    );
    return 'Se ocultó “$label”. $_temp0.';
  }

  @override
  String get searchVocals => 'Voz';

  @override
  String get searchInstrumental => 'Instrumental';

  @override
  String get searchClearBlocks => 'Borrar todo';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'y', 'other': 'o'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': 'Unidas con y. Cambiar a o',
      'other': 'Unidas con o. Cambiar a y',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'estilo',
      'language': 'idioma',
      'voice': 'voz',
      'mood': 'ánimo',
      'other': 'instrumento',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return 'Quitar $label ($kind) de la búsqueda';
  }

  @override
  String searchPhraseLanguage(String language) {
    return 'cantadas en $language';
  }

  @override
  String get searchPhraseVocals => 'con voz';

  @override
  String get searchPhraseInstrumental => 'instrumentales';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'relajadas',
      'happy': 'alegres',
      'sad': 'tristes',
      'aggressive': 'agresivas',
      'party': 'buenas para una fiesta',
      'other': 'acústicas',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'un aire relajado',
      'happy': 'un aire alegre',
      'sad': 'un aire triste',
      'aggressive': 'un aire agresivo',
      'party': 'un aire de fiesta',
      'other': 'un aire acústico',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return 'con $feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return 'con $instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left o $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left y $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, y $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'Canciones que son $words';
  }

  @override
  String searchSentence(String words) {
    return 'Canciones $words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, que coinciden con “$text”';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'Búsqueda “$text”';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'Búsqueda: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'Búsqueda “$text” · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return 'Abrir la página de $label';
  }

  @override
  String get searchAddToSearch => 'Añadir a la búsqueda:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Añadir $label, $kind, $_temp0, a la búsqueda';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return 'Ninguna canción coincide con $blocks';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return 'Ninguna canción coincide con $blocks y “$text”';
  }

  @override
  String get searchBlocksNoMatchHintMany => 'Quita un bloque de arriba o únelos con “o”.';

  @override
  String get searchBlocksNoMatchHintOne => 'Prueba con otra palabra o quita el bloque de arriba.';

  @override
  String get searchSwitchToOr => 'Cambiar a o';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'Voz',
      'style': 'Estilo',
      'language': 'Idioma',
      'mood': 'Ánimo',
      'other': 'Instrumentos',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count elegidos';
  }

  @override
  String get searchPickerFindStyle => 'Buscar un estilo';

  @override
  String get searchPickerFindInstrument => 'Buscar un instrumento';

  @override
  String get searchPickerHint => 'Toca para añadir. Toca uno elegido para quitarlo.';

  @override
  String get searchPickerFieldLabel => 'Buscar una etiqueta para añadir';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return 'Se muestran los $shown estilos más grandes de $total. Escribe para encontrar el resto.';
  }

  @override
  String get searchPickerKeepTyping => 'Sigue escribiendo para ver más.';

  @override
  String searchPickerNone(String query) {
    return 'Ninguna etiqueta empieza por “$query”';
  }

  @override
  String get searchPickerNoneHint => 'Solo se listan las etiquetas que tienen tus canciones.';

  @override
  String get searchPickerNotAnalysed =>
      'Las etiquetas aparecen aquí cuando se analicen tus canciones.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count canciones',
      one: 'Ver 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get searchPickerDone => 'Listo';

  @override
  String get nowPlayingPlayingFrom => 'Reproduciendo desde';

  @override
  String get nowPlayingClose => 'Cerrar Sonando ahora';

  @override
  String get nowPlayingNothing => 'No se está reproduciendo nada';

  @override
  String get nowPlayingAddFavourite => 'Añadir a Favoritos';

  @override
  String get nowPlayingRemoveFavourite => 'Quitar de Favoritos';

  @override
  String get nowPlayingAddedToFavourites => 'Añadida a Favoritos';

  @override
  String get nowPlayingRemovedFromFavourites => 'Quitada de Favoritos';

  @override
  String get nowPlayingRepeatOff => 'Sin repetir';

  @override
  String get nowPlayingRepeatAll => 'Repetir todo';

  @override
  String get nowPlayingRepeatOne => 'Repetir esta canción';

  @override
  String get aiTagOpenHint => 'abrir Información de la canción';

  @override
  String get nowPlayingSeek => 'Posición en la canción';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position de $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => 'Más como esta';

  @override
  String get nowPlayingSongInfo => 'Información de la canción';

  @override
  String get nowPlayingQueue => 'Cola';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'Canciones de tu biblioteca que suenan parecido a $title.';
  }

  @override
  String get nowPlayingVeryClose => 'Muy parecida';

  @override
  String get nowPlayingCloseMatch => 'Parecida';

  @override
  String get nowPlayingLooselySimilar => 'Algo parecida';

  @override
  String get nowPlayingMoreLikeNone =>
      'Aún no hay otras canciones en tu biblioteca que suenen parecido a esta.';

  @override
  String get nowPlayingMoreLikeError =>
      'No se pudieron encontrar canciones como esta. Inténtalo más tarde.';

  @override
  String get nowPlayingPlayTheseNext => 'Reproducirlas a continuación';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'A continuación: $_temp0 que suenan así';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return 'Reproducir $title';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'Tu valoración · opcional';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars estrellas',
      one: '1 estrella',
    );
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => 'Puedes usar las valoraciones como filtro en las playlists.';

  @override
  String get nowPlayingRatingNoteRated =>
      'Toca la misma estrella otra vez para borrarla. Puedes usar las valoraciones como filtro en las playlists.';

  @override
  String get nowPlayingTagsLabel => 'Etiquetas';

  @override
  String get nowPlayingNotAnalysed => 'Aún sin analizar';

  @override
  String get nowPlayingCantAnalyse => 'No se puede analizar';

  @override
  String get nowPlayingStyleLabel => 'Estilo';

  @override
  String get nowPlayingVoiceLabel => 'Voz';

  @override
  String get nowPlayingLanguageLabel => 'Idioma';

  @override
  String get nowPlayingTempoLabel => 'Tempo';

  @override
  String get nowPlayingKeyLabel => 'Tonalidad';

  @override
  String get nowPlayingMoodLabel => 'Ánimo';

  @override
  String get nowPlayingEnergyLabel => 'Energía';

  @override
  String get nowPlayingHintSure => 'Bastante seguro';

  @override
  String get nowPlayingHintMaybe => 'No es seguro, es una estimación';

  @override
  String get nowPlayingHintUnsure => 'Demasiadas dudas para nombrarlo';

  @override
  String get nowPlayingFixedByYou => 'Corregido por ti';

  @override
  String get nowPlayingVocals => 'Con voz';

  @override
  String get nowPlayingInstrumental => 'Instrumental';

  @override
  String get nowPlayingLanguageUnsure => 'No está claro';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'Quizá $language, demasiadas dudas para mostrarlo';
  }

  @override
  String get nowPlayingNoSinging => 'Sin voz';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lento',
      'medium': 'medio',
      'other': 'rápido',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'Calmada';

  @override
  String get nowPlayingEnergyEnergetic => 'Enérgica';

  @override
  String get nowPlayingFile => 'Archivo';

  @override
  String get nowPlayingLength => 'Duración';

  @override
  String get nowPlayingMenuLabel => 'Más opciones';

  @override
  String get nowPlayingAdd => 'Añadir';

  @override
  String get nowPlayingAddLabel => 'Añadir a una playlist';

  @override
  String get sleepTimerTitle => 'Temporizador de apagado';

  @override
  String get sleepTimerMenuOn => 'Temporizador de apagado · activo';

  @override
  String get sleepTimerSubtitle => 'La música se desvanece y se detiene.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 hora';

  @override
  String get sleepTimerEndOfSong => 'Al final de esta canción';

  @override
  String get sleepTimerTurnOff => 'Desactivar el temporizador';

  @override
  String sleepTimerStopsIn(String time) {
    return 'La música se detendrá en $time';
  }

  @override
  String get sleepTimerStopsAfterSong => 'La música se detendrá después de esta canción';

  @override
  String get sleepTimerCancel => 'Cancelar';

  @override
  String get sleepTimerOff => 'Temporizador de apagado desactivado';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'Cola';

  @override
  String get queueClose => 'Cerrar la cola';

  @override
  String get queueNowPlaying => 'SONANDO AHORA';

  @override
  String queuePlayingFrom(String listName) {
    return 'Reproduciendo desde $listName';
  }

  @override
  String get queueAddedByYou => 'Añadidas por ti';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · a continuación';
  }

  @override
  String get queueUpNext => 'A continuación';

  @override
  String queueThenFrom(String listName) {
    return 'Después, de $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: '$hidden canciones más',
      one: '1 canción más',
    );
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return 'Ver $count más';
  }

  @override
  String get queuePlayNext => 'Reproducir a continuación';

  @override
  String get queueRemove => 'Quitar';

  @override
  String queueRemoved(String title) {
    return 'Se quitó “$title”';
  }

  @override
  String queuePlaysNext(String title) {
    return '“$title” suena a continuación';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones suenan a continuación',
      one: '1 canción suena a continuación',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return 'Reordenar $title. Mantén pulsado y arrastra para moverla.';
  }

  @override
  String get queueEmptyTitle => 'No hay nada a continuación';

  @override
  String get queueEmptyMessage => 'Cuando termine esta canción, la música se detendrá.';

  @override
  String get queuePlayMoreLikeThis => 'Reproducir más como esta';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones antes de esta',
      one: '1 canción antes de esta',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'No hay canciones antes de esta';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return 'Se muestran las últimas $shown de $total';
  }

  @override
  String queuePlaySong(String title) {
    return 'Reproducir $title';
  }

  @override
  String get queueClear => 'Borrar';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se quitaron $count canciones que añadiste',
      one: 'Se quitó 1 canción que añadiste',
    );
    return '$_temp0';
  }

  @override
  String get homeMixNamesSeparator => ', ';

  @override
  String get mixesNamesSeparator => ', ';

  @override
  String get mixesStylesSeparator => ', ';

  @override
  String get nowPlayingStyleSeparator => ' · ';

  @override
  String nowPlayingEnergyLevel(String word) {
    String _temp0 = intl.Intl.selectLogic(word, {
      'calm': 'Calmada',
      'steady': 'Estable',
      'other': 'Enérgica',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '¿Estilo equivocado?',
      'language': '¿Idioma equivocado?',
      'vocals': '¿Con voz o instrumental?',
      'bpm': '¿Tempo equivocado?',
      'longFile': '¿Mezcla o una sola pieza?',
      'other': '¿Tonalidad equivocada?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'Volver a la información de la canción';

  @override
  String get aiTagMix => 'Mezcla de muchas canciones';

  @override
  String aiTagMixStyle(String style) {
    return 'Mezcla · $style';
  }

  @override
  String get songInfoLongFileLabel => 'Archivo largo';

  @override
  String get songInfoLongFileMix => 'Mezcla de muchas canciones';

  @override
  String get songInfoLongFileMixHint => 'El tempo y la tonalidad cambian de canción a canción';

  @override
  String get songInfoLongFileOnePiece => 'Una sola pieza';

  @override
  String get songInfoLongFileOnePieceHint => 'Una canción, con su propio tempo y tonalidad';

  @override
  String songInfoAppSaid(String value) {
    return 'La app dijo: $value';
  }

  @override
  String get songInfoMixValue => 'Mezcla';

  @override
  String get songInfoMixChanges => 'Cambia de canción a canción';

  @override
  String get songInfoMixBlend => 'Una combinación de toda la mezcla';

  @override
  String get songInfoMixBlendRough => 'Una combinación de toda la mezcla, es una estimación';

  @override
  String get songInfoMixLanguage => 'De una parte de la mezcla';

  @override
  String get tagFixAppGuessed => 'La app estimó';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return 'Más de $minutes minutos, y tiene “$word” en su nombre.';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return 'Más de $minutes minutos, pero sin una palabra como “mix” en su nombre.';
  }

  @override
  String get tagFixThisIsMix => 'Es una mezcla';

  @override
  String get tagFixThisIsMixDetail =>
      'Muchas canciones en un archivo. Tempo y tonalidad muestran “Mezcla”, y queda fuera de los filtros de tempo y tonalidad.';

  @override
  String get tagFixThisIsOnePiece => 'Es una sola pieza';

  @override
  String get tagFixThisIsOnePieceDetail =>
      'Una canción o pieza larga. Muestra su propio tempo y tonalidad.';

  @override
  String get tagFixMarkedMix => 'Marcada como mezcla';

  @override
  String get tagFixMarkedOnePiece => 'Marcada como una sola pieza';

  @override
  String get tagFixBackToApp => 'Volver a la estimación de la app';

  @override
  String get tagFixMixGuess => 'Mezcla (cambia de canción a canción)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'En los $minutes minutos centrales detectó $bpm BPM.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'En los $minutes minutos centrales detectó $key.';
  }

  @override
  String get tagFixAiGuessed => 'La IA estimó';

  @override
  String get tagFixPickRight => 'Elige la respuesta correcta';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'Las canciones aparecen en cada estimación de $percent% o más.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% de seguridad';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% de seguridad, demasiadas dudas para mostrarlo';
  }

  @override
  String get tagFixNoSinging => 'Sin voz';

  @override
  String get tagFixUnknown => 'Desconocido';

  @override
  String get tagFixHasSinging => 'Con voz';

  @override
  String get tagFixInstrumental => 'Instrumental';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lento',
      'medium': 'medio',
      'other': 'rápido',
    });
    return 'Tempo $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'Tonalidad: $key';
  }

  @override
  String tagFixNoteName(String note) {
    String _temp0 = intl.Intl.selectLogic(note, {
      'C': 'Do',
      'Cs': 'Do#',
      'D': 'Re',
      'Eb': 'Mi♭',
      'E': 'Mi',
      'F': 'Fa',
      'Fs': 'Fa#',
      'G': 'Sol',
      'Ab': 'La♭',
      'A': 'La',
      'Bb': 'Si♭',
      'other': 'Si',
    });
    return '$_temp0';
  }

  @override
  String tagFixKeyValue(String note, String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'mayor', 'other': 'menor'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Escribe un estilo, como K-pop',
      'other': 'Escribe un idioma, como coreano',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Buscar estilos',
      'other': 'Buscar idiomas',
    });
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'Estimación de la IA, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'La estimación de la IA';

  @override
  String get tagFixTheAppsGuess => 'La estimación de la app';

  @override
  String get tagFixKeepTyping => 'Sigue escribiendo para ver más.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Nada empieza por “$typed”. La IA solo conoce una lista fija de estilos.',
      'other': 'Nada empieza por “$typed”. La IA solo conoce una lista fija de idiomas.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'No tiene voz';

  @override
  String get tagFixNoSingingChoiceDetail => 'La marca como Instrumental y quita el idioma';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'También quita el idioma ($language)';
  }

  @override
  String get tagFixTempoSlower => '1 BPM más lento';

  @override
  String get tagFixTempoFaster => '1 BPM más rápido';

  @override
  String get tagFixTempoField => 'Tempo en BPM';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => 'El tempo estimado a menudo es la mitad o el doble del real.';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'Mitad: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'Doble: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'Guardar tempo';

  @override
  String get tagFixSaveKey => 'Guardar tonalidad';

  @override
  String get tagFixKeyNote => 'Nota de la tonalidad';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Mayor', 'other': 'Menor'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'Ninguna de estas / no etiquetar';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'La canción no aparece en ningún estilo',
      'language': 'No se muestra ningún idioma',
      'vocals': 'No se muestra la voz',
      'bpm': 'No se muestra el tempo',
      'other': 'No se muestra la tonalidad',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp =>
      'Tu corrección se queda en esta app. No se escribe en el archivo de música.';

  @override
  String tagFixStyleSet(String style) {
    return 'Estilo cambiado a $style';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'Idioma cambiado a $language';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'Ánimo cambiado a $mood';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'Tempo cambiado a $bpm BPM';
  }

  @override
  String tagFixKeySet(String key) {
    return 'Tonalidad cambiada a $key';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Etiqueta de estilo quitada',
      'language': 'Idioma quitado',
      'vocals': 'Etiqueta de voz quitada',
      'bpm': 'Etiqueta de tempo quitada',
      'other': 'Etiqueta de tonalidad quitada',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'Marcada como Instrumental';

  @override
  String get tagFixMarkedInstrumentalLanguageToo =>
      'Marcada como Instrumental. También se quitó el idioma.';

  @override
  String get tagFixMarkedSinging => 'Marcada como con voz';

  @override
  String tagFixAiSaid(String value) {
    return 'La IA dijo: $value';
  }

  @override
  String get tagFixBackToAi => 'Volver a la estimación de la IA';

  @override
  String get tagFixLoadError => 'No se pudieron cargar las etiquetas de esta canción.';

  @override
  String get tagFixSimilarTitle => '¿Corregir también canciones parecidas?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones que suenan parecido también tienen la etiqueta $language. Se les quitará $language.',
      one:
          '1 canción que suena parecido también tiene la etiqueta $language. Se le quitará $language.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones que suenan parecido también tienen la etiqueta $language. Se marcarán como Instrumental y se les quitará $language.',
      one:
          '1 canción que suena parecido también tiene la etiqueta $language. Se marcará como Instrumental y se le quitará $language.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones que suenan parecido también tienen la etiqueta $style y están en la misma carpeta. Se les quitarán las etiquetas de estilo.',
      one:
          '1 canción que suena parecido también tiene la etiqueta $style y está en la misma carpeta. Se le quitará la etiqueta de estilo.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return 'Etiquetada como $language, $percent% de seguridad';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return 'Etiquetada como $style';
  }

  @override
  String get tagFixSimilarNote =>
      'Es solo una sugerencia, según cómo suenan las canciones. Desmarca las que estén bien.';

  @override
  String get tagFixNotNow => 'Ahora no';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corregir $count canciones',
      one: 'Corregir 1 canción',
      zero: 'No corregir ninguna',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones más corregidas',
      one: '1 canción más corregida',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'Añadida por ti';

  @override
  String get languageEn => 'Inglés';

  @override
  String get languageZh => 'Chino';

  @override
  String get languageDe => 'Alemán';

  @override
  String get languageEs => 'Español';

  @override
  String get languageRu => 'Ruso';

  @override
  String get languageKo => 'Coreano';

  @override
  String get languageFr => 'Francés';

  @override
  String get languageJa => 'Japonés';

  @override
  String get languagePt => 'Portugués';

  @override
  String get languageTr => 'Turco';

  @override
  String get languagePl => 'Polaco';

  @override
  String get languageCa => 'Catalán';

  @override
  String get languageNl => 'Neerlandés';

  @override
  String get languageAr => 'Árabe';

  @override
  String get languageSv => 'Sueco';

  @override
  String get languageIt => 'Italiano';

  @override
  String get languageId => 'Indonesio';

  @override
  String get languageHi => 'Hindi';

  @override
  String get languageFi => 'Finés';

  @override
  String get languageVi => 'Vietnamita';

  @override
  String get languageHe => 'Hebreo';

  @override
  String get languageUk => 'Ucraniano';

  @override
  String get languageEl => 'Griego';

  @override
  String get languageMs => 'Malayo';

  @override
  String get languageCs => 'Checo';

  @override
  String get languageRo => 'Rumano';

  @override
  String get languageDa => 'Danés';

  @override
  String get languageHu => 'Húngaro';

  @override
  String get languageTa => 'Tamil';

  @override
  String get languageNo => 'Noruego';

  @override
  String get languageTh => 'Tailandés';

  @override
  String get languageUr => 'Urdu';

  @override
  String get languageHr => 'Croata';

  @override
  String get languageBg => 'Búlgaro';

  @override
  String get languageLt => 'Lituano';

  @override
  String get languageLa => 'Latín';

  @override
  String get languageMi => 'Maorí';

  @override
  String get languageMl => 'Malayalam';

  @override
  String get languageCy => 'Galés';

  @override
  String get languageSk => 'Eslovaco';

  @override
  String get languageTe => 'Telugu';

  @override
  String get languageFa => 'Persa';

  @override
  String get languageLv => 'Letón';

  @override
  String get languageBn => 'Bengalí';

  @override
  String get languageSr => 'Serbio';

  @override
  String get languageAz => 'Azerbaiyano';

  @override
  String get languageSl => 'Esloveno';

  @override
  String get languageKn => 'Canarés';

  @override
  String get languageEt => 'Estonio';

  @override
  String get languageMk => 'Macedonio';

  @override
  String get languageBr => 'Bretón';

  @override
  String get languageEu => 'Euskera';

  @override
  String get languageIs => 'Islandés';

  @override
  String get languageHy => 'Armenio';

  @override
  String get languageNe => 'Nepalí';

  @override
  String get languageMn => 'Mongol';

  @override
  String get languageBs => 'Bosnio';

  @override
  String get languageKk => 'Kazajo';

  @override
  String get languageSq => 'Albanés';

  @override
  String get languageSw => 'Suajili';

  @override
  String get languageGl => 'Gallego';

  @override
  String get languageMr => 'Maratí';

  @override
  String get languagePa => 'Panyabí';

  @override
  String get languageSi => 'Cingalés';

  @override
  String get languageKm => 'Jemer';

  @override
  String get languageSn => 'Shona';

  @override
  String get languageYo => 'Yoruba';

  @override
  String get languageSo => 'Somalí';

  @override
  String get languageAf => 'Afrikáans';

  @override
  String get languageOc => 'Occitano';

  @override
  String get languageKa => 'Georgiano';

  @override
  String get languageBe => 'Bielorruso';

  @override
  String get languageTg => 'Tayiko';

  @override
  String get languageSd => 'Sindhi';

  @override
  String get languageGu => 'Guyaratí';

  @override
  String get languageAm => 'Amárico';

  @override
  String get languageYi => 'Yidis';

  @override
  String get languageLo => 'Lao';

  @override
  String get languageUz => 'Uzbeko';

  @override
  String get languageFo => 'Feroés';

  @override
  String get languageHt => 'Criollo haitiano';

  @override
  String get languagePs => 'Pastún';

  @override
  String get languageTk => 'Turcomano';

  @override
  String get languageNn => 'Nynorsk';

  @override
  String get languageMt => 'Maltés';

  @override
  String get languageSa => 'Sánscrito';

  @override
  String get languageLb => 'Luxemburgués';

  @override
  String get languageMy => 'Birmano';

  @override
  String get languageBo => 'Tibetano';

  @override
  String get languageTl => 'Tagalo';

  @override
  String get languageMg => 'Malgache';

  @override
  String get languageAs => 'Asamés';

  @override
  String get languageTt => 'Tártaro';

  @override
  String get languageHaw => 'Hawaiano';

  @override
  String get languageLn => 'Lingala';

  @override
  String get languageHa => 'Hausa';

  @override
  String get languageBa => 'Baskir';

  @override
  String get languageJw => 'Javanés';

  @override
  String get languageSu => 'Sundanés';

  @override
  String get languageYue => 'Cantonés';

  @override
  String languageCodeFallback(String code) {
    return 'Código de idioma $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Piano',
      'synth': 'Sintetizador',
      'drums': 'Batería',
      'guitar': 'Guitarra',
      'other': 'Violín',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'piano',
      'synth': 'sintetizador',
      'drums': 'batería',
      'guitar': 'guitarra',
      'other': 'violín',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return 'Sin $instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Estilo',
      'language': 'Idioma',
      'mood': 'Ánimo',
      'other': 'Instrumento',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => '¿Está mal?';

  @override
  String get appSongInfoChange => 'Cambiar';

  @override
  String get shuffleTitle => 'Aleatorio';

  @override
  String get shuffleScopeWholeLibrary => 'Toda la biblioteca';

  @override
  String get shuffleKindOff => 'Desactivado';

  @override
  String get shuffleKindOffDetail => 'Las canciones suenan en el orden de la lista';

  @override
  String get shuffleKindRandom => 'Aleatorio';

  @override
  String get shuffleKindRandomDetail => 'Orden al azar';

  @override
  String get shuffleKindSimilarity => 'Aleatorio por similitud';

  @override
  String get shuffleKindSimilarityDetail =>
      'Cada canción siguiente suena como la anterior. Usa el mismo criterio que Más como esta.';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'Aleatorio: $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'Un reproductor gratuito para las canciones que son tuyas. Funciona sin conexión y entiende tu música.';

  @override
  String get onboardingAccessBody =>
      'Android pedirá permiso para “Música y audio”, para que la app pueda encontrar y reproducir las canciones de este teléfono.';

  @override
  String get onboardingAccessFactOnlyAudio => 'Solo archivos de música y audio';

  @override
  String get onboardingAccessFactOnlyAudioHint => 'Ni tus fotos, ni tus vídeos, ni otros archivos.';

  @override
  String get onboardingAccessFactFilesKept => 'Tus archivos se quedan como están';

  @override
  String get onboardingAccessFactFilesKeptHint =>
      'La app solo cambia o elimina un archivo cuando tú lo pides.';

  @override
  String get onboardingAccessFactNothingSent => 'No se envía nada a ningún sitio';

  @override
  String get onboardingAccessFactNothingSentHint => 'Tu música se queda en este teléfono.';

  @override
  String get onboardingDeniedBody =>
      'Sin él, la app no puede encontrar ninguna canción. Toca Reintentar y elige Permitir.';

  @override
  String get onboardingDeniedNote =>
      'Android pregunta como máximo dos veces. Después, el acceso a la música solo se puede activar en los ajustes del teléfono.';

  @override
  String get onboardingBlockedTitle => 'Activa el acceso a la música en los ajustes';

  @override
  String get onboardingBlockedBody =>
      'Android no volverá a preguntar. Aún puedes activarlo en los ajustes del teléfono para esta app.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return 'Toca $button.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return 'Toca $permissions y luego $musicAndAudio.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return 'Elige $allow y vuelve. La app sigue sola.';
  }

  @override
  String get onboardingAndroidPermissions => 'Permisos';

  @override
  String get onboardingAndroidMusicAndAudio => 'Música y audio';

  @override
  String get onboardingAndroidAllow => 'Permitir';

  @override
  String get onboardingFoldersBody =>
      'Desmarca las carpetas que no quieras en tu biblioteca, como audiolibros o tonos de llamada. Así quedan fuera de tus canciones y mezclas.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$songs en $folders';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas',
      one: '1 carpeta',
    );
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas omitidas. Sus canciones quedan fuera de la app, pero no se eliminan.',
      one: '1 carpeta omitida. Sus canciones quedan fuera de la app, pero no se eliminan.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'Todas marcadas';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count carpetas parecían de audiolibros o tonos de llamada, así que empiezan desmarcadas.',
      one: '1 carpeta parecía de audiolibros o tonos de llamada, así que empieza desmarcada.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'Ninguna de tus carpetas parece de audiolibros ni de tonos de llamada.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return 'parece $kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'La app escucha cada canción una vez para etiquetar su estilo, ánimo y tempo. Esto hace funcionar “Más como esta” y las mezclas de Inicio.';

  @override
  String get onboardingAnalysisFactOnPhone => 'En este teléfono';

  @override
  String get onboardingAnalysisFactOnPhoneHint =>
      'Nada sale del teléfono, y funciona sin conexión.';

  @override
  String get onboardingAnalysisFactBackground => 'En segundo plano';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'Sigue usando la app.';

  @override
  String get onboardingAnalysisFactCharging => 'Más rápido mientras se carga';

  @override
  String shuffleSheetStartList(String list) {
    return 'Empieza $list en un orden nuevo.';
  }

  @override
  String get shuffleSheetStartLibrary => 'Pon en aleatorio toda la biblioteca.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return 'Reproduciendo desde $list. Cambia lo que suena después.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '$analysed de $total canciones analizadas por ahora. El resto suena después, en orden aleatorio.';
  }

  @override
  String get shuffleSimilarityAiOff => 'Necesita funciones de IA. Están desactivadas en Ajustes.';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'Necesita análisis de canciones. Aún no hay canciones analizadas. Inícialo en Ajustes.';

  @override
  String get shuffleSimilarityAnalysing =>
      'Necesita análisis de canciones. El análisis ha empezado; funcionará cuando esté listo el primer grupo de canciones.';

  @override
  String get shuffleSimilarityNoneInList => 'Ninguna de estas canciones está analizada aún.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pone en aleatorio las $count canciones de $list',
      one: 'Pone en aleatorio la canción de $list',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pone en aleatorio las $count canciones',
      one: 'Pone en aleatorio la canción',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'Listo';

  @override
  String get shuffleOn => 'Aleatorio activado';

  @override
  String get shuffleSimilarityOn => 'Aleatorio por similitud activado';

  @override
  String get shuffleOffSnack => 'Aleatorio desactivado · vuelve el orden de la lista';

  @override
  String get shuffleOptions => 'Opciones';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de la playlist “$name”';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de la playlist inteligente “$name”';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de la mezcla “$name”';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 del álbum “$name”';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de $name';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de la carpeta “$name”';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 del estilo “$name”';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones cantadas',
      one: '1 canción cantada',
    );
    return '$_temp0 en $name';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de Favoritos';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de los resultados de tu búsqueda';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de Escuchadas recientemente';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de Lo más escuchado';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de “$name”';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 con la etiqueta “$name”';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 con $name';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 con la progresión de acordes “$name”';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de tu biblioteca';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'las $count canciones de tu biblioteca';
  }

  @override
  String shuffleSnackRandom(String what) {
    return 'En aleatorio: $what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'Aleatorio por similitud · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · Toca otra vez para Aleatorio por similitud';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'Aleatorio por similitud · Cada canción siguiente suena como la anterior.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'Aleatorio por similitud · Cada canción siguiente suena como la anterior. $analysed de $total están analizadas; el resto suena después.';
  }

  @override
  String get shuffleTapHintTurnOn => 'activar Aleatorio';

  @override
  String get shuffleTapHintNext => 'cambiar el modo aleatorio';

  @override
  String get shuffleTapHintTurnOff => 'desactivar el modo aleatorio';

  @override
  String get shuffleMoreWays => 'Más formas de usar el aleatorio';

  @override
  String get shuffleRowOff => 'El aleatorio está desactivado';

  @override
  String get shuffleRowOn => 'El aleatorio está activado';

  @override
  String get shuffleRowSimilarityOn => 'El aleatorio por similitud está activado';

  @override
  String get shuffleRowSimilarityDetail => 'Cada canción siguiente suena como la anterior';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · en aleatorio';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · en aleatorio por similitud';
  }

  @override
  String get shuffleWholeLibrary => 'Toda la biblioteca en aleatorio';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toda la biblioteca en aleatorio reproduce las $count canciones al azar.',
      one: 'Toda la biblioteca en aleatorio reproduce la canción al azar.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      'Más como esta añade canciones que suenan como esta.';

  @override
  String get shuffleAiOffFallback =>
      'Funciones de IA desactivadas, así que Aleatorio por similitud pasa a ser Aleatorio normal';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': '¿Ánimo equivocado?',
      'other': '¿Instrumento equivocado?',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'Se muestra';

  @override
  String get tagFamilyNotShown => 'No se muestra';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'Un ánimo se muestra cuando la IA tiene al menos $percent% de seguridad. El más fuerte de los primeros cuatro siempre se muestra. Una canción que es Triste y Relajada solo muestra Triste.';
  }

  @override
  String get tagFamilyTurnOnMoods => 'Activa todos los ánimos que encajen';

  @override
  String get tagFixSaveMood => 'Guardar ánimo';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'Un instrumento se muestra cuando está entre los $rank que más oye la IA, con $percent% o más.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'Quita $tag de esta canción';
  }

  @override
  String get tagFamilyAddMissing => 'Añade uno que falte';

  @override
  String tagFamilyAiSure(int percent) {
    return 'La IA: $percent% de seguridad';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'No se muestra ningún ánimo',
      'other': 'No se muestra ningún instrumento',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Etiquetas de ánimo quitadas',
      'other': 'Etiquetas de instrumento quitadas',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'Ninguno';

  @override
  String get songInfoInstrumentsLabel => 'Instrumentos';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. ¿Está mal? Cámbialo';
  }

  @override
  String get songInfoAddInstrument => 'Añadir un instrumento';

  @override
  String get stylesMoodsAndInstruments => 'Ánimos e instrumentos';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => '¿Los instrumentos están mal? Cámbialos';

  @override
  String get songInfoNotTagged => 'Sin etiquetar';

  @override
  String get songInfoNoStyle => 'Sin estilo';

  @override
  String get songInfoNoLanguage => 'Sin idioma';

  @override
  String get songInfoLanguageNotShown => 'No se muestra';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'Ocultaste $language. Vuelve a mostrarlo en Biblioteca › Estilos.';
  }

  @override
  String get songInfoLanguageRemovedHint => 'Se quitó cuando la marcaste como Instrumental';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '¿$label está mal? Cámbialo';
  }

  @override
  String get songInfoLoudnessLabel => 'Volumen';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'Aún sin medir';

  @override
  String get songInfoLoudnessCantMeasure => 'No se puede medir';

  @override
  String get songInfoLoudnessFromTag => 'De la etiqueta ReplayGain del archivo';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB más alta';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB más baja';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'tu objetivo de $target LUFS ($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'tu objetivo de $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'La nivelación de volumen la deja $change en $output, para llegar a $target.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'La nivelación de volumen la deja $change en $output, lo máximo que sube Suzu. Queda $missing que $target.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'La nivelación de volumen la deja $change en $output, lo máximo que baja Suzu. Queda $missing que $target.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'Ya está en $target, así que la nivelación de volumen la deja como está.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return 'La nivelación de volumen está desactivada para $output, así que no cambia esta canción.';
  }

  @override
  String get songInfoLoudnessNextStart => 'Esto empieza la próxima vez que reproduzcas la canción.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'La canción puede ser silenciosa, muy corta o estar dañada, así que',
      'other': 'Suzu la mide cuando analiza la canción. Hasta entonces,',
    });
    return '$_temp0 la nivelación de volumen la deja como está.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'La canción puede ser silenciosa, muy corta o estar dañada, así que',
      'other': 'Suzu la mide cuando analiza la canción. Hasta entonces,',
    });
    return '$_temp0 la nivelación de volumen la deja $change, como si tuviera $loudness LUFS.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'La canción puede ser silenciosa, muy corta o estar dañada.',
      'other': 'Suzu la mide cuando analiza la canción.',
    });
    return '$_temp0 La nivelación de volumen está desactivada para $output, así que no cambia esta canción.';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '“Suavizar partes fuertes” también baja las partes fuertes que tenga.';

  @override
  String get songInfoLoudnessUnit =>
      'LUFS es la unidad que indica lo fuerte que suena una canción de media.';

  @override
  String get songInfoLoudnessScaleQuieter => 'Más baja';

  @override
  String get songInfoLoudnessScaleLouder => 'Más alta';

  @override
  String get songInfoLoudnessKeyFile => 'El archivo';

  @override
  String get songInfoLoudnessKeyAfter => 'Tras nivelar';

  @override
  String get songInfoLoudnessKeyTarget => 'Tu objetivo';

  @override
  String get songInfoLoudnessSettings => 'Ajustes de nivelación de volumen';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag: quitado';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag: añadido';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'La estimación de la IA. También quita el idioma ($language)';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label, $kind, $songs';
  }

  @override
  String get libraryFilterInstruments => 'Instrumentos';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done de $total canciones analizadas',
      one: '$done de 1 canción analizada',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Empezando a analizar $total canciones',
      one: 'Empezando a analizar 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'Calculando el tiempo restante';

  @override
  String get analysisTimeLeftUnderAMinute => 'Queda menos de un minuto';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'Quedan unos $minutes min';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'Quedan unas $hours h';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'Quedan unas $hours h $minutes min';
  }

  @override
  String get analysisWaitingForCharging => 'En pausa · esperando a que se cargue';

  @override
  String analysisSongsDone(int done, int total) {
    return '$done de $total canciones listas';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done de $total canciones analizadas',
      one: '$done de 1 canción analizada',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'Empezar ahora';

  @override
  String get analysisStartedNowSnack => 'Analizando ahora, sin esperar a que se cargue';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Las $total canciones analizadas',
      one: '1 canción analizada',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done de $total canciones analizadas · detenido',
      zero: 'Sin empezar',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'Iniciar análisis de canciones';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones aún sin analizar. Elegiste “Ahora no” al configurar.',
      one: '1 canción aún sin analizar. Elegiste “Ahora no” al configurar.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'Iniciar';

  @override
  String get settingsAnalysisStartsWhenCharging =>
      'El análisis de canciones empieza cuando el teléfono se cargue';

  @override
  String get settingsAnalysisStarted => 'Análisis de canciones iniciado';

  @override
  String get settingsAnalysisChargingOnly => 'Analizar solo mientras se carga';

  @override
  String get settingsAnalysisPause => 'Pausar el análisis de canciones';

  @override
  String get settingsAnalysisPauseButton => 'Pausar';

  @override
  String get settingsAnalysisPaused => 'El análisis de canciones está en pausa';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones aún sin analizar.',
      one: '1 canción aún sin analizar.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'Reanudar';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todo listo. Analizando $count canciones en segundo plano.',
      one: 'Todo listo. Analizando 1 canción en segundo plano.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => 'Todo listo. Analizando tus canciones en segundo plano.';

  @override
  String get onboardingDoneWhenCharging =>
      'Todo listo. El análisis empieza cuando el teléfono se cargue.';

  @override
  String get onboardingDoneNotNow => 'Todo listo. Inicia el análisis cuando quieras en Ajustes.';

  @override
  String get speedPitchTitle => 'Velocidad y tono';

  @override
  String get speedPitchSubtitle => 'Para esta canción y las siguientes, hasta que restablezcas.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '“$sound” fija esta velocidad. Un cambio aquí modifica tus efectos.',
      'pitch': '“$sound” fija este tono. Un cambio aquí modifica tus efectos.',
      'other': '“$sound” fija esta velocidad y este tono. Un cambio aquí modifica tus efectos.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Tus efectos fijan esta velocidad. Un cambio aquí los modifica.',
      'pitch': 'Tus efectos fijan este tono. Un cambio aquí los modifica.',
      'other': 'Tus efectos fijan esta velocidad y este tono. Un cambio aquí los modifica.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'Velocidad';

  @override
  String get speedPitchPitch => 'Tono';

  @override
  String get speedPitchReset => 'Restablecer';

  @override
  String get speedPitchResetSpeed => 'Restablecer velocidad';

  @override
  String get speedPitchResetPitch => 'Restablecer tono';

  @override
  String get speedPitchFollowsSpeed => 'El tono sigue a la velocidad';

  @override
  String get speedPitchFollowsSpeedHint =>
      'Como un disco: más lento suena más grave, más rápido suena más agudo.';

  @override
  String get speedPitchFooter => 'El tono sube o baja la tonalidad sin cambiar la velocidad.';

  @override
  String speedPitchSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String speedPitchPitchValue(String semitones) {
    return '$semitones st';
  }

  @override
  String speedPitchBadgeLabel(String value) {
    return 'Velocidad y tono cambiados: $value. Abrir velocidad y tono';
  }

  @override
  String get settingsGroupPlayback => 'Reproducción';

  @override
  String get settingsBatteryHelper => '¿La música se detiene en segundo plano?';

  @override
  String get settingsBatteryHelperSubtitle => 'Ayuda de batería: pasos para Samsung, Xiaomi, Pixel';

  @override
  String get playbackRowTitle => 'Reproducción';

  @override
  String get playbackRowSubtitle => 'Sin pausas, fundidos, página inicial';

  @override
  String get playbackPageTitle => 'Reproducción';

  @override
  String get playbackGroupBetweenSongs => 'Entre canciones';

  @override
  String get playbackGapless => 'Reproducción sin pausas';

  @override
  String get playbackGaplessSubtitle =>
      'Sin silencio entre las pistas de un álbum que fluye, como un disco en directo';

  @override
  String get playbackSongFade => 'Fundido entre canciones';

  @override
  String get playbackSongFadeOff => 'Desactivado';

  @override
  String get playbackSongFadeShort => 'Corto';

  @override
  String get playbackSongFadeLong => 'Largo';

  @override
  String get playbackSongFadeOffSubtitle => 'Las canciones suenan una tras otra.';

  @override
  String get playbackSongFadeShortSubtitle =>
      'El final de cada canción se desvanece y la siguiente entra poco a poco, en 2 segundos.';

  @override
  String get playbackSongFadeLongSubtitle =>
      'El final de cada canción se desvanece y la siguiente entra poco a poco, en 6 segundos.';

  @override
  String get playbackFadeOnPause => 'Fundido al pausar y reproducir';

  @override
  String get playbackFadeOnPauseSubtitle => 'El volumen baja y sube suavemente, sin cortes bruscos';

  @override
  String get playbackGroupStartStop => 'Inicio y parada';

  @override
  String get playbackStartPage => 'Abrir la app en';

  @override
  String get playbackStartHome => 'Inicio';

  @override
  String get playbackStartLibrary => 'Biblioteca';

  @override
  String get playbackStartLast => 'Última página';

  @override
  String playbackStartSnack(String page) {
    return 'La próxima vez, la app se abrirá en $page';
  }

  @override
  String get playbackStartLastSnack =>
      'La próxima vez, la app se abrirá en la página donde la dejaste';

  @override
  String get playbackResumeAfterCall => 'Reanudar tras una llamada';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'La música se pausa en una llamada y vuelve a sonar al terminar';

  @override
  String get playbackHeadphones => 'Reproducir al conectar auriculares';

  @override
  String get playbackHeadphonesSubtitle => 'Auriculares con cable y USB';

  @override
  String get playbackGroupAdvanced => 'Avanzado';

  @override
  String get playbackSkipSilence => 'Saltar silencios';

  @override
  String get playbackSkipSilenceSubtitle =>
      'Salta las partes largas en silencio al principio y al final de las canciones';

  @override
  String get batteryHelperTitle => 'Ayuda de batería';

  @override
  String get batteryHelperIntro =>
      'Algunos teléfonos cierran las apps en segundo plano para ahorrar batería, y la música se detiene con la pantalla apagada. Estos pasos permiten que la app siga sonando.';

  @override
  String get batteryUseOptimisedTitle => 'Uso de batería: optimizado';

  @override
  String get batteryUseOptimisedBody => 'Android puede detener la música al cabo de un rato.';

  @override
  String get batteryUseUnrestrictedTitle => 'Uso de batería: sin restricciones';

  @override
  String get batteryUseUnrestrictedBody => 'Android no detendrá la música.';

  @override
  String get batteryUseRestrictedTitle => 'Uso de batería: restringido';

  @override
  String get batteryUseRestrictedBody =>
      'Android detiene la música cuando la app está en segundo plano. Elige “Sin restricciones”.';

  @override
  String get batteryUseUnknownTitle =>
      'La app no pudo comprobar el uso de batería en este teléfono';

  @override
  String get batteryUseUnknownBody =>
      'Si la música se detiene con la pantalla apagada, sigue los pasos de abajo.';

  @override
  String get batteryOpenSettings => 'Abrir ajustes de batería';

  @override
  String get batteryOpenSettingsFailed =>
      'No se pudieron abrir los ajustes de batería. Abre la app Ajustes y luego Aplicaciones.';

  @override
  String get batteryStepsHeader => 'Pasos para tu teléfono';

  @override
  String get batteryPhoneBrand => 'Marca del teléfono';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'Otro';

  @override
  String batteryStepsSamsung(String app) {
    return 'Abre Ajustes › Aplicaciones › $app › Batería.\nElige “Sin restricciones”.\nAbre Ajustes › Batería › Límites de uso en segundo plano.\nComprueba que $app no esté en “Aplicaciones en suspensión” ni en “Aplicaciones en suspensión profunda”. Puedes añadirla a “Aplicaciones que nunca se suspenden”.';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'Abre Ajustes › Aplicaciones › Gestionar aplicaciones › $app.\nActiva “Inicio automático”.\nToca “Ahorro de batería” y elige “Sin restricciones”.\nAbre las aplicaciones recientes, mantén pulsada $app y toca el candado. Así seguirá abierta al borrar las aplicaciones recientes.';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'Abre Ajustes › Aplicaciones › $app › Uso de batería de la aplicación.\nElige “Sin restricciones”.';
  }

  @override
  String batteryStepsOther(String app) {
    return 'Abre Ajustes › Aplicaciones › $app.\nBusca “Batería” y elige “Sin restricciones” o “No optimizar”.';
  }

  @override
  String get batteryNotePixel =>
      'Los teléfonos Pixel rara vez detienen la música. Haz esto solo si ocurre.';

  @override
  String get batteryNoteOther => 'dontkillmyapp.com tiene pasos para la mayoría de las marcas.';

  @override
  String get batteryCheckHeader => 'Comprueba que funciona';

  @override
  String get batteryCheckLockTitle => 'Reproduce una canción y bloquea el teléfono';

  @override
  String get batteryCheckLockBody => 'Déjalo 10 minutos. Si la música sigue sonando, ya está.';

  @override
  String get batteryCheckSaverTitle => 'El ahorro de batería aún puede detenerla';

  @override
  String get batteryCheckSaverBody =>
      'Con el ahorro de batería activado, algunos teléfonos detienen todas las apps en segundo plano.';

  @override
  String get batteryCredit =>
      'Los pasos siguen a dontkillmyapp.com. Los nombres de los menús cambian según el modelo y la versión de Android.';

  @override
  String get statsListening => 'Escucha';

  @override
  String get statsListeningTime => 'Tiempo de escucha';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Hace $weeks semanas',
      one: 'Semana pasada',
      zero: 'Esta semana',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String statsHours(int hours) {
    return '$hours h';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name: $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return 'En las últimas $weeks semanas. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'La semana que más escuchaste fue hace $weeks semanas.',
      one: 'La semana pasada fue la que más escuchaste.',
      zero: 'Esta semana fue la que más escuchaste.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'Eso es cerca de $time al día en los últimos 7 días.';
  }

  @override
  String get statsDaysChart => 'Tiempo reproducido cada día';

  @override
  String get statsTimeOfDay => 'Hora del día';

  @override
  String statsBusiestHour(String time) {
    return 'tu hora de más escucha, $time';
  }

  @override
  String get statsHoursChart => 'Tiempo reproducido en cada hora del día';

  @override
  String statsUntil(String time, String end) {
    return '$time hasta las $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return 'De $start a $end';
  }

  @override
  String get statsMornings => 'Escuchas más por las mañanas.';

  @override
  String get statsAfternoons => 'Escuchas más por las tardes.';

  @override
  String get statsEvenings => 'Escuchas más al anochecer.';

  @override
  String get statsLateNights => 'Escuchas más de madrugada.';

  @override
  String get statsDayOfWeek => 'Día de la semana';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks semanas',
      one: 'los últimos 7 días',
    );
    return '$time en $_temp0';
  }

  @override
  String get statsWeekdaysChart => 'Tiempo reproducido cada día de la semana';

  @override
  String statsWeekdayShare(String day, int percent) {
    return 'El $day por sí solo es el $percent% de lo que escuchas.';
  }

  @override
  String get statsTopSong => 'Canción más escuchada';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La escuchaste $count veces',
      one: 'La escuchaste una vez',
    );
    return '$_temp0 en $weeks semanas.';
  }

  @override
  String get statsTopArtist => 'Artista más escuchado';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $more más que $artist.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, igual que $artist.';
  }

  @override
  String get statsChooseCard => 'Elegir una tarjeta';

  @override
  String statsCardOf(int number, int count) {
    return 'Tarjeta $number de $count';
  }

  @override
  String get statsListeningEmptyTitle =>
      'Lo más escuchado, artistas principales, tiempo por semana';

  @override
  String get statsListeningEmptyText => 'Empieza a contar desde la primera vez que escuches.';

  @override
  String get statsLoadError => 'No se pudieron cargar tus estadísticas de escucha';

  @override
  String get statsYourLibrary => 'Tu biblioteca';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'canciones en este teléfono',
      one: 'canción en este teléfono',
    );
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'Con voz e instrumentales';

  @override
  String get statsWithVocals => 'con voz';

  @override
  String get statsInstrumental => 'instrumentales';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals con voz, $instrumental instrumentales';
  }

  @override
  String get statsSoFar => 'Por ahora';

  @override
  String get statsTopStyles => 'Estilos principales';

  @override
  String get statsMoods => 'Ánimos';

  @override
  String get statsTopLanguages => 'Idiomas cantados principales';

  @override
  String get statsNoneAnalysed => 'Aún no hay canciones analizadas.';

  @override
  String get statsNoneDetected => 'No se detectó ninguno en tus canciones.';

  @override
  String searchShowingResultsFor(String words) {
    return 'Resultados para $words';
  }

  @override
  String get searchGroupLyrics => 'Letras';

  @override
  String get searchLyricsSearching => 'Buscando letra…';

  @override
  String get searchLyricsNone => 'Ninguna letra en este teléfono coincide';

  @override
  String searchLyricLine(String line) {
    return '“$line”';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => 'Mostrar letra';

  @override
  String get nowPlayingShowCover => 'Mostrar carátula';

  @override
  String get nowPlayingLyrics => 'Letra';

  @override
  String get lyricsKaraoke => 'Karaoke';

  @override
  String get lyricsTranslation => 'Traducción';

  @override
  String get lyricsNone => 'No hay letra para esta canción';

  @override
  String get lyricsOnlineNote =>
      'Busca letras en LRCLIB cuando una canción no tiene. Es la única función que usa internet.';

  @override
  String get lyricsTurnOnOnline => 'Activar letras en línea';

  @override
  String get lyricsOnlineOnSnack =>
      'Letras en línea activadas. Solo la búsqueda de letras usa internet.';

  @override
  String get lyricsSearchesNote => 'Busca en LRCLIB por título, artista, álbum y duración.';

  @override
  String get lyricsFindOnline => 'Buscar letra en línea';

  @override
  String get lyricsSearching => 'Buscando en LRCLIB…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB no tiene la letra de esta canción';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB indica que esta canción es instrumental';

  @override
  String get lyricsSearchAgain => 'Buscar de nuevo';

  @override
  String get lyricsNoInternet => 'Sin conexión a internet. La búsqueda de letras la necesita';

  @override
  String get lyricsUnreachable => 'No se pudo conectar con LRCLIB. Inténtalo más tarde';

  @override
  String get lyricsTryAgain => 'Reintentar';

  @override
  String get lyricsFromLrclib => 'Letra de LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => 'Letra de LRCLIB · sin tiempos';

  @override
  String get lyricsWrong => 'Letra equivocada';

  @override
  String get lyricsRemoved => 'Letra quitada';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'Instrumental, $time';
  }

  @override
  String get settingsGroupLyrics => 'Letras';

  @override
  String get settingsLyricsOnline => 'Buscar letra en línea';

  @override
  String get settingsLyricsOnlineOff => 'Desactivado';

  @override
  String get settingsLyricsTranslation => 'Mostrar traducción';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'Una segunda línea bajo cada línea de la letra, si el archivo la tiene';

  @override
  String get settingsLyricsKaraoke => 'Karaoke (palabra por palabra)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'Ilumina cada palabra al cantarse, si el archivo tiene tiempos por palabra';

  @override
  String get settingsLyricsFiles => 'Leer archivos de letras';

  @override
  String get settingsLyricsFilesSubtitle =>
      'Elige tu carpeta de música una vez para poder leer los archivos .lrc junto a tus canciones';

  @override
  String get settingsCreditLrclib => 'Letra de LRCLIB';

  @override
  String get settingsCreditLrclibText => 'Solo con “Buscar letra en línea” activado';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'Ecualizador, efectos y auriculares';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'Efectos';

  @override
  String get effectsOff => 'Desactivado';

  @override
  String get effectsAllOff => 'Desactivados. Oyes el original.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count efectos activos',
      one: '1 efecto activo',
    );
    return '$_temp0';
  }

  @override
  String get effectsHint =>
      'Toca una casilla para activarlo. Deslízala de lado para ajustar la cantidad.';

  @override
  String get effectsYourSounds => 'Tus sonidos';

  @override
  String get effectsEditSounds => 'Editar';

  @override
  String get effectsEditSoundsDone => 'Listo';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, modificado';
  }

  @override
  String get effectsSave => 'Guardar';

  @override
  String get effectsSaveLabel => 'Guardar como sonido propio';

  @override
  String effectsSavedLabel(String sound) {
    return 'Guardado como $sound';
  }

  @override
  String get effectsSaveSound => 'Guardar sonido';

  @override
  String get effectsCopySound => 'Copiar sonido';

  @override
  String get effectsCopy => 'Copiar';

  @override
  String effectsCopyLabel(String sound) {
    return 'Copiar $sound como sonido propio';
  }

  @override
  String effectsCopyTitle(String sound) {
    return 'Copiar “$sound”';
  }

  @override
  String get effectsSaveChangesTitle => 'Guardar tus cambios';

  @override
  String get effectsSaveNewTitle => 'Guardar como sonido propio';

  @override
  String effectsCopyNote(String sound) {
    return '“$sound” se queda como está. La copia es tuya: cámbiala, renómbrala o elimínala.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '“$sound” se queda como está. Tus cambios pasan a ser un sonido nuevo.';
  }

  @override
  String get effectsAddSound => 'Añadir tu propio sonido';

  @override
  String get effectsMakeSoundTitle => 'Crea tu propio sonido';

  @override
  String get effectsMakeSoundNote =>
      'Ajusta abajo una velocidad, un tono o un efecto. Lo que ajustes aparece aquí, listo para guardar.';

  @override
  String get effectsNothingYet => 'Nada aún';

  @override
  String get effectsNothingSet => 'Primero ajusta una velocidad, un tono o un efecto.';

  @override
  String effectsSaveInto(String sound) {
    return 'Guardar en “$sound”';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return 'Reemplaza lo que tenía “$sound”.';
  }

  @override
  String get effectsSaveAsNew => 'Guardar como sonido nuevo';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '“$sound” se queda como estaba.';
  }

  @override
  String get effectsSoundName => 'Nombre';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'Primero escribe un nombre.';

  @override
  String effectsNameTaken(String sound) {
    return 'Ya tienes un sonido llamado “$sound”.';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '“$sound” es un sonido ya preparado. Elige otro nombre.';
  }

  @override
  String effectsNameLongest(int most) {
    return 'Los nombres pueden tener hasta $most caracteres.';
  }

  @override
  String get effectsMySound => 'Mi sonido';

  @override
  String effectsMyCopy(String sound) {
    return 'Mi $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'En este sonido';

  @override
  String get effectsKnobOn => 'activado';

  @override
  String get effectsKnobOff => 'desactivado';

  @override
  String get effectsEqualizerNotSaved =>
      'El ecualizador no se guarda. Cada salida conserva el suyo.';

  @override
  String get effectsCancel => 'Cancelar';

  @override
  String get effectsSaveCopy => 'Guardar copia';

  @override
  String effectsSoundSaved(String sound) {
    return 'Se guardó “$sound”';
  }

  @override
  String effectsChangesSaved(String sound) {
    return 'Se guardaron tus cambios en “$sound”';
  }

  @override
  String effectsChangesCleared(String sound) {
    return 'Se borraron los cambios de “$sound”';
  }

  @override
  String get effectsOwnCleared => 'Se borraron tus efectos';

  @override
  String get effectsRename => 'Renombrar';

  @override
  String effectsRenameLabel(String sound) {
    return 'Renombrar “$sound”';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return 'Eliminar “$sound”';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'Nuevo nombre: “$sound”';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return 'Se eliminó “$sound”';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count efectos',
      one: '1 efecto',
    );
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'Preparados';

  @override
  String get effectsSlowedReverb => 'Slowed + reverb';

  @override
  String get effectsSingAlong => 'Para cantar';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'Radio antigua';

  @override
  String get effectsDreamy => 'Ensoñador';

  @override
  String get effectsCathedral => 'Catedral';

  @override
  String effectsSpeedOn(String speed) {
    return 'Velocidad $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'Tono $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'Suena a tu propia velocidad $speed. Mueve un control para incluirla en el sonido.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'Suena con tu propio tono $pitch. Mueve un control para incluirlo en el sonido.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'Suena a tu propia velocidad $speed y con tu tono $pitch. Mueve un control para incluirlos en el sonido.';
  }

  @override
  String get effectsSetSpeedFirst => 'Primero ajusta una velocidad.';

  @override
  String get effectsReverb => 'Reverberación';

  @override
  String get effectsDelay => 'Delay';

  @override
  String get effectsChorus => 'Chorus';

  @override
  String get effectsFlanger => 'Flanger';

  @override
  String get effectsLofi => 'Lo-fi';

  @override
  String get effectsLowerVocals => 'Bajar la voz';

  @override
  String get effectsStereoWidth => 'Amplitud estéreo';

  @override
  String get effectsCompressor => 'Compresor';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'Filtro';

  @override
  String get effectsPhaser => 'Phaser';

  @override
  String get effectsRoomLabel => 'Tipo de sala';

  @override
  String get effectsSmallRoom => 'Sala pequeña';

  @override
  String get effectsStage => 'Escenario';

  @override
  String get effectsHall => 'Auditorio';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount% más amplio';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount% más estrecho';
  }

  @override
  String get effectsOriginalWidth => 'Original';

  @override
  String get effectsTileOnHint => 'activar';

  @override
  String get effectsTileOffHint => 'desactivar';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, ajustes propios';
  }

  @override
  String get effectsMono =>
      'Esta canción es mono. Amplitud estéreo no la cambia y Bajar la voz funciona muy poco.';

  @override
  String get effectsStay =>
      'Los efectos siguen activos en todas las canciones y salidas hasta que los desactives.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'Efectos activos: $names. Abrir efectos';
  }

  @override
  String effectsSettingsOf(String effect) {
    return 'Ajustes de $effect';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return 'Ajustes de $effect, modificados';
  }

  @override
  String get effectsStandardSound => 'Sonido estándar';

  @override
  String get effectsReverbSettingsNote =>
      'Sala pequeña, Escenario y Auditorio parten cada uno de sus propios ajustes.';

  @override
  String effectsSetBy(String sound) {
    return 'Ajustado por $sound.';
  }

  @override
  String get effectsLofiSettingsNote => 'La cantidad de la casilla mueve todo esto a la vez.';

  @override
  String get effectsDecay => 'Decaimiento';

  @override
  String get effectsDecayHint =>
      'Cuánto tarda en apagarse la reverberación; el espacio suena más pequeño o más grande.';

  @override
  String get effectsPreDelay => 'Predelay';

  @override
  String get effectsPreDelayHint =>
      'Retrasa el inicio de la reverberación para que el original se oiga más claro.';

  @override
  String get effectsHighCut => 'Corte de agudos';

  @override
  String get effectsSize => 'Tamaño';

  @override
  String get effectsTime => 'Tiempo';

  @override
  String get effectsTimeHint =>
      'Tiempo entre ecos, en pulsos, sincronizado con el BPM de la canción.';

  @override
  String get effectsFeedback => 'Realimentación';

  @override
  String get effectsPingPong => 'Ping-pong';

  @override
  String get effectsPingPongHint => 'Alterna los ecos entre izquierda y derecha.';

  @override
  String get effectsTone => 'Timbre';

  @override
  String get effectsRate => 'Frecuencia';

  @override
  String get effectsDepth => 'Profundidad';

  @override
  String get effectsLowPass => 'Paso bajo';

  @override
  String get effectsWowFlutter => 'Wow y flutter';

  @override
  String get effectsDrive => 'Saturación';

  @override
  String get effectsCrackle => 'Crujido de vinilo';

  @override
  String get effectsCrackleHint => 'Añade chasquidos y crujidos al azar.';

  @override
  String get effectsLowPassHint => 'Corta las frecuencias agudas: suena más oscuro y apagado.';

  @override
  String get effectsWowFlutterHint => 'Hace oscilar el tono, así las notas se desafinan un poco.';

  @override
  String get effectsDriveHint => 'Añade distorsión armónica: suena más cálido y áspero.';

  @override
  String get effectsHissHint => 'Añade un ruido agudo constante bajo la música.';

  @override
  String get effectsHighCutHint => 'Corta las frecuencias agudas de la reverberación.';

  @override
  String get effectsSizeHint => 'Fija el tamaño de la sala; los reflejos se separan más.';

  @override
  String get effectsFeedbackHint => 'Vuelve a introducir cada eco, así hay más repeticiones.';

  @override
  String get effectsToneHint => 'Filtra los ecos, de más oscuros a más brillantes.';

  @override
  String get effectsChorusRateHint => 'Velocidad de la modulación del tono.';

  @override
  String get effectsChorusDepthHint => 'Cantidad de modulación del tono; la copia se desafina más.';

  @override
  String get effectsFlangerRateHint => 'Velocidad del barrido.';

  @override
  String get effectsFlangerDepthHint => 'Alcance del barrido.';

  @override
  String get effectsFlangerFeedbackHint => 'Vuelve a introducir el barrido y suena más metálico.';

  @override
  String get effectsCutHint => 'Cuánto se baja el centro, en dB.';

  @override
  String get effectsHiss => 'Siseo de cinta';

  @override
  String get effectsBand => 'Banda';

  @override
  String get effectsBandHint =>
      'Rango de frecuencias que se quita del centro. Estrecha conserva más instrumentos; ancha quita más voz.';

  @override
  String get effectsBandNarrow => 'Estrecha';

  @override
  String get effectsBandNormal => 'Normal';

  @override
  String get effectsBandWide => 'Ancha';

  @override
  String get effectsCut => 'Corte';

  @override
  String get effectsMonoBass => 'Graves en mono';

  @override
  String get effectsMonoBassHint =>
      'Mantiene en mono las frecuencias por debajo de este valor, para unos graves firmes.';

  @override
  String get effectsThreshold => 'Umbral';

  @override
  String get effectsThresholdHint =>
      'Nivel a partir del cual baja las partes fuertes; con un umbral más bajo, iguala más la canción.';

  @override
  String get effectsRatio => 'Relación';

  @override
  String get effectsRatioHint =>
      'Cuánto bajan las partes fuertes. Con 4:1, 4 dB sobre el umbral quedan en 1 dB.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'Ataque';

  @override
  String get effectsAttackHint =>
      'Cómo de rápido baja un sonido fuerte; un ataque más lento deja pasar los golpes de batería.';

  @override
  String get effectsRelease => 'Liberación';

  @override
  String get effectsReleaseHint => 'Cómo de rápido suelta tras un sonido fuerte.';

  @override
  String get effectsCompressorSettingsNote =>
      'La cantidad de la casilla lo mezcla con el original. La ganancia de compensación es automática, así que suena igual de fuerte.';

  @override
  String get effectsEightDRateHint =>
      'Velocidad del giro alrededor de tu cabeza. A 0,1 Hz, una vuelta dura 10 s.';

  @override
  String get effectsEightDSync => 'Sincronizar al ritmo';

  @override
  String get effectsEightDSyncHint =>
      'Redondea la frecuencia para que cada vuelta dure compases completos de la canción.';

  @override
  String get effectsEightDSettingsNote =>
      'La cantidad de la casilla fija cuánto se mueve el sonido alrededor de tu cabeza. Mejor con auriculares.';

  @override
  String get effectsFilterType => 'Tipo';

  @override
  String get effectsFilterTypeHint =>
      'Paso bajo corta los agudos, paso alto corta los graves, paso banda deja solo el medio.';

  @override
  String get effectsHighPass => 'Paso alto';

  @override
  String get effectsBandPass => 'Paso banda';

  @override
  String get effectsResonance => 'Resonancia';

  @override
  String get effectsResonanceHint =>
      'Realza las frecuencias del corte, así el filtro suena más marcado.';

  @override
  String get effectsFilterSettingsNote =>
      'La cantidad de la casilla mueve el corte: más quita más.';

  @override
  String effectsAbove(String frequency) {
    return 'Por encima de $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'Velocidad del barrido.';

  @override
  String get effectsPhaserDepthHint => 'Alcance del barrido.';

  @override
  String get effectsPhaserFeedbackHint =>
      'Vuelve a introducir el barrido y el remolino resuena más.';

  @override
  String get effectsStages => 'Etapas';

  @override
  String get effectsStagesHint =>
      'Número de muescas del barrido; con más etapas, el remolino es más profundo.';

  @override
  String get effectsBeatQuarter => '¼ de pulso';

  @override
  String get effectsBeatHalf => '½ pulso';

  @override
  String get effectsBeatThreeQuarters => '¾ de pulso';

  @override
  String get effectsBeatOne => '1 pulso';

  @override
  String effectsSeconds(String value) {
    return '$value s';
  }

  @override
  String effectsMilliseconds(String value) {
    return '$value ms';
  }

  @override
  String effectsBelow(String frequency) {
    return 'Por debajo de $frequency';
  }

  @override
  String get effectsNone => 'Nada';

  @override
  String get effectsEndDark => 'Oscuro';

  @override
  String get effectsEndBright => 'Brillante';

  @override
  String get effectsEndSmall => 'Pequeño';

  @override
  String get effectsEndBig => 'Grande';

  @override
  String get effectsEndOneEcho => 'Un eco';

  @override
  String get effectsEndManyEchoes => 'Muchos ecos';

  @override
  String get effectsEndSlow => 'Lento';

  @override
  String get effectsEndFast => 'Rápido';

  @override
  String get effectsEndLight => 'Leve';

  @override
  String get effectsEndDeep => 'Profundo';

  @override
  String get effectsEndSoft => 'Suave';

  @override
  String get effectsEndMetallic => 'Metálico';

  @override
  String get effectsEndClear => 'Claro';

  @override
  String get effectsEndDull => 'Apagado';

  @override
  String get effectsEndSteady => 'Estable';

  @override
  String get effectsEndWobbly => 'Tembloroso';

  @override
  String get effectsEndClean => 'Limpio';

  @override
  String get effectsEndWarm => 'Cálido';

  @override
  String get effectsEndALot => 'Mucho';

  @override
  String get effectsEndGentle => 'Suave';

  @override
  String get effectsEndHard => 'Fuerte';

  @override
  String get effectsEndSmooth => 'Suave';

  @override
  String get effectsEndRinging => 'Resonante';

  @override
  String get effectsEndSharp => 'Marcado';

  @override
  String get soundTitle => 'Ecualizador';

  @override
  String soundPlayingOn(String output) {
    return 'Sonando en: $output';
  }

  @override
  String get soundOutputPhone => 'Altavoz del teléfono';

  @override
  String get soundOutputWired => 'Con cable';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'Salida que editar';

  @override
  String get soundChipPlayingNow => 'Sonando ahora';

  @override
  String get soundChipNotPlaying => 'Usa sus propios ajustes al conectarse';

  @override
  String get soundChipOptions => 'Mostrar opciones';

  @override
  String get soundNoteApplies => 'Los cambios se aplican al momento.';

  @override
  String soundNoteNewDevice(String output) {
    return '$output se usa aquí por primera vez, así que empieza sin cambios. Los cambios se aplican al momento.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output no tiene conexión ahora. Usa sus propios ajustes al conectarse.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output (Bluetooth) no tiene conexión ahora. Usa sus propios ajustes al conectarse.';
  }

  @override
  String get soundViewLabel => 'Vista del ecualizador';

  @override
  String get soundViewSimple => 'Simple';

  @override
  String get soundViewAdvanced => 'Avanzado';

  @override
  String get soundEqualizer => 'Ecualizador';

  @override
  String soundEqOn(String preset) {
    return 'Activado · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'Activado · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'Desactivado · el sonido suena sin cambios';

  @override
  String get soundPresetsLabel => 'Preajustes';

  @override
  String get soundPresetFlat => 'Plano';

  @override
  String get soundPresetBass => 'Más graves';

  @override
  String get soundPresetVocal => 'Voces';

  @override
  String get soundPresetTreble => 'Más agudos';

  @override
  String get soundPresetClassical => 'Clásica';

  @override
  String get soundPresetNight => 'Noche';

  @override
  String get soundPresetCustom => 'Personalizado';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset reemplazó tus puntos de Personalizado.';
  }

  @override
  String get soundSourceResponse => 'Respuesta';

  @override
  String soundSourceParametric(int count, int max) {
    return 'Paramétrico · $count de $max puntos';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'Quitar';

  @override
  String get soundBass => 'Graves';

  @override
  String get soundTreble => 'Agudos';

  @override
  String get soundPreamp => 'Preamplificación';

  @override
  String get soundPreampAuto => 'Auto';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption =>
      'La preamplificación baja todo el sonido para dejar margen a los realces. Auto la ajusta por ti.';

  @override
  String soundPointHint(int max) {
    return 'Toca el gráfico para añadir un punto (hasta $max). Arrastra un punto para moverlo. Pellízcalo para hacerlo más ancho o más estrecho.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'Punto $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'Eliminar punto $number';
  }

  @override
  String get soundWidth => 'Anchura (Q)';

  @override
  String get soundWidthWide => 'Ancho';

  @override
  String get soundWidthNarrow => 'Estrecho';

  @override
  String soundHertz(String value) {
    return '$value Hz';
  }

  @override
  String soundKilohertz(String value) {
    return '$value kHz';
  }

  @override
  String get soundAxisHertz => 'Hz';

  @override
  String soundAxisKilohertz(String value) {
    return '${value}k';
  }

  @override
  String get soundAxisZero => '0 dB';

  @override
  String get soundDistortsAbove => 'Distorsiona por encima';

  @override
  String get soundHeadroom => 'Margen';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · más ancho';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · más estrecho';
  }

  @override
  String get soundReleaseToRemove => 'Suelta para quitar';

  @override
  String soundMaxPoints(int max) {
    return 'Hasta $max puntos. Quita uno para añadir otro.';
  }

  @override
  String get soundPointRemoved => 'Punto quitado';

  @override
  String get soundClipTitle => 'Algunas canciones pueden distorsionar.';

  @override
  String soundClipBody(String amount) {
    return 'El limitador frenará los picos; o baja la preamplificación $amount dB.';
  }

  @override
  String get soundLowerPreamp => 'Bajar preamplificación';

  @override
  String soundPreampLowered(String value) {
    return 'Preamplificación bajada a $value dB';
  }

  @override
  String get soundFindHeadphones => 'Busca tus auriculares';

  @override
  String get soundFindHeadphonesSubtitle =>
      'AutoEq corrige el sonido de tu modelo. Funciona sin conexión.';

  @override
  String get soundAutoEqSpeakerNote => 'Solo para auriculares, no para el altavoz del teléfono.';

  @override
  String get soundHeadphoneCorrection => 'Corrección de auriculares';

  @override
  String get soundCorrectionRemoved => 'Corrección de auriculares quitada';

  @override
  String soundAutoEqOn(String output, String model) {
    return 'AutoEq activado para $output: $model';
  }

  @override
  String get soundLevelling => 'Nivelación de volumen';

  @override
  String get soundLevellingSubtitle =>
      'Hace que las canciones suaves y las fuertes suenen a un volumen parecido';

  @override
  String get soundTarget => 'Objetivo';

  @override
  String get soundTargetLabel => 'Volumen objetivo';

  @override
  String get soundTargetQuiet => 'Bajo';

  @override
  String get soundTargetNormal => 'Normal';

  @override
  String get soundTargetLoud => 'Alto';

  @override
  String get soundTargetCaption =>
      'LUFS es la unidad que indica lo fuerte que suena una canción de media.';

  @override
  String get soundSoftening => 'Suavizar partes fuertes';

  @override
  String get soundSofteningSubtitle => 'También iguala las partes fuertes dentro de una canción';

  @override
  String get soundFooter => 'Los cambios se guardan por separado para cada salida.';

  @override
  String get soundResetOutput => 'Restablecer esta salida';

  @override
  String soundResetDone(String output) {
    return '$output volvió a su sonido predeterminado';
  }

  @override
  String get soundForgetHint => 'Mantén pulsado un dispositivo Bluetooth para olvidarlo.';

  @override
  String get soundForgetDevice => 'Olvidar este dispositivo';

  @override
  String soundForgot(String output) {
    return 'Se olvidó $output y sus ajustes de sonido';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output está sonando, así que no se puede olvidar.';
  }

  @override
  String soundNewDevice(String output) {
    return 'Se conectó $output. Empieza sin cambios, con sus propios ajustes.';
  }

  @override
  String get soundCopySettings => 'Copiar ajustes';

  @override
  String soundCopyTitle(String output) {
    return 'Copiar ajustes a $output';
  }

  @override
  String get soundCopySubtitle =>
      'Ecualizador, corrección de auriculares y nivelación de volumen. Puedes cambiarlos después.';

  @override
  String get soundCopyEqOff => 'Ecualizador desactivado';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · Nivelación $target';
  }

  @override
  String soundCopied(String from, String to) {
    return 'Ajustes de $from copiados a $to';
  }

  @override
  String get soundSettingsLevelling => 'Nivelación de volumen';

  @override
  String get soundSettingsLevellingSubtitle =>
      'Hace que las canciones suaves y las fuertes suenen a un volumen parecido';

  @override
  String get soundSettingsGroup => 'Sonido';

  @override
  String autoEqSubtitle(String output) {
    return 'Corrige el sonido de tus auriculares para $output. Mediciones del proyecto AutoEq.';
  }

  @override
  String get autoEqSearchHint => 'Modelo de auriculares, p. ej. HD 600';

  @override
  String get autoEqSearchLabel => 'Buscar modelos de auriculares';

  @override
  String get autoEqPopular => 'Modelos populares';

  @override
  String get autoEqResults => 'Resultados';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filtros',
      one: '1 filtro',
    );
    return '$fit · medido por $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'Circumaurales';

  @override
  String get autoEqFitInEar => 'Intraurales';

  @override
  String get autoEqFitEarbud => 'De botón';

  @override
  String get autoEqApplied => 'Activo';

  @override
  String autoEqNoMatch(String query) {
    return 'Ningún auricular coincide con “$query”';
  }

  @override
  String get autoEqNoMatchHint => 'Revisa la ortografía o busca por la marca.';

  @override
  String autoEqShowingFirst(int count) {
    return 'Se muestran los primeros $count. Escribe más para acotar la lista.';
  }

  @override
  String get autoEqLoading => 'Cargando modelos de auriculares';

  @override
  String get autoEqLoadFailed => 'No se pudo cargar la lista de auriculares';

  @override
  String get autoEqCredit =>
      'AutoEq de Jaakko Pasanen (licencia MIT). Mediciones de oratory1990, crinacle y otros analistas.';

  @override
  String get playlistImportMenu => 'Importar playlist';

  @override
  String playlistImportedTitle(String name) {
    return 'Se importó “$name”';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$found de $total canciones encontradas',
      one: '$found de 1 canción encontrada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing canciones no están',
      one: '1 canción no está',
    );
    return '$_temp0. $_temp1 en este teléfono.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$found de $total canciones encontradas. Todas están',
      one: '$found de 1 canción encontrada. Está',
    );
    return '$_temp0 en este teléfono.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return 'Ya tienes una playlist llamada “$baseName”, así que esta es “$name”.';
  }

  @override
  String get playlistImportRename => 'Renombrar';

  @override
  String get playlistImportMissingHeader => 'No están en este teléfono';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'Quedan fuera de la playlist. Cópialas',
      one: 'Queda fuera de la playlist. Cópiala',
    );
    return '$_temp0 en tu carpeta Music y vuelve a importar el archivo.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'Cópialas',
      one: 'Cópiala',
    );
    return '$_temp0 en tu carpeta Music y vuelve a importar el archivo.';
  }

  @override
  String get playlistImportNothingTitle => 'No se importó nada';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Ninguna de las $total canciones de “$name” está en este teléfono.',
      one: 'La única canción de “$name” no está en este teléfono.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return 'No se pudo leer “$fileName”';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'Puede que el archivo esté dañado o vacío. No se creó ninguna playlist.';

  @override
  String get playlistImportDone => 'Listo';

  @override
  String get playlistImportOpen => 'Abrir playlist';

  @override
  String get playlistImportOk => 'Aceptar';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'Playlist';

  @override
  String get playlistImportFailed => 'No se pudo importar la playlist.';

  @override
  String get playlistImportTryAgain => 'Reintentar';

  @override
  String get backupSettingsGroup => 'Copia de seguridad';

  @override
  String get backupSettingsRowTitle => 'Hacer copia de playlists y ajustes';

  @override
  String get backupSettingsRowSubtitle => 'En una carpeta que puedes ver';

  @override
  String get backupSettingsRowFailed => 'La última copia falló. Toca para arreglarlo.';

  @override
  String get backupRestoreRowTitle => 'Restaurar desde una copia';

  @override
  String get backupPageTitle => 'Copia de seguridad';

  @override
  String get backupStatusSafeTitle => 'Hay copia de tus playlists y ajustes';

  @override
  String get backupStatusOffTitle => 'La copia automática está desactivada';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'Última copia: $when. Los archivos están en “$folder”, donde cualquier explorador de archivos puede verlos.';
  }

  @override
  String get backupStatusNoneTitle => 'Aún no hay copias';

  @override
  String get backupStatusNoneAutoBody =>
      'La app crea la primera sola cuando tengas una playlist, un favorito o una valoración.';

  @override
  String get backupStatusNoneNoFolderBody =>
      'Elige primero una carpeta de este teléfono. Tus copias se guardan ahí.';

  @override
  String get backupStatusNoneOffBody =>
      'La copia automática está desactivada. Haz una ahora para proteger tus playlists y ajustes.';

  @override
  String get backupStatusFailedTitle => 'La última copia falló';

  @override
  String backupStatusFailedBody(String folder) {
    return 'No se pudo hacer la copia. La app no puede guardar en “$folder”. Puede que se haya borrado la carpeta o sacado la tarjeta SD. Tus playlists y ajustes de este teléfono están bien.';
  }

  @override
  String get backupChooseFolder => 'Elegir carpeta';

  @override
  String get backupTryAgain => 'Reintentar';

  @override
  String get backupNow => 'Hacer copia ahora';

  @override
  String get backupNowBusy => 'Haciendo copia…';

  @override
  String get backupAutoHeader => 'Copia automática';

  @override
  String get backupAutoSwitch => 'Hacer copia automáticamente';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'Una vez al día, también con la app cerrada. Se conservan las últimas $count copias.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'Una vez a la semana, también con la app cerrada. Se conservan las últimas $count copias.';
  }

  @override
  String get backupAutoOffSubtitle => 'Desactivado. Usa “Hacer copia ahora” para crear una.';

  @override
  String get backupAutoNoFolderSubtitle => 'Empieza cuando elijas una carpeta';

  @override
  String get backupAutoOffNoFolderSubtitle => 'Desactivado';

  @override
  String get backupHowOften => 'Frecuencia';

  @override
  String get backupEveryDay => 'Cada día';

  @override
  String get backupEveryWeek => 'Cada semana';

  @override
  String get backupFolderSubtitle => 'Carpeta de copias';

  @override
  String get backupFolderCantSave => 'No se puede guardar aquí';

  @override
  String get backupFolderNone => 'Aún no hay carpeta elegida';

  @override
  String get backupFolderChange => 'Cambiar';

  @override
  String get backupFolderChoose => 'Elegir';

  @override
  String get backupHoldsHeader => 'Qué contiene una copia';

  @override
  String get backupHoldsPlaylists => 'Playlists';

  @override
  String get backupHoldsFavourites => 'Favoritos';

  @override
  String get backupHoldsRatings => 'Valoraciones';

  @override
  String get backupHoldsTagFixes => 'Correcciones de etiquetas';

  @override
  String get backupHoldsAnalysis => 'Análisis de canciones';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'Nada aún';

  @override
  String get backupAnalysisAddedNote =>
      'Se añade a las canciones que aún no están analizadas en este teléfono';

  @override
  String get backupAnalysisSomeNote =>
      'Las demás ya están analizadas, cambiadas o no están en este teléfono';

  @override
  String get backupAnalysisZeroNote =>
      'Las canciones ya están analizadas, cambiadas o no están en este teléfono';

  @override
  String get backupHoldsChords => 'Acordes';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'Nada aún';

  @override
  String get backupChordsAddedNote =>
      'Se añade a las canciones que aún no tienen acordes en este teléfono';

  @override
  String get backupChordsSomeNote =>
      'Las demás ya tienen acordes en este teléfono o no están en él';

  @override
  String get backupChordsZeroNote =>
      'Estas canciones ya tienen acordes en este teléfono o no están en él';

  @override
  String get backupHoldsSettings => 'Ajustes';

  @override
  String get backupHoldsAll => 'Todos';

  @override
  String get backupHoldsSounds => 'Tus sonidos';

  @override
  String get backupHoldsSoundsNote => 'Tus propios sonidos de EQ & FX';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sonidos',
      one: '1 sonido',
      zero: 'Ninguno',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'Tus progresiones de acordes';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count progresiones',
      one: '1 progresión',
      zero: 'Ninguna',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied => 'Tus archivos de música no se copian. Se quedan donde están.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · Antes de restaurar';
  }

  @override
  String get backupRecentHeader => 'Copias recientes';

  @override
  String backupRecentNone(String fileName) {
    return 'Las copias aparecen aquí, con nombres como $fileName.';
  }

  @override
  String backupFileDetails(String fileName, String size) {
    return '$fileName · $size';
  }

  @override
  String backupSizeKb(int kilobytes) {
    return '$kilobytes KB';
  }

  @override
  String backupSizeMb(String megabytes) {
    return '$megabytes MB';
  }

  @override
  String backupWhenToday(String time) {
    return 'Hoy, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'Ayer, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'hoy, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'ayer, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'Elige una copia y mira primero qué contiene';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return 'Copia guardada en $folder/$fileName';
  }

  @override
  String get backupNothingToSaveSnack =>
      'Aún no hay nada que copiar. Crea una playlist, añade un favorito o valora una canción primero.';

  @override
  String get backupUnchangedSnack =>
      'Nada cambió desde la última copia, así que no hizo falta un archivo nuevo.';

  @override
  String backupFailedSnack(String folder) {
    return 'No se pudo hacer la copia. La app no puede guardar en “$folder”.';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return 'Se muestran las copias de $folder';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'Las copias nuevas van a “$folder”. Las antiguas se quedan donde están.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'Las copias van a “$folder”';
  }

  @override
  String get backupRestoreIntro => 'Elige una copia. Verás qué contiene antes de que cambie nada.';

  @override
  String backupRestoreInFolder(String folder) {
    return 'En $folder';
  }

  @override
  String get backupChooseFile => 'Elegir un archivo de copia…';

  @override
  String get backupChooseFileSubtitle => 'De otra carpeta, o una copia de tu teléfono anterior';

  @override
  String backupRestoreNoneTitle(String folder) {
    return 'No hay copias en $folder';
  }

  @override
  String get backupRestoreNoneBody =>
      'Puede que una copia de tu teléfono anterior esté en otra carpeta, como Download.';

  @override
  String get backupRestoreNoFolderTitle => 'Aún no hay carpeta de copias elegida';

  @override
  String get backupRestoreNoFolderBody =>
      'Elige la carpeta donde están tus copias o un archivo de copia.';

  @override
  String backupRestoreListFailed(String folder) {
    return 'La app no puede abrir $folder';
  }

  @override
  String get backupChangeFolder => 'Cambiar carpeta';

  @override
  String get backupRestoreListFailedBody => 'Elige en su lugar un archivo de copia.';

  @override
  String get backupRestoreConfirmTitle => '¿Restaurar esta copia?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'Esto reemplaza tus playlists, favoritos, valoraciones, correcciones de etiquetas y ajustes actuales.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'Esto reemplaza tus playlists, favoritos, valoraciones, correcciones de etiquetas, ajustes y sonidos propios de EQ & FX actuales.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'Esto reemplaza tus playlists, favoritos, valoraciones, correcciones de etiquetas, ajustes, sonidos propios de EQ & FX y progresiones de acordes propias actuales.';

  @override
  String get backupRestoreWarningRest =>
      'Tus archivos de música no se tocan. Antes, la app guarda una copia de cómo está todo ahora, para que puedas volver atrás.';

  @override
  String get backupCancel => 'Cancelar';

  @override
  String get backupRestoreAction => 'Restaurar';

  @override
  String get backupRestoring => 'Restaurando…';

  @override
  String get backupWrongNotBackupTitle => 'Esto no es una copia de esta app';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '“$fileName” no tiene playlists ni ajustes que esta app pueda leer.';
  }

  @override
  String get backupWrongDamagedTitle => 'Esta copia está dañada';

  @override
  String backupWrongDamagedBody(String fileName) {
    return 'No se puede abrir “$fileName”. Puede que se haya cortado al copiarlo.';
  }

  @override
  String get backupWrongNewerTitle => 'Esta copia es de una versión más nueva de la app';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'Actualiza la app y vuelve a probar con “$fileName”.';
  }

  @override
  String get backupNothingChangedTitle => 'No se cambió nada';

  @override
  String get backupNothingChangedBody =>
      'Tus playlists, favoritos, valoraciones, notas, correcciones de etiquetas, ajustes, sonidos propios de EQ & FX y progresiones de acordes propias siguen como estaban.';

  @override
  String get backupChooseAnother => 'Elegir otro';

  @override
  String get backupOk => 'Aceptar';

  @override
  String backupOpenFailedSnack(String fileName) {
    return 'No se pudo abrir $fileName. Inténtalo de nuevo.';
  }

  @override
  String get backupRestoreFailedSnack => 'No se pudo restaurar. No se cambió nada.';

  @override
  String get backupDoneTitle => 'Copia restaurada';

  @override
  String backupDoneFrom(String when, String fileName) {
    return 'De $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'Lo que se recuperó';

  @override
  String get backupDoneMusicNotTouched => 'Tus archivos de música no se tocaron.';

  @override
  String get backupDoneFoldersNotInBackup =>
      'Tu selección de carpetas de música no está en las copias. Puedes revisarla en Ajustes › Carpetas de música.';

  @override
  String get backupUndoRestore => 'Deshacer restauración';

  @override
  String get backupDone => 'Listo';

  @override
  String get backupUndoFailedSnack => 'No se pudo deshacer la restauración';

  @override
  String get backupUndoneSnack => 'Todo volvió a como estaba antes de restaurar';

  @override
  String get backupUndoneAnalysisStaysSnack =>
      'Todo volvió a como estaba. El análisis de canciones se conserva.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'Todo volvió a como estaba. El análisis de canciones y los acordes se conservan.';

  @override
  String get backupUndoneChordsStaySnack => 'Todo volvió a como estaba. Los acordes se conservan.';

  @override
  String get backupMissingHeader => 'No están en este teléfono';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones de la copia no están en este teléfono. Sus datos quedaron fuera:',
      one: '1 canción de la copia no está en este teléfono. Sus datos quedaron fuera:',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'Canciones en playlists';

  @override
  String get backupMissingPlays => 'Reproducciones';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'Ver las $count';
  }

  @override
  String get tagEditorMenuItem => 'Editar etiquetas';

  @override
  String get tagEditorEditAlbum => 'Editar etiquetas';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editar etiquetas de las $count canciones',
      one: 'Editar etiquetas de esta canción',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'Editar etiquetas';

  @override
  String tagEditorTitleMany(int count) {
    return 'Editar $count canciones';
  }

  @override
  String get tagEditorSave => 'Guardar';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'Canciones elegidas';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'Ver las $count canciones';
  }

  @override
  String get tagEditorShowFewer => 'Ver menos';

  @override
  String get tagEditorBackupNoteTitle => 'Se guarda una copia';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'Antes de cambiar ningún archivo, las etiquetas antiguas se copian en “$folder”. También puedes deshacer justo después de guardar.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'Antes de cambiar ningún archivo, las etiquetas antiguas se copian en tu carpeta de copias. Eliges esa carpeta al guardar. También puedes deshacer justo después de guardar.';

  @override
  String get tagEditorTagsHeader => 'Etiquetas';

  @override
  String get tagEditorFieldTitle => 'Título';

  @override
  String get tagEditorFieldArtist => 'Artista';

  @override
  String get tagEditorFieldAlbum => 'Álbum';

  @override
  String get tagEditorFieldAlbumArtist => 'Artista del álbum';

  @override
  String get tagEditorFieldGenre => 'Género';

  @override
  String get tagEditorFieldYear => 'Año';

  @override
  String get tagEditorFieldTrackNumber => 'Número de pista';

  @override
  String get tagEditorChanged => 'Cambiado';

  @override
  String tagEditorRevert(String field) {
    return 'Deshacer el cambio en $field';
  }

  @override
  String tagEditorWas(String value) {
    return 'Antes: “$value”';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Para las $count canciones',
      two: 'Para las dos canciones',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Distinto en cada canción: $values. Escribe para poner un mismo valor a las $count.',
      two: 'Distinto en cada canción: $values. Escribe para poner un mismo valor a las dos.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown y $count más';
  }

  @override
  String tagEditorQuoted(String value) {
    return '“$value”';
  }

  @override
  String get tagEditorEmptyValue => '(vacío)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada canción conserva su título. Escribe solo para dar el mismo a las $count.',
      two: 'Cada canción conserva su título. Escribe solo para dar el mismo a las dos.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'Conservar valores distintos';

  @override
  String get tagEditorNoYear => 'Sin año';

  @override
  String get tagEditorNoTrackNumber => 'Sin número de pista';

  @override
  String get tagEditorTrackKeepsOwn => 'Cada canción conserva el suyo';

  @override
  String tagEditorTrackNow(String values) {
    return 'Ahora: $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'Ahora: $values ($count sin número).';
  }

  @override
  String get tagEditorTrackAlone => 'Para cambiar un número de pista, edita esa canción sola.';

  @override
  String get tagEditorEmpty => 'Vacío';

  @override
  String get tagEditorYearError => 'Escribe un año de 4 cifras, como 2016';

  @override
  String get tagEditorTrackNumberError => 'Escribe un número de pista, como 3 o 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return '¿Quitar “$part” del título?';
  }

  @override
  String get tagEditorRemove => 'Quitar';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'Parecen $count artistas. ¿Separarlos para que cada uno tenga su página de artista?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'Parecen $count géneros. ¿Separarlos?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'Es solo una sugerencia: algunos nombres llevan coma, & o /, como AC/DC o Earth, Wind & Fire.';

  @override
  String get tagEditorSplitGenresNote =>
      'Es solo una sugerencia: algunos géneros llevan / o &, como R&B o Drum & Bass.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return 'Separar en $count artistas';
  }

  @override
  String get tagEditorSplit => 'Separar';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones tienen más de un artista en un solo nombre, como “$example”.',
      one: '1 canción tiene más de un artista en un solo nombre, como “$example”.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones tienen más de un género en un solo nombre, como “$example”.',
      one: '1 canción tiene más de un género en un solo nombre, como “$example”.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'Separar cada una';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se separarán los artistas de $count canciones.',
      one: 'Se separarán los artistas de 1 canción.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se separarán los géneros de $count canciones.',
      one: 'Se separarán los géneros de 1 canción.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'No separar';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'Artistas · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'Géneros · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'Se guardan como $count artistas distintos en el archivo.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'Se guardan como $count géneros distintos en el archivo.';
  }

  @override
  String get tagEditorJoin => 'Unir en un solo nombre';

  @override
  String get tagEditorAiNote =>
      'Las etiquetas de IA (estilo, ánimo, instrumentos, idioma) no se editan aquí. Toca una en Sonando ahora › Información de la canción y usa “¿Está mal?”.';

  @override
  String get tagEditorDiscardTitle => '¿Descartar tus cambios?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los cambios de $count canciones no se han guardado. Los archivos quedan como están.',
      one: 'Los cambios de esta canción no se han guardado. Los archivos quedan como están.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'Seguir editando';

  @override
  String get tagEditorDiscard => 'Descartar';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Guardar cambios en $count archivos?',
      one: '¿Guardar cambios en este archivo?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count ya coinciden';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones elegidas',
      one: '1 canción elegida',
    );
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return 'Separar en $count: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'Unido de nuevo en un nombre: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'Separar en artistas distintos';

  @override
  String get tagEditorSplitSeparateGenres => 'Separar en géneros distintos';

  @override
  String get tagEditorRemoved => 'Quitado';

  @override
  String get tagEditorBackedUpFirst => 'Primero se copian las etiquetas antiguas';

  @override
  String tagEditorBackedUpTo(String path) {
    return 'En $path. Tus correcciones de etiquetas de IA no cambian.';
  }

  @override
  String get tagEditorCancel => 'Cancelar';

  @override
  String tagEditorSaveFiles(int count) {
    return 'Guardar $count archivos';
  }

  @override
  String get tagEditorSaving => 'Guardando…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return 'Guardando $done de $total archivos…';
  }

  @override
  String get tagEditorSavedOne => 'Guardado. Hay copia de las etiquetas antiguas.';

  @override
  String tagEditorSavedMany(int count) {
    return 'Se guardaron $count archivos. Hay copia de las etiquetas antiguas.';
  }

  @override
  String get tagEditorUndoneOne => 'Deshecho. El archivo vuelve a tener sus etiquetas antiguas.';

  @override
  String tagEditorUndoneMany(int count) {
    return 'Deshecho. $count archivos vuelven a tener sus etiquetas antiguas.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Deshecho en $done de $total archivos. Los demás conservan sus etiquetas nuevas.',
      one: 'Deshecho en $done de $total archivos. El otro conserva sus etiquetas nuevas.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudo deshacer. Los archivos conservan sus etiquetas nuevas.',
      one: 'No se pudo deshacer. El archivo conserva sus etiquetas nuevas.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total canciones',
      one: '1 canción',
    );
    return 'Guardadas $saved de $_temp0';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no se pudieron cambiar, así que quedaron como estaban.',
      one: '1 no se pudo cambiar, así que quedó como estaba.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'No se cambió ninguna canción';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudo cambiar ninguna de las $count canciones. Quedaron como estaban.',
      one: 'No se pudo cambiar esta canción. Quedó como estaba.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'No se pudieron cambiar';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hay copia de las etiquetas antiguas de las $count canciones guardadas',
      one: 'Hay copia de las etiquetas antiguas de la canción guardada',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return 'En $path. Deshacer las recupera.';
  }

  @override
  String get tagEditorOk => 'Aceptar';

  @override
  String get tagEditorNoFolderTitle => 'Elige primero una carpeta de copias';

  @override
  String get tagEditorNoFolderBody =>
      'Las etiquetas antiguas se copian ahí antes de cambiar ningún archivo, para que puedas recuperarlas.';

  @override
  String get tagEditorFolderFailedTitle => 'No se pudieron copiar las etiquetas antiguas';

  @override
  String get tagEditorFolderFailedBody =>
      'No se cambió nada. No se puede usar la carpeta de copias. Elige otra carpeta y vuelve a guardar.';

  @override
  String get tagEditorChooseFolder => 'Elegir carpeta';

  @override
  String tagEditorProblemFileType(String type) {
    return 'Archivo $type. La app no puede escribir etiquetas en este tipo de archivo.';
  }

  @override
  String get tagEditorProblemStorage => 'En la tarjeta SD, que esta app no puede modificar.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'Este teléfono usa Android 10 o anterior. La app puede cambiar archivos a partir de Android 11.';

  @override
  String get tagEditorProblemSpace =>
      'No hay espacio libre suficiente en el teléfono para cambiar este archivo con seguridad.';

  @override
  String get tagEditorProblemAccess => 'No permitiste que la app cambiara este archivo.';

  @override
  String get tagEditorProblemNotFound =>
      'El archivo ya no está. Puede que se haya movido o eliminado.';

  @override
  String get tagEditorProblemRead => 'No se pudieron leer las etiquetas del archivo.';

  @override
  String get tagEditorProblemWrite => 'Falló la escritura de las etiquetas nuevas.';

  @override
  String get tagEditorProblemVerify => 'Las etiquetas nuevas no se leyeron como se esperaba.';

  @override
  String tagEditorProblemRestore(String path) {
    return 'Falló la escritura y no se pudo restaurar el archivo anterior. La canción anterior está en $path.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'Falló la escritura y no se pudo restaurar el archivo anterior. La app conserva la canción anterior y pedirá restaurarla la próxima vez que se abra.';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'La app se cerró mientras guardaba esta canción, y la canción aún no se ha restaurado.';

  @override
  String get tagEditorFieldLyrics => 'Letra';

  @override
  String get tagEditorLyricsHeader => 'Letra';

  @override
  String get tagEditorNoLyrics => 'Sin letra. Escríbela o pégala aquí.';

  @override
  String get tagEditorKeepEachLyrics => 'Conservar la letra de cada canción';

  @override
  String get tagEditorLyricsHelp => 'Texto sin formato, guardado dentro del archivo de música.';

  @override
  String get tagEditorLyricsFileWins =>
      'Se guarda dentro del archivo de música. Suzu muestra el archivo .lrc de esta canción en lugar de este texto.';

  @override
  String get tagEditorTimedLyricsWin =>
      'Se guarda dentro del archivo de música. Suzu muestra la letra sincronizada de esta canción en lugar de este texto.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$count de $total canciones tienen letra. Escribe para reemplazarla en las $total.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Letra nueva, $count líneas',
      one: 'Letra nueva, 1 línea',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'Carátula';

  @override
  String get tagEditorFieldCover => 'Carátula';

  @override
  String get tagEditorCoverInFile => 'Carátula del archivo';

  @override
  String get tagEditorCoverInFileBody => 'La imagen guardada dentro de la canción';

  @override
  String get tagEditorNoCoverInFile => 'El archivo no tiene carátula';

  @override
  String get tagEditorNoCoverInFileBody => 'La app muestra una carátula predeterminada';

  @override
  String get tagEditorKeepEachCover => 'Conservar la carátula de cada canción';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$count de $total canciones tienen una';
  }

  @override
  String get tagEditorChooseImage => 'Elegir una imagen…';

  @override
  String get tagEditorChooseImageBody => 'De tus fotos';

  @override
  String get tagEditorImagePicked => 'Elegida de tus fotos';

  @override
  String get tagEditorRemoveCover => 'Quitar la carátula';

  @override
  String get tagEditorRemoveCoverBody => 'Se muestra la carátula predeterminada';

  @override
  String get tagEditorNewCover => 'Imagen nueva';

  @override
  String get tagEditorCoverRemoved => 'Quitada. Se muestra la carátula predeterminada.';

  @override
  String get trimSongMenu => 'Recortar canción';

  @override
  String get trimSongTitle => 'Recortar canción';

  @override
  String get trimSongSave => 'Guardar';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint =>
      'Arrastra los dos controles para elegir la parte que se queda. Pellizca para acercar.';

  @override
  String get trimSongReading => 'Leyendo la canción…';

  @override
  String get trimSongWaveformFailed => 'No se pudo leer el sonido de esta canción.';

  @override
  String get trimSongWaveformFailedBody =>
      'Puede que el archivo esté dañado. La canción sigue sonando como antes.';

  @override
  String get trimSongTryAgain => 'Reintentar';

  @override
  String trimSongUnsupported(String type) {
    return 'Aún no se pueden recortar archivos $type.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'Este archivo $type no se puede recortar.';
  }

  @override
  String get trimSongUnsupportedBody =>
      'La mayoría de las canciones MP3, WAV, M4A, FLAC, OGG y Opus se pueden recortar.';

  @override
  String get trimSongAndroidTooOld => 'Para recortar canciones se necesita Android 11 o posterior.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'Este teléfono usa Android $version. La canción sigue sonando como antes.';
  }

  @override
  String get trimSongStartHandle => 'Inicio de la parte que se queda';

  @override
  String get trimSongEndHandle => 'Final de la parte que se queda';

  @override
  String trimSongStartValue(String time) {
    return 'Inicio $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'Final $time';
  }

  @override
  String get trimSongPlayFromView => 'Reproducir desde el centro de la parte visible';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '1 segundo',
    );
    return 'Mover la parte que se queda $_temp0 antes';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '1 segundo',
    );
    return 'Mover la parte que se queda $_temp0 después';
  }

  @override
  String get trimSongZoomOut => 'Alejar';

  @override
  String get trimSongZoomIn => 'Acercar';

  @override
  String get trimSongInView => 'Parte visible de la canción';

  @override
  String trimSongRange(String start, String end) {
    return 'De $start a $end';
  }

  @override
  String get trimSongStart => 'Inicio';

  @override
  String get trimSongEnd => 'Final';

  @override
  String get trimSongNewLength => 'Nueva duración';

  @override
  String trimSongOldLength(String length) {
    return 'antes $length';
  }

  @override
  String get trimSongPlay => 'Reproducir';

  @override
  String trimSongPlayLast(int seconds) {
    return 'Reproducir los últimos $seconds s';
  }

  @override
  String get trimSongStop => 'Detener';

  @override
  String get trimSongTapTip => 'Toca dentro de la parte que se queda para reproducir desde ahí.';

  @override
  String get trimSongFineTune => 'Ajuste fino';

  @override
  String trimSongStepBack(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '−$secondsString s';
  }

  @override
  String trimSongStepForward(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '+$secondsString s';
  }

  @override
  String trimSongStartEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '1 segundo',
    );
    return 'Mover el inicio $_temp0 antes';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '1 segundo',
    );
    return 'Mover el inicio $_temp0 después';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '1 segundo',
    );
    return 'Mover el final $_temp0 antes';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '1 segundo',
    );
    return 'Mover el final $_temp0 después';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return '¿Recortar “$title” a $length?';
  }

  @override
  String get trimSongConfirmBody => 'Las partes recortadas se quitan del archivo para siempre.';

  @override
  String get trimSongKeeps => 'Se queda';

  @override
  String get trimSongLength => 'Duración';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'Cancelar';

  @override
  String get trimSongConfirmCut => 'Recortar y guardar';

  @override
  String get trimSongTrimming => 'Recortando…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return 'Se recortó “$title” · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return 'No se pudo recortar “$title”.';
  }

  @override
  String get trimSongFileUnchanged => 'El archivo no se cambió.';

  @override
  String get trimSongNoSpace =>
      'No hay espacio libre suficiente en el teléfono para recortar esta canción con seguridad.';

  @override
  String trimSongRestoreFailed(String path) {
    return 'Falló la escritura y no se pudo restaurar el archivo anterior. La canción anterior está en $path.';
  }

  @override
  String get trimSongRestoreKept =>
      'Falló la escritura y no se pudo restaurar el archivo anterior. La app conserva la canción anterior y pedirá restaurarla la próxima vez que se abra.';

  @override
  String get trimSongBrokenEarlier =>
      'La app se cerró mientras guardaba esta canción, y la canción aún no se ha restaurado.';

  @override
  String songRescueTitle(String title) {
    return 'La app se cerró mientras guardaba “$title”';
  }

  @override
  String get songRescueBody =>
      'El archivo de la canción quedó cortado. La app aún tiene la canción completa como estaba antes.';

  @override
  String get songRescuePutBack => 'Restaurar la canción';

  @override
  String get songRescuePuttingBack => 'Restaurando…';

  @override
  String get songRescueNotNow => 'Ahora no';

  @override
  String songRescueDone(String title) {
    return '“$title” está como antes';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '“$title” está como antes. El archivo que estaba en su lugar está en $path.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return 'No se pudo restaurar “$title”';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '“$title” está guardada en otra carpeta';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'No pudo volver a su lugar anterior. La canción completa está en $path.';
  }

  @override
  String get songRescueCopyKept =>
      'La app conserva la canción anterior y volverá a preguntar la próxima vez que se abra.';

  @override
  String songRescueOtherFileAt(String path) {
    return 'El archivo que estaba en su lugar está en $path.';
  }

  @override
  String get songRescueOk => 'Aceptar';

  @override
  String get trimSongOk => 'Aceptar';

  @override
  String get whatsNewTitle => 'Novedades';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'Versión $version';
  }

  @override
  String get whatsNewPromiseTitle => 'Nuestra promesa: ninguna actualización quita funciones';

  @override
  String get whatsNewPromiseBody =>
      'Los grandes rediseños siempre son tu elección, y tu diseño actual se mantiene hasta que cambies.';

  @override
  String whatsNewVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get whatsNewFooter => 'Aquí aparecen todas las versiones, con lo que cambió.';

  @override
  String get settingsGroupCar => 'Coche y Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Empezar a reproducir al conectar Bluetooth';

  @override
  String get batteryStillStopsTitle => '¿Se sigue parando? Ver los pasos';

  @override
  String get batteryStillStopsSubtitle =>
      'Xiaomi y otros teléfonos tienen su propio ahorro de batería';

  @override
  String get deleteFromPhone => 'Eliminar del teléfono';

  @override
  String deleteConfirmTitleOne(String title) {
    return '¿Eliminar “$title”?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count canciones?',
      one: '¿Eliminar esta canción?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Van a la papelera del teléfono. Puedes deshacerlo.',
      one: 'Va a la papelera del teléfono. Puedes deshacerlo.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'Cancelar';

  @override
  String get deleteUndoDeleted => 'Eliminada';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '“$title”';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => 'En la papelera durante 30 días';

  @override
  String deleteUndoStrip(String title) {
    return 'Se eliminó “$title”';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'Deshacer: recuperar $what';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '“$title” se movió a la papelera del teléfono. Botón Deshacer disponible.';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count canciones se movieron a la papelera del teléfono. Botón Deshacer disponible.';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deshacer cerrado. Las canciones se quedan en la papelera del teléfono.',
      one: 'Deshacer cerrado. La canción se queda en la papelera del teléfono.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return 'Se recuperó “$title”';
  }

  @override
  String deleteRestoredMany(int count) {
    return 'Se recuperaron $count canciones';
  }

  @override
  String get deleteNeedsAndroid11 => 'Para eliminar canciones se necesita Android 11 o posterior.';

  @override
  String selectionCount(int count) {
    return '$count seleccionadas';
  }

  @override
  String get selectionNone => 'Seleccionar canciones';

  @override
  String get selectionClose => 'Cerrar selección';

  @override
  String get selectionSelectAll => 'Seleccionar todo';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seleccionar las $count canciones de esta lista',
      one: 'Seleccionar la canción de esta lista',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'Quitar selección';

  @override
  String get selectionDeselectAllLabel => 'Quitar la selección de todas las canciones';

  @override
  String get selectionTopBarLabel => 'Canciones seleccionadas';

  @override
  String get selectionActionsLabel => 'Acciones para las canciones seleccionadas';

  @override
  String get selectionAddToPlaylist => 'Añadir a una playlist';

  @override
  String get selectionDelete => 'Eliminar';

  @override
  String get selectionRemove => 'Quitar';

  @override
  String get selectionMore => 'Más';

  @override
  String addManyTitle(int count) {
    return 'Añadir $count canciones a…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second y $more más';
  }

  @override
  String addManyNewHint(int count) {
    return 'Ponle nombre y estas $count canciones entran primero';
  }

  @override
  String addManyAllIn(int count) {
    return 'Las $count ya están';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return 'Ya están $inCount de $count';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'añadieron $count canciones',
      one: 'añadió 1 canción',
    );
    return 'Se $_temp0 a $name';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'añadieron $count canciones',
      one: 'añadió 1 canción',
    );
    return 'Se $_temp0 a $name · $already ya estaban';
  }

  @override
  String addManyNameSubtitle(int count) {
    return 'Las $count canciones que elegiste entran primero.';
  }

  @override
  String get addToPlaylistPick => 'Elige una playlist';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return 'Añadir a $_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return 'Quitar de $_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => 'Guardar cambios';

  @override
  String addToPlaylistAdded(String where) {
    return 'Añadida a $where';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return 'Quitada de $where';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '“$name”';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first y $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count playlists';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return 'No se pudo reproducir “$title”, así que se omitió.';
  }

  @override
  String playerSongFailed(String title) {
    return 'No se pudo reproducir “$title”.';
  }

  @override
  String get playerSongFailedNoTitleSkipped =>
      'No se pudo reproducir una canción, así que se omitió.';

  @override
  String get playerSongFailedNoTitle => 'No se pudo reproducir esta canción.';

  @override
  String get openedFileListName => 'Archivo abierto';

  @override
  String openedFileFailed(String name) {
    return 'No se pudo abrir “$name”.';
  }

  @override
  String get openedFileFailedNoName => 'No se pudo abrir este archivo.';

  @override
  String get nowPlayingStyleUnsure => 'No está claro';

  @override
  String get lyricsWithChords => 'Con acordes';

  @override
  String get chordsTitle => 'Acordes';

  @override
  String get chordsAnalysingFast => 'Analizando la canción con acordes Rápidos…';

  @override
  String get chordsAnalysingDetailed => 'Analizando la canción con acordes Detallados…';

  @override
  String get chordsAnalysingText =>
      'Los acordes rápidos tardan unos segundos, o unos minutos en una canción muy larga. Se guardan para esta canción, así no tienes que repetirlo. Puedes seguir escuchando.';

  @override
  String get chordsAnalysingDetailedText =>
      'Los acordes detallados tardan más o menos lo que dura la canción. Se guardan para esta canción, así no tienes que repetirlo. Puedes seguir escuchando.';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => 'Detener';

  @override
  String get chordsUseFast => 'Usar Rápidos en esta canción';

  @override
  String get chordsNotAnalysed => 'Esta canción aún no está analizada';

  @override
  String get chordsAnalyse => 'Analizar canción';

  @override
  String get chordsNone => 'No se detectaron acordes';

  @override
  String get chordsNoneText => 'Puede pasar con voz hablada, batería o ruido.';

  @override
  String get chordsFailed => 'No se pudo analizar esta canción';

  @override
  String get chordsAiNote => 'Detectados por IA. Algunos acordes pueden estar mal.';

  @override
  String get chordsAiNoteShort => 'Detectados por IA, pueden estar mal.';

  @override
  String get chordsGetDetailed => 'Obtener los detallados';

  @override
  String get chordsDetailedFailed => 'Los acordes detallados no funcionaron.';

  @override
  String get chordsDetailedWaiting => 'Los acordes detallados esperan a otra canción…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'Acordes detallados… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'Acordes rápidos… $progress';
  }

  @override
  String get chordsDetailedReady => 'Los acordes detallados están listos';

  @override
  String get chordsShowDetailed => 'Ver';

  @override
  String get chordsModelFast => 'Rápidos';

  @override
  String get chordsModelFastText =>
      'Usa un modelo pequeño, ChordMini BTC. Acordes básicos (M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => 'Detallados';

  @override
  String get chordsModelDetailedText =>
      'Usa un modelo más grande, Tsumugi Chords. Conoce más tipos de acordes, como C/E, add y alt. Tarda unos minutos por canción.';

  @override
  String chordsModelChip(String model) {
    return 'Acordes $model. Cambiar para esta canción';
  }

  @override
  String get chordsOfThisSong => 'Acordes de esta canción';

  @override
  String get chordProgression => 'Progresión de acordes';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Progresión Axis',
      'fifties': 'Progresión de los 50',
      'komuro': 'Progresión Komuro',
      'turnaround': 'Turnaround',
      'circleOfFifths': 'Círculo de quintas',
      'twoFiveOne': 'Dos-cinco-uno',
      'threeChords': 'Truco de los tres acordes',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Progresión Just the Two of Us',
      'andalusian': 'Cadencia andaluza',
      'canon': 'Canon de Pachelbel',
      'mixolydian': 'Vamp mixolidio',
      'twelveBarBlues': 'Blues de 12 compases',
      'hopscotch': 'Progresión Hopscotch',
      'marioCadence': 'Cadencia de Mario',
      'junjo': 'Progresión Junjo',
      'ragtime': 'Progresión ragtime',
      'backdoor': 'Progresión backdoor',
      'dameronTurnaround': 'Turnaround de Tadd Dameron',
      'coltraneChanges': 'Cambios de Coltrane',
      'minorTwoFiveOne': 'Dos-cinco-uno menor',
      'aeolianShuttle': 'Vaivén eólico',
      'lament': 'Lamento',
      'extendedPlagal': 'Progresión plagal extendida',
      'minorBlues': 'Blues menor',
      'eightBarBlues': 'Blues de 8 compases',
      'sixteenBarBlues': 'Blues de 16 compases',
      'cityPopDescent': 'Descenso city pop',
      'stepwiseDescent': 'Descenso por grados',
      'plagalSigh': 'Suspiro plagal',
      'creep': 'Progresión Creep',
      'lydianCadence': 'Cadencia lidia',
      'chromaticDescent': 'Descenso cromático',
      'risingSun': 'Progresión Rising Sun',
      'folia': 'La Folía',
      'romanesca': 'Romanesca',
      'passamezzoAntico': 'Passamezzo antico',
      'neapolitanCadence': 'Cadencia napolitana',
      'tritoneTwoFiveOne': 'Sustitución tritonal',
      'tritoneTurnaround': 'Turnaround tritonal',
      'aTrain': 'Progresión A Train',
      'minorTurnaround': 'Turnaround menor',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordProgressionLine(String numbers, String name) {
    return '$numbers · $name';
  }

  @override
  String chordProgressionSpoken(String numbers) {
    return 'Progresión de acordes: $numbers';
  }

  @override
  String get chordProgressionTwo => 'En esta canción se repiten dos bucles.';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'Solo detectada con los acordes $model';
  }

  @override
  String get chordProgressionPlaying => 'Sonando ahora';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partes · toca una para escucharla',
      one: '1 parte · tócala para escucharla',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partes · toca una para reproducir esta canción',
      one: '1 parte · tócala para reproducir esta canción',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partes',
      one: '1 parte',
    );
    return 'Dónde suena en la canción, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return 'Sonando desde $time';
  }

  @override
  String progressionPlayFrom(String time) {
    return 'Reproducir desde $time';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'Reproducir esta canción desde $time';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return 'Reproduciendo ‘$title’ desde $time';
  }

  @override
  String get chordProgressionNoName => 'Sin nombre';

  @override
  String get progressionYours => 'Tuya';

  @override
  String get progressionAll => 'Todas las progresiones de acordes';

  @override
  String chordProgressionText(String key, String note) {
    return 'Cada número es un grado de la escala de $key, así que 1 es $note.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression (en $key)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'Los acordes encajan mejor en esta tonalidad que en la de la canción ($key).';
  }

  @override
  String get chordProgressionNone => 'No se detectaron acordes repetidos en esta canción.';

  @override
  String get chordProgressionNotAnalysed =>
      'Los acordes de esta canción aún no están analizados. Su progresión aparece cuando lo estén.';

  @override
  String get chordProgressionOpenChords => 'Abrir Acordes';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solo pueden coincidir tus $count canciones con acordes.',
      one: 'Solo puede coincidir tu canción con acordes.',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solo pueden coincidir las $count canciones de aquí con acordes.',
      one: 'Solo puede coincidir la canción de aquí con acordes.',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'Aún no hay canciones con acordes. Reproduce una canción y abre Acordes en Sonando ahora. Cuando sus acordes estén listos, sus progresiones aparecerán aquí.';

  @override
  String get progressionNoChordsHere =>
      'Aún no hay canciones con acordes en esta playlist. Reproduce una canción y abre Acordes en Sonando ahora. Cuando sus acordes estén listos, sus progresiones aparecerán aquí.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solo tus $count canciones con acordes',
      one: 'Solo tu canción con acordes',
    );
    return 'Como 1-5-6-4 · progresión Axis. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'Aún no hay canciones con acordes. Reproduce una canción y abre Acordes en Sonando ahora. Cuando sus acordes estén listos, podrás usar esta regla.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs Cada número es un grado de la escala.';
  }

  @override
  String get progressionsAbout => 'Acerca de las progresiones de acordes';

  @override
  String get progressionCommonLoop => 'Bucle común';

  @override
  String get progressionAddOwn => 'Añadir tu propia progresión';

  @override
  String progressionEditOwn(String name) {
    return 'Editar $name';
  }

  @override
  String get progressionEditOwnAll => 'Añadir o editar tus progresiones';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No hay progresiones conocidas en las $count canciones con acordes.',
      one: 'No hay progresiones conocidas en la canción con acordes.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'Suzu aún está calculando las progresiones de acordes de tus canciones, así que en un momento pueden coincidir más.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Suzu no pudo calcular las progresiones de acordes de $_temp0, así que puede que falten canciones aquí. Lo intentará de nuevo la próxima vez que abras la app.';
  }

  @override
  String get progressionUnknownRule =>
      'Esta versión de Suzu no conoce la progresión de acordes de las reglas. Actualiza Suzu o elige otra.';

  @override
  String get progressionDeletedRule =>
      'Se eliminaron todas las progresiones de acordes de la regla, así que ninguna canción coincide. Elige otra.';

  @override
  String get progressionDeletedFilter =>
      'Se eliminaron todas las progresiones de acordes que elegiste, así que ninguna canción coincide.';

  @override
  String get progressionDeleted => 'Progresión eliminada';

  @override
  String progressionMajorStep(String step) {
    return '$step mayor';
  }

  @override
  String progressionMinorStep(String step) {
    return '$step menor';
  }

  @override
  String get progressionUnknown => 'Progresión desconocida';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'Trabajando en esta canción… $progress';
  }

  @override
  String get chordsWaitingForSong => 'Esperando a otra canción…';

  @override
  String get chordsModelFailed => 'No funcionó. Toca para reintentar.';

  @override
  String get chordsForEverySong => 'Para todas las canciones';

  @override
  String get chordsDetail => 'Detalle de acordes';

  @override
  String get allChordsTitle => 'Analizar los acordes de todas las canciones';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones sin acordes',
      one: '1 canción sin acordes',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'Aún no hay canciones en tu biblioteca';

  @override
  String get allChordsRunning => 'Analizando los acordes de todas las canciones';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done de $total canciones',
      one: '$done de 1 canción',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'tiempo restante aprox.: $time';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'queda menos de un minuto';

  @override
  String get allChordsAfterAnalysis => 'Continúa después del análisis de canciones';

  @override
  String get allChordsStop => 'Detener';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Detenido. $count canciones obtuvieron acordes.',
      one: 'Detenido. 1 canción obtuvo acordes.',
      zero: 'Detenido. Ninguna canción obtuvo acordes.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Acordes listos para $count canciones',
      one: 'Acordes listos para 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'Todas las canciones tienen acordes.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todas las canciones tienen acordes, salvo $count canciones de más de $length.',
      one: 'Todas las canciones tienen acordes, salvo 1 canción de más de $length.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no se pudieron analizar.',
      one: '1 canción no se pudo analizar.',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones aún no tienen acordes $model.',
      one: '1 canción aún no tiene acordes $model.',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones ya los tienen.',
      one: '1 canción ya los tiene.',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return 'No queda ninguna canción por analizar con $model.';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Acordes básicos, como menor, séptima y sus4. Cerca de $seconds segundos por canción.',
      one: 'Acordes básicos, como menor, séptima y sus4. Cerca de 1 segundo por canción.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'Más tipos de acordes, como C/E y add9. Más o menos lo que dura cada canción.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Las $count canciones: cerca de $time',
      one: '1 canción: cerca de $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Las $count canciones: menos de un minuto',
      one: '1 canción: menos de un minuto',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours h';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get allChordsBattery => 'Gasta batería y continúa en segundo plano';

  @override
  String get allChordsBatteryText => 'Puedes seguir escuchando o cerrar la app.';

  @override
  String get allChordsBatteryCharging =>
      'Solo mientras el teléfono se carga, como elegiste. Puedes seguir escuchando o cerrar la app.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones de más de $length quedan fuera',
      one: '1 canción de más de $length queda fuera',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Para analizar una, reprodúcela y abre Acordes.',
      one: 'Para analizarla, reprodúcela y abre Acordes.',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no se pueden leer y quedan fuera',
      one: '1 canción no se puede leer y queda fuera',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'Suzu no puede saber cuánto duran, o la app se cerró mientras las analizaba.';

  @override
  String get allChordsCancel => 'Cancelar';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analizar $count canciones',
      one: 'Analizar 1 canción',
      zero: 'Analizar',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'Siguiente';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'en $count pulsos',
      one: 'en 1 pulso',
    );
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return 'en $time';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Siguiente en $count pulsos',
      one: 'Siguiente en 1 pulso',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'Siguiente en $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pulsos',
      one: '1 pulso',
    );
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'Acordes uno al lado de otro';

  @override
  String get chordsAllBeats => 'Todos los acordes, pulso a pulso';

  @override
  String get chordsLast => 'Último acorde';

  @override
  String get chordsNoMore => 'No hay más acordes';

  @override
  String get chordsNoChord => 'Sin acorde';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'bemol',
      'sharp': 'sostenido',
      'major': 'mayor',
      'minor': 'menor',
      'dim': 'disminuido',
      'aug': 'aumentado',
      'sus': 'sus',
      'add': 'add',
      'over': 'sobre',
      'n2': 'dos',
      'n4': 'cuatro',
      'n5': 'cinco',
      'n6': 'seis',
      'n7': 'siete',
      'n9': 'nueve',
      'n11': 'once',
      'n13': 'trece',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. Siguiente: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return 'suena como $chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'Nota del bajo: $note';
  }

  @override
  String get chordsNow => 'Ahora';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, en $time. Saltar ahí';
  }

  @override
  String get chordsComing => 'Próximos acordes';

  @override
  String get chordsViewTitle => 'Vista de acordes';

  @override
  String chordsViewChip(String view) {
    return 'Vista de acordes: $view. Cambiar';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · cejilla $fret';
  }

  @override
  String get chordsShapes => 'Posiciones';

  @override
  String get chordsOverview => 'Resumen';

  @override
  String get chordsGroupsLabel => 'Con posiciones o solo los acordes';

  @override
  String get chordsGuitar => 'Guitarra';

  @override
  String get chordsPiano => 'Piano';

  @override
  String get chordsBass => 'Bajo';

  @override
  String get chordsUkulele => 'Ukelele';

  @override
  String get chordsStyle => 'Estilo';

  @override
  String get chordsStyleBig => 'Acorde grande';

  @override
  String get chordsStyleCards => 'Tarjetas';

  @override
  String get chordsStyleTable => 'Tabla';

  @override
  String get chordsBigLetters => 'Letras grandes';

  @override
  String get chordsCapo => 'Cejilla';

  @override
  String get chordsCapoText => 'Los acordes muestran las posiciones que pisas';

  @override
  String get chordsCapoOff => 'No';

  @override
  String chordsCapoFret(int fret) {
    return 'Traste $fret';
  }

  @override
  String get chordsCapoDown => 'Bajar la cejilla un traste';

  @override
  String get chordsCapoUp => 'Subir la cejilla un traste';

  @override
  String get chordsLeftHanded => 'Para zurdos';

  @override
  String get chordsLeftHandedText => 'Voltea las posiciones';

  @override
  String get chordsInTable => 'En la tabla';

  @override
  String get chordsInTableBoth => 'Ambos';

  @override
  String get chordsInTableNumbers => 'Números';

  @override
  String get chordsNotation => 'Notación';

  @override
  String get chordsNotationFull => 'Completa';

  @override
  String get chordsNotationJazz => 'Jazz';

  @override
  String chordsSpokenNumber(String number) {
    return 'número $number';
  }

  @override
  String get progressionsPageTitle => 'Progresiones de acordes';

  @override
  String get progressionsPageNoChords =>
      'Aún no hay canciones con acordes. Reproduce una canción y abre Acordes en Sonando ahora.';

  @override
  String get progressionsPageStep => 'Cada número es un grado de la escala.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se detectaron $count progresiones conocidas.',
      one: 'Se detectó 1 progresión conocida.',
      zero: 'Aún no se detectaron progresiones conocidas.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'Tuyas';

  @override
  String get progressionsPageAdd => 'Añadir tu propia progresión';

  @override
  String progressionsPageEdit(String name) {
    return 'Editar $name';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'Pop',
      'japanesePop': 'Pop japonés',
      'kPop': 'K-pop',
      'cityPop': 'City pop',
      'jazz': 'Jazz',
      'gospelSoul': 'Góspel y soul',
      'bluesRock': 'Blues y rock',
      'folkCountry': 'Folk y country',
      'latinFlamenco': 'Latina y flamenco',
      'electronic': 'Electrónica',
      'filmGames': 'Cine y videojuegos',
      'classical': 'Clásica y barroca',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'Bucles comunes';

  @override
  String get progressionsPageLoopsNote =>
      'No tienen nombre habitual, así que solo se ven los números.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Aún en ninguna de tus canciones',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'En una tonalidad menor $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'Termina en un acorde mayor.';

  @override
  String get progressionsPageEndsMinor => 'Termina en un acorde menor.';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'Los acordes duran $bars y $last compases.';
  }

  @override
  String get progressionsPageMajorThree => 'El 3 es un acorde mayor.';

  @override
  String get progressionsPageMinorThree => 'El 3 es un acorde menor.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'Ninguna de tus canciones tiene esta progresión de acordes';

  @override
  String get progressionSongsDeleted => 'Eliminaste esta progresión';

  @override
  String get progressionSongsNotYet => 'Aún no hay canciones';

  @override
  String get ownProgressionNew => 'Nueva progresión';

  @override
  String get ownProgressionEdit => 'Editar progresión';

  @override
  String get ownProgressionName => 'Nombre';

  @override
  String get ownProgressionNameHint => 'Como “Bucle de día lluvioso”';

  @override
  String get ownProgressionLoop => 'El bucle';

  @override
  String get ownProgressionLoopEmpty => 'Tu bucle aparece aquí';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'Toca los números para crear el bucle. Un bucle tiene de $fewest a $most pasos.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Añade $count pasos más.',
      one: 'Añade 1 paso más.',
    );
    return '$_temp0 Un bucle tiene de $fewest a $most.';
  }

  @override
  String get ownProgressionRepeats => 'Los pasos repetidos cuentan una sola vez.';

  @override
  String ownProgressionKnown(String name) {
    return 'Este bucle es “$name”. Suzu ya lo conoce, así que las canciones que lo tengan aparecen con ese nombre.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'Estos son los acordes de “$name”, que Suzu ya conoce. Las canciones aparecen con ese nombre cuando además cada acorde dura lo mismo que ahí.';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'Ya tienes este bucle: $name.';
  }

  @override
  String get ownProgressionNeedsName => 'Ponle un nombre para guardarlo.';

  @override
  String get ownProgressionCounting => 'Contando tus canciones con este bucle…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de tus canciones repiten este bucle.',
      one: '1 de tus canciones repite este bucle.',
      zero:
          'Ninguna de tus canciones repite este bucle aún. Suzu lo busca en cada canción con acordes analizados.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady => 'Suzu busca este bucle en cada canción con acordes analizados.';

  @override
  String ownProgressionStep(int number) {
    return 'Paso $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'Paso $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'Quitar el paso $number';
  }

  @override
  String get ownProgressionRemoveLast => 'Quitar el último paso';

  @override
  String get ownProgressionSignChoice => 'Bemol o sostenido';

  @override
  String get ownProgressionFlat => 'Bemol';

  @override
  String get ownProgressionNatural => 'Ni bemol ni sostenido';

  @override
  String get ownProgressionSharp => 'Sostenido';

  @override
  String get ownProgressionKindChoice => 'Mayor o menor';

  @override
  String get ownProgressionMajor => 'Mayor';

  @override
  String get ownProgressionMinor => 'Menor';

  @override
  String get ownProgressionEither => 'Cualquiera';

  @override
  String get ownProgressionPickStep =>
      'Toca un paso de arriba para hacerlo bemol, sostenido, mayor o menor.';

  @override
  String ownProgressionFull(int most) {
    return 'El máximo son $most pasos.';
  }

  @override
  String get ownProgressionExplain =>
      'Cada número es un grado de una escala mayor, como en la lista. Suzu también detecta el bucle en una tonalidad menor y desde cualquier acorde inicial.';

  @override
  String get ownProgressionSave => 'Guardar';

  @override
  String get ownProgressionSaveChanges => 'Guardar cambios';

  @override
  String get ownProgressionDelete => 'Eliminar progresión';

  @override
  String ownProgressionSaved(String name) {
    return 'Se guardó “$name”';
  }

  @override
  String ownProgressionChanged(String name) {
    return 'Se guardaron los cambios de “$name”';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'No se pudo deshacer. Ahora hay otra progresión llamada “$name”.';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'No se pudo deshacer. “$name” tiene ahora los números anteriores.';
  }

  @override
  String ownProgressionDeleted(String name) {
    return 'Se eliminó “$name”';
  }

  @override
  String ownProgressionFailed(String name) {
    return 'No se pudo guardar “$name”. Inténtalo de nuevo.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return 'No se pudo eliminar “$name”. Inténtalo de nuevo.';
  }

  @override
  String get ownProgressionDiscardTitle => '¿Descartar tus cambios?';

  @override
  String get ownProgressionDiscardBody => 'La progresión aún no está guardada.';

  @override
  String get ownProgressionDiscardChangesBody => 'Tus cambios aún no están guardados.';

  @override
  String get smartDiscardBody => 'La playlist inteligente aún no está guardada.';

  @override
  String get ownProgressionKeepEditing => 'Seguir editando';

  @override
  String get ownProgressionDiscard => 'Descartar';

  @override
  String get mapKindOther => 'Otra música';

  @override
  String get mapKindContemporaryClassical => 'Clásica contemporánea';

  @override
  String get mapKindModernClassical => 'Clásica moderna';

  @override
  String get mapKindRomanticClassical => 'Clásica romántica';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'Metales y marchas';

  @override
  String get genreChildren => 'Música infantil';

  @override
  String get genreFolk => 'Folk, músicas del mundo y country';

  @override
  String get genreFunk => 'Funk y soul';

  @override
  String get genreHipHop => 'Hip hop';

  @override
  String get genreStage => 'Cine, videojuegos y escena';

  @override
  String get genreBlues => 'Blues';

  @override
  String get genreClassical => 'Clásica';

  @override
  String get genreElectronic => 'Electrónica';

  @override
  String get genreJazz => 'Jazz';

  @override
  String get genreLatin => 'Latina';

  @override
  String get genreNonMusic => 'Voz y sonidos';

  @override
  String get genrePop => 'Pop';

  @override
  String get genreReggae => 'Reggae';

  @override
  String get genreRock => 'Rock';

  @override
  String mapKindLineStyle(String genre) {
    return 'Parte de $genre';
  }

  @override
  String get mapKindLineGenre => 'Todas tus canciones de este tipo';

  @override
  String get mapKindLineGenreRest => 'Tus otras canciones de este tipo';

  @override
  String get mapKindLineOther => 'Canciones y sonidos sin estilo';

  @override
  String get mapListIntro =>
      'El mapa en palabras: cada tipo de música con sus canciones, de mayor a menor. Las canciones de un tipo suenan parecido.';

  @override
  String get mapListIntroNoKinds => 'Aún no hay canciones tuyas en el mapa. Este es el motivo:';

  @override
  String get mapListWalkLine => 'Elige barrios en orden; sus canciones suenan una tras otra';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return 'Reproducir $kind';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ver las $countString canciones';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ver las $countString canciones, $kind';
  }

  @override
  String get mapListShowFewer => 'Ver menos';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'Ver menos, $kind';
  }

  @override
  String get mapListNotYet => 'Aún no están en el mapa';

  @override
  String get mapListNotYetLine => 'Se suman en cuanto se analicen';

  @override
  String get mapListFailed => 'No se pudieron analizar';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'Suzu no pudo leer cómo suenan estas canciones, así que no pueden estar en el mapa. Siguen sonando en todo lo demás.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Las mezclas largas no están en el mapa ($countString): las canciones de un mismo archivo suenan demasiado distintas para ubicarlas.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'Mapa musical · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'Tu paseo por el mapa';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 de tu paseo por el mapa';
  }

  @override
  String get homeMapTitle => 'Mapa de tu música';

  @override
  String get homeMapLine => 'Tu música como un pueblito. Toca un barrio para escucharlo.';

  @override
  String get homeMapNotYetLine => 'Empieza cuando se analicen las canciones';

  @override
  String get mapTitle => 'Mapa musical';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return 'Mapa de $songs.';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return 'Mapa de $songs. Para ver las mismas canciones en lista, usa Ver como lista.';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. Visitarlo';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'paradas',
      one: 'parada',
    );
    return '$kind, $songs, $_temp0 $numbers de tu paseo. Visitarlo';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town Paseo de $songs, $count paradas.';
  }

  @override
  String get mapTapHint => 'Toca un barrio para visitarlo';

  @override
  String get mapWalkButton => 'Pasear entre barrios';

  @override
  String get mapDrawHint => 'Dibuja de un barrio al siguiente. Puedes volver a uno.';

  @override
  String get mapDrawScrollHint => 'Dibuja de un barrio al siguiente. Desplázate con dos dedos.';

  @override
  String get mapDrawChooseFromList => 'Elegir de una lista';

  @override
  String get mapDrawTooFewStops => 'Pasa por al menos dos barrios';

  @override
  String get mapWalkIntro =>
      'Toca los barrios en el orden en que quieras visitarlos. Puedes volver a uno más adelante.';

  @override
  String get mapWalkNoStops => 'Aún no hay paradas. Toca un barrio abajo.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paradas.',
      one: '1 parada. Añade una más para empezar.',
      zero: 'Añade 2 paradas o más.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count paradas. Es el máximo que puede tener un paseo.';
  }

  @override
  String get mapWalkStopsLabel => 'Paradas en orden';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'Quitar la parada $number, $kind';
  }

  @override
  String get mapWalkPlacesLabel => 'Barrios: toca para añadir una parada';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return 'Añadir $kind, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return 'Añadir $kind (ya es la última parada)';
  }

  @override
  String get mapWalkCancel => 'Cancelar';

  @override
  String get mapWalkStart => 'Empezar el paseo';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '$songs a lo largo de tu paseo · $count paradas';
  }

  @override
  String mapWalkCardMeta(String time, String route) {
    return '$time · $route';
  }

  @override
  String mapWalkRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get mapWalkClear => 'Borrar el paseo';

  @override
  String get mapWalkSave => 'Guardar como playlist';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'Entran las $songs de tu paseo, en el mismo orden.';
  }

  @override
  String mapWalkName(String from, String to) {
    return 'Paseo de $from a $to';
  }

  @override
  String mapWalkNameBack(String from) {
    return 'Paseo desde $from y vuelta';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'Paseo borrado';

  @override
  String mapNewsTitle(String names) {
    return 'Nuevo en tu pueblo: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first y $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second y $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second y $count más';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tienes suficientes canciones de estos estilos para que tengan sus propios barrios.',
      one: 'Tienes suficientes canciones de este estilo para que tenga su propio barrio.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'Aceptar';

  @override
  String get mapShowAsList => 'Ver como lista';

  @override
  String get mapShowAsMap => 'Ver como mapa';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$onMapString de $totalString canciones están en el mapa por ahora.';
  }

  @override
  String get mapOthersJoin => 'Las demás se suman en cuanto se analicen.';

  @override
  String get mapAiOffTitle => 'El mapa necesita el análisis de canciones';

  @override
  String get mapAiOffText =>
      'Suzu coloca cada canción según cómo suena. Para eso hace falta Análisis de canciones y sugerencias, que está desactivado.';

  @override
  String get mapAiOffButton => 'Activar el análisis de canciones';

  @override
  String get mapNoSongsTitle => 'Aún no hay canciones para el mapa';

  @override
  String get mapNoSongsText =>
      'Las mezclas largas y las canciones que no se pudieron analizar no están en el mapa. Ver como lista explica por qué.';

  @override
  String get mapEmptyTitle => 'Tu mapa empieza cuando se analicen las canciones';

  @override
  String get mapEmptyText => 'Las canciones aparecen en el mapa en cuanto se analiza cada una.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. Las canciones aparecen en el mapa en cuanto se analiza cada una.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return 'Reproducir $title, $artist';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'y $countString más';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Y $countString más: ver todas las canciones en lista';
  }

  @override
  String get mapBackToTown => 'Volver a todo el pueblo';

  @override
  String get mapBackInTown => 'De vuelta en todo el pueblo';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, las más escuchadas primero';
  }

  @override
  String get songFileMenu => 'Guardar como archivo de canción…';

  @override
  String get songFileTitle => 'Guardar como archivo de canción';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'Editada';

  @override
  String get songFileName => 'Nombre del archivo';

  @override
  String get songFileNameEmpty => 'Escribe un nombre de archivo.';

  @override
  String songFileNameSign(String sign) {
    return '“$sign”';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs y $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return 'Quita $signs. Los nombres de archivo no pueden tener / \\ : * ? \" < > |';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'Los nombres de archivo pueden tener hasta $count caracteres.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return 'Ya hay un archivo llamado “$file” en “$folder”.';
  }

  @override
  String songFileUseName(String name) {
    return 'Usar “$name”';
  }

  @override
  String get songFileInsideNote => 'Como lo oyes ahora. La canción en sí se queda como está.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, modificado';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count efectos',
      one: '1 efecto',
    );
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'velocidad $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'tono $pitch';
  }

  @override
  String get songFileEqualizer => 'Añadir también tu ecualizador';

  @override
  String get songFileEqualizerNote =>
      'Graba tus ajustes del ecualizador en el sonido del nuevo archivo. Tu canción original no cambia.';

  @override
  String get songFileEqualizerOff =>
      'Tu ecualizador está desactivado, así que no hay nada que añadir.';

  @override
  String songFileFolderLabel(String folder) {
    return 'Carpeta: $folder. Elegir otra carpeta';
  }

  @override
  String get songFileFolderInLibrary => 'Aparece en tu biblioteca con tus otras canciones';

  @override
  String get songFileFolderOutside =>
      'Suzu no busca en esta carpeta, así que el archivo no aparecerá en tu biblioteca';

  @override
  String songFileSize(String size) {
    return 'Unos $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · $free libres';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, sin pérdida';
  }

  @override
  String get songFileCancel => 'Cancelar';

  @override
  String get songFileSave => 'Guardar';

  @override
  String get songFileSavingTitle => 'Guardando el archivo de canción';

  @override
  String songFileSavingName(String file) {
    return '“$file”';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent%';
  }

  @override
  String get songFileSavingNote =>
      'Puedes cerrar esto o salir de Suzu. Continúa, y tus notificaciones muestran cuánto lleva.';

  @override
  String get songFileSavingNoteQuiet => 'Puedes cerrar esto o salir de Suzu. Continúa.';

  @override
  String get songFileGoesOn => 'El guardado continúa. Tus notificaciones muestran cuánto lleva.';

  @override
  String get songFileGoesOnQuiet => 'El guardado continúa.';

  @override
  String songFileStopped(String file) {
    return 'Se detuvo el guardado de “$file”. No quedó nada.';
  }

  @override
  String get songFileSavedTitle => 'Guardado';

  @override
  String songFileSavedName(String file) {
    return '“$file” está guardado';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return 'En $folder · $size. Ya está en tu biblioteca, con tus otras canciones.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return 'En $folder · $size. Suzu no busca en esa carpeta, así que no está en tu biblioteca. Ábrelo con la app Archivos.';
  }

  @override
  String get songFileSavedEffectsNote =>
      'Tus efectos siguen activos. Reproducir los desactiva, para que oigas el archivo tal como se guardó.';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'Tus efectos y el ecualizador siguen activos. Reproducir los desactiva, para que oigas el archivo tal como se guardó.';

  @override
  String get songFileSavedEqualizerNote =>
      'Tu ecualizador sigue activo. Reproducir lo desactiva, para que oigas el archivo tal como se guardó.';

  @override
  String get songFileDone => 'Listo';

  @override
  String songFileSavedMessage(String file) {
    return 'Se guardó “$file”';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return 'Se guardó “$file” en “$folder”';
  }

  @override
  String get songFileEffectsOff =>
      'Efectos desactivados, para que oigas el archivo tal como se guardó';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'Efectos y ecualizador desactivados, para que oigas el archivo tal como se guardó';

  @override
  String get songFilePlayEqualizerOff =>
      'Ecualizador desactivado, para que oigas el archivo tal como se guardó';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'Velocidad y tono normales, para que oigas el archivo tal como se guardó';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'Ecualizador desactivado, velocidad y tono normales, para que oigas el archivo tal como se guardó';

  @override
  String get songFileNoRoomTitle => 'No hay espacio suficiente';

  @override
  String songFileNoRoom(String size, String free) {
    return 'El archivo necesita unos $size, y tu teléfono tiene $free libres. Libera espacio y vuelve a intentarlo.';
  }

  @override
  String get songFileFailedTitle => 'No se pudo guardar el archivo';

  @override
  String songFileFailed(String file, String title) {
    return 'Algo falló al guardar “$file”. No quedó nada, y “$title” está como estaba.';
  }

  @override
  String songFileFailedMessage(String file) {
    return 'No se pudo guardar “$file”';
  }

  @override
  String get songFileTryAgain => 'Reintentar';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => 'Elegir una carpeta';

  @override
  String get songFileChooseFolderNote => 'En este teléfono, elige una carpeta antes de guardar.';

  @override
  String get songFileOtherSave =>
      'Se está guardando otra canción. Podrás guardar esta cuando termine.';

  @override
  String songFileKindNotSupported(String type) {
    return 'Las canciones $type no se pueden guardar como archivo nuevo.';
  }

  @override
  String get songFileSongNotSupported => 'Esta canción no se puede guardar como archivo nuevo.';

  @override
  String get songFileNameHidden => 'Los nombres de archivo no pueden empezar por un punto.';

  @override
  String get songFileNameTooManyBytes =>
      'Este nombre es demasiado largo para un archivo. Acórtalo.';

  @override
  String get songFileNoRoomLeft =>
      'No hay espacio libre suficiente para el archivo. Libera espacio y vuelve a intentarlo.';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu ya no puede usar esa carpeta, así que no se guardó nada. Toca Reintentar y guarda en “$folder” o elige otra carpeta.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return 'No se puede leer “$title”. Comprueba que su archivo siga en tu teléfono.';
  }

  @override
  String songFileInterrupted(String file) {
    return 'La app se cerró antes de guardar “$file”. Guárdalo de nuevo.';
  }

  @override
  String get songFileTooLarge =>
      'El archivo nuevo sería demasiado grande para este almacenamiento. Elige una carpeta en otro.';

  @override
  String get songFileTooLongForM4a => 'Esta canción es demasiado larga para guardarla como M4A.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'Pesa $size. Puedes encontrarlo en la carpeta que elegiste.';
  }

  @override
  String get songFileRowNote => 'Un archivo nuevo con este sonido. La canción se queda como está.';

  @override
  String get songFileRowNothingSet => 'Primero ajusta un efecto, una velocidad o un tono.';

  @override
  String get songFileRowEffectsOff => 'Los efectos están desactivados. Actívalos primero.';

  @override
  String songFileJobTitle(String file) {
    return 'Guardando “$file”';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · continúa si cierras esto';
  }

  @override
  String get songFileJobNote => 'Continúa si cierras esto';

  @override
  String get backupHoldsNotes => 'Notas en canciones';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
      zero: 'Ninguna',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'Esto reemplaza tus playlists, favoritos, valoraciones, notas, correcciones de etiquetas, ajustes, sonidos propios de EQ & FX y progresiones de acordes propias actuales.';

  @override
  String get backupResultsConfirmTitle => '¿Añadir los resultados de tu ordenador?';

  @override
  String get backupResultsPromiseTitle => 'No cambia nada más';

  @override
  String get backupResultsPromiseBody =>
      'Suzu los añade a las canciones que aún no los tienen. Tus playlists, favoritos, valoraciones, notas, correcciones de etiquetas, ajustes y archivos de música se quedan como están.';

  @override
  String get backupResultsAddAction => 'Añadir';

  @override
  String get backupResultsAdding => 'Añadiendo…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount canciones',
      one: '1 canción',
    );
    return 'Se añadió análisis a $_temp0 y acordes a $_temp1';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Se añadió análisis a $_temp0';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Se añadieron acordes a $_temp0';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'Nada que añadir. Ninguna canción de este teléfono necesita estos resultados.';

  @override
  String get memoriesTitle => 'Recuerdos';

  @override
  String get memoriesMonths => 'Meses, primero los más recientes. Desliza para ver los anteriores';

  @override
  String get memoriesWeeks => 'Semanas, primero las más recientes. Desliza para ver las anteriores';

  @override
  String get memoriesThisWeek => 'Esta semana';

  @override
  String get memoriesLastWeek => 'Semana pasada';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'Por ahora · $time';
  }

  @override
  String memoriesDatesAndTime(String dates, String time) {
    return '$dates · $time';
  }

  @override
  String memoriesPlayedMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'La más escuchada · $count veces',
      two: 'La más escuchada · dos veces',
      one: 'La más escuchada · una vez',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'El $day escuchaste $title $count veces.',
      two: 'El $day escuchaste $title dos veces.',
      one: 'El $day escuchaste $title una vez.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones escuchadas por primera vez',
      one: '1 canción escuchada por primera vez',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tu primera semana con Suzu: $count canciones escuchadas por primera vez',
      one: 'Tu primera semana con Suzu: 1 canción escuchada por primera vez',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tu primer mes con Suzu: $count canciones escuchadas por primera vez',
      one: 'Tu primer mes con Suzu: 1 canción escuchada por primera vez',
    );
    return '$_temp0';
  }

  @override
  String memoriesMoreCovers(int count) {
    return '+$count';
  }

  @override
  String memoriesNoteSong(String title, String date) {
    return '$title · $date';
  }

  @override
  String get memoriesSongsGone =>
      'Las canciones que escuchaste entonces ya no están en este teléfono.';

  @override
  String get memoriesYearAgo => 'Hoy hace un año';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ese día la escuchaste $count veces.',
      two: 'Ese día la escuchaste dos veces.',
      one: 'Ese día la escuchaste una vez.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'Tus recuerdos empiezan aquí';

  @override
  String get memoriesEmptyText =>
      'Mientras escuchas, Suzu guarda cada mes para ti: la canción que más escuchaste, la que repetiste una y otra vez y las canciones que escuchaste por primera vez.';

  @override
  String get memoriesWeeksNote => 'Cada mes tiene su propia página cuando termina.';

  @override
  String get songNoteAdd => 'Añadir una nota';

  @override
  String get songNoteChange => 'Cambiar nota';

  @override
  String get songNoteField => 'Tu nota';

  @override
  String get songNoteHint => 'Dónde estabas, con quién estabas…';

  @override
  String get songNoteHelp =>
      'Solo tú la ves. Aparece discretamente cuando vuelve a sonar esta canción.';

  @override
  String songNoteHelpWritten(String date) {
    return 'Escrita el $date. Si cambias el texto, se mantiene esta fecha.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'Primero escribe unas palabras.';

  @override
  String get songNoteCancel => 'Cancelar';

  @override
  String get songNoteSave => 'Guardar';

  @override
  String get songNoteDelete => 'Eliminar';

  @override
  String get songNoteSaved => 'Nota guardada';

  @override
  String get songNoteChanged => 'Nota cambiada';

  @override
  String get songNoteDeleted => 'Nota eliminada';

  @override
  String get songNoteAddHint => 'Unas palabras sobre esta canción. Solo tú las ves.';

  @override
  String songNoteWithDate(String date) {
    return 'Tu nota · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '“$words”';
  }

  @override
  String get songNoteCardChange => 'Cambiar';

  @override
  String get songNoteDeleteLabel => 'Eliminar nota';

  @override
  String get yourNotesTitle => 'Tus notas';

  @override
  String yourNotesPlay(String title, String words) {
    return 'Reproducir $title. Tu nota: $words';
  }

  @override
  String yourNotesChange(String title) {
    return 'Cambiar la nota de $title';
  }

  @override
  String get yourNotesAdd => 'Añadir una nota a la canción que suena';

  @override
  String get yourNotesHint => 'Unas palabras sobre dónde estabas o con quién. Solo tú las ves.';

  @override
  String songNotePlaying(String words, String date) {
    return 'Tu nota: $words. Escrita el $date. Cambiarla';
  }

  @override
  String get deskTitle => 'Suzu en tu mesa';

  @override
  String get deskClose => 'Cerrar “Suzu en tu mesa”';

  @override
  String get deskNight => 'Noche: oscuro y atenuado';

  @override
  String get deskChooseScene => 'Elegir una escena';

  @override
  String deskSceneOf(int n, int count) {
    return 'Escena $n de $count';
  }

  @override
  String get deskSwipeHint => 'Desliza hacia un lado para ver otra escena';

  @override
  String get deskScenes => 'Escenas';

  @override
  String get deskDimAtNight => 'Atenuar de noche';

  @override
  String deskDimAtNightHint(String from, String to) {
    return 'De $from a $to la escena se oscurece y se atenúa.';
  }

  @override
  String get deskStaysOnNote =>
      'La pantalla sigue encendida mientras esto está abierto, así que conviene conectar el cargador.';

  @override
  String get deskSceneRecord => 'Tocadiscos';

  @override
  String get deskSceneCassette => 'Pletina de casete';

  @override
  String get deskSceneRadio => 'Radio antigua';

  @override
  String get deskSceneComputer => 'Ordenador, años 90';

  @override
  String get deskSceneNeon => 'Noche de neón';

  @override
  String get deskSceneCalm => 'Calma';

  @override
  String get deskPlaying => 'Sonando';

  @override
  String get deskPaused => 'En pausa';

  @override
  String get deskRadioOffOn => 'APAG. · ENC.';

  @override
  String get deskRadioTune => 'SINTONÍA';

  @override
  String get deskStartStop => 'Inicio · Parada';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes GB';
  }

  @override
  String get fullBackupSwitch => 'Incluir tus canciones';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '“Hacer copia ahora” guarda además todas las canciones de tu biblioteca, en sus carpetas. Unos $size. Las copias automáticas nunca incluyen canciones.';
  }

  @override
  String get fullBackupMusicCopied =>
      'Tus canciones y sus archivos de letra (.lrc) se copian en la copia de seguridad. Los archivos de tu teléfono se quedan como están. Al restaurar, los archivos de letra solo vuelven a Music y Download.';

  @override
  String get fullBackupRunningTitle => 'Haciendo copia de tus canciones';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$done de $total canciones · $percent%. Puedes cerrar la app.';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Copia con $_temp0 guardada en $folder/$fileName';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'le faltan $count canciones',
      one: 'le falta 1 canción',
    );
    return 'Copia guardada, pero $_temp0';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu no pudo leer estas canciones. No las borres de tu teléfono.',
      one: 'Suzu no pudo leer esta canción. No la borres de tu teléfono.',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'No hay espacio suficiente';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'La copia necesita $needed. $folder tiene $free libres. No se guardó nada.';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'La copia necesita $needed. $folder tiene menos espacio libre. No se guardó nada.';
  }

  @override
  String get fullBackupCardLimitTitle => 'Esta tarjeta SD no admite un archivo tan grande';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'Su formato admite archivos de hasta 4 GB; esta copia necesita $needed. Elige una carpeta de tu teléfono.';
  }

  @override
  String get fullBackupFailedTitle => 'La copia con tus canciones falló';

  @override
  String get fullBackupFailedBody => 'Tus copias anteriores y tus canciones están bien.';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'Suzu no puede guardar en “$folder”. Puede que se haya borrado la carpeta o sacado la tarjeta SD. Tus canciones están bien.';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'Suzu no pudo leer ninguna de tus canciones, así que no se guardó nada. Si están en una tarjeta SD, comprueba que esté en tu teléfono.';

  @override
  String get fullBackupCutOffTitle => 'La copia con tus canciones se interrumpió';

  @override
  String get fullBackupCutOffBody => 'Vuelve a hacerla.';

  @override
  String get fullBackupCutOffSnack =>
      'La copia con tus canciones se interrumpió. Vuelve a hacerla.';

  @override
  String get fullBackupStoppedSnack => 'Copia detenida. No se guardó nada.';

  @override
  String get fullBackupNoSongsSnack => 'Aún no hay canciones que copiar. Tu biblioteca está vacía.';

  @override
  String get fullBackupShow => 'Ver';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · Con canciones';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añaden $count a tu teléfono ($size).',
      one: 'Se añade 1 a tu teléfono ($size).',
      zero: 'No se añade ninguna canción a tu teléfono.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ya están aquí.',
      one: '1 ya está aquí.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tienen otro archivo en su lugar. Ese archivo se queda, y la canción queda fuera.',
      one: '1 tiene otro archivo en su lugar. Ese archivo se queda, y la canción queda fuera.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count van a la carpeta Music, porque Android no deja que las apps escriban en su carpeta anterior.',
      one:
          '1 va a la carpeta Music, porque Android no deja que las apps escriban en su carpeta anterior.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no se pueden restaurar: están dañadas o no son canciones.',
      one: '1 no se puede restaurar: está dañada o no es una canción.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'A la copia le faltan $count canciones más: Suzu no pudo leerlas cuando se hizo la copia.',
      one: 'A la copia le falta 1 canción más: Suzu no pudo leerla cuando se hizo la copia.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'Una parte de esta copia está dañada, así que puede que no se recuperen el análisis de canciones o los acordes que contiene.';

  @override
  String get songRestoreWarningRest =>
      'Ninguno de tus archivos de música se cambia ni se borra. Antes, la app guarda una copia de cómo está todo ahora, para que puedas volver atrás.';

  @override
  String get songRestoreOldAndroidBody =>
      'Esta versión de Android no deja que Suzu añada canciones. Primero descomprime el archivo en tu carpeta Music y luego restáuralo aquí.';

  @override
  String get songRestoreCloudTitle => 'Guarda primero este archivo en tu teléfono';

  @override
  String get songRestoreCloudBody =>
      'Suzu no puede leer una copia con canciones directamente desde una app de la nube.';

  @override
  String get songRestoreAccessTitle => 'Suzu necesita primero acceso a tu música';

  @override
  String get songRestoreAccessBody =>
      'Así podrá ver qué canciones de esta copia ya están en tu teléfono.';

  @override
  String get songRestoreNoRoomTitle => 'No hay espacio suficiente para las canciones';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'Necesitan $needed; tu teléfono tiene $free libres.';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'Necesitan $needed; tu teléfono tiene menos espacio libre.';
  }

  @override
  String get songRestoreWithoutSongs => 'Restaurar sin canciones';

  @override
  String get songRestoreBusySnack =>
      'Aún hay una copia o restauración en curso. Vuelve a intentarlo cuando termine.';

  @override
  String get songRestoreRunningTitle => 'Recuperando tus canciones';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$done de $total';
  }

  @override
  String get songRestoreCheckingBody => 'Suzu comprueba qué canciones están aquí.';

  @override
  String get songRestoreRunningNote => 'Puedes cerrar esto o salir de la app. Suzu sigue.';

  @override
  String get songRestoreFinishingTitle => 'Restaurando tus playlists…';

  @override
  String get songRestoreFinishingNote => 'Puede tardar un minuto. Deja Suzu abierta.';

  @override
  String get songRestoreStoppedSnack =>
      'Restauración detenida. Las canciones añadidas hasta ahora se quedan en tu teléfono.';

  @override
  String get songRestoreStoppedNothingSnack => 'Restauración detenida. No se cambió nada.';

  @override
  String get songRestoreFileGoneTitle => 'Suzu ya no puede leer la copia';

  @override
  String get songRestoreFileGoneBody =>
      'Puede que se haya movido o borrado, o que se haya sacado la tarjeta SD.';

  @override
  String get songRestoreCutOffTitle => 'La restauración se interrumpió';

  @override
  String get songRestoreCutOffBody =>
      'Android cerró Suzu antes de que volvieran todas las canciones.';

  @override
  String get songRestoreFailedTitle => 'Suzu no pudo recuperar todas las canciones';

  @override
  String get songRestoreFailedBody => 'Algo salió mal al copiar las canciones.';

  @override
  String get songRestoreFilledUpBody => 'Tu teléfono está lleno ahora. Primero libera espacio.';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count canciones y se quedan en tu teléfono.',
      one: 'Se añadió 1 canción y se queda en tu teléfono.',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'Tus playlists no se cambiaron';

  @override
  String get songRestoreAgainBody =>
      'Restaura esta copia otra vez para continuar. Las canciones que ya están aquí se omiten.';

  @override
  String get songRestoreWaitTitle =>
      'Tus canciones ya están de vuelta. ¿Restaurar también tus playlists?';

  @override
  String songRestoreWaitFrom(String when) {
    return 'De la copia de $when';
  }

  @override
  String get songRestoreNotNow => 'Ahora no';

  @override
  String get songRestoreNotNowNote =>
      'Si eliges “Ahora no”, aún puedes volver a abrir la copia más tarde.';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu aún no encuentra $count de las canciones restauradas',
      one: 'Suzu aún no encuentra 1 de las canciones restauradas',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'Tus playlists no se cambiaron.';

  @override
  String get songRestoreMissingNote =>
      'Puede que Android necesite un poco más para mostrar las canciones nuevas. Si las borraste, toca “Restaurar igualmente”.';

  @override
  String get songRestoreAnyway => 'Restaurar igualmente';

  @override
  String get songRestoreNotFinishedTitle =>
      'Tus canciones ya están de vuelta. Tus playlists no se cambiaron';

  @override
  String get songRestoreNoAccessReason =>
      'Suzu no tiene permiso para ver tu música. Permite el acceso a la música para continuar.';

  @override
  String get songRestoreScanReason => 'Suzu no pudo comprobar la música de tu teléfono.';

  @override
  String get songRestoreUnreadableReason =>
      'Suzu no pudo leer las playlists que había guardado. Si volver a intentarlo no sirve, abre la copia otra vez. Las canciones que ya están aquí se omiten.';

  @override
  String get songRestoreNotSavedReason =>
      'Suzu no pudo guardarlas. Puede que tu teléfono esté lleno.';

  @override
  String get songRestoreStillThereNote =>
      'Las playlists quedan listas. Suzu vuelve a preguntar cuando abras Restaurar desde una copia.';

  @override
  String get songRestoreLater => 'Más tarde';

  @override
  String songRestoreDoneFrom(String when) {
    return 'De $when';
  }

  @override
  String get songRestoreSongsRow => 'Canciones';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return '$count añadidas, $here ya estaban';
  }

  @override
  String get songRestoreFilesNotChanged => 'Ninguno de tus archivos de música se cambió.';

  @override
  String get songRestoreLeftOutHeader => 'Quedaron fuera';

  @override
  String get songRestoreReasonDamaged => 'Está dañada en la copia';

  @override
  String get songRestoreReasonNeverInBackup => 'Suzu no pudo leerla cuando se hizo la copia';

  @override
  String get songRestoreReasonNoSong => 'No es una canción';

  @override
  String get songRestoreReasonNotSupported => 'Esta versión de Suzu no puede restaurarla';

  @override
  String get songRestoreReasonInTheWay => 'Hay otro archivo en su lugar';

  @override
  String get songRestoreReasonWriteFailed => 'Android no la guardó';

  @override
  String get songRestoreReasonNotFound => 'Suzu no pudo encontrarla en tu teléfono';

  @override
  String get songRestoreFoldersHeader => 'Carpetas activadas';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hay canciones restauradas en estas carpetas, así que Suzu ahora muestra su música.',
      one: 'Hay canciones restauradas en esta carpeta, así que Suzu ahora muestra su música.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff => 'Habías desactivado esta carpeta. Vuelve a estar activada.';

  @override
  String get songRestoreMovedHeader => 'Ahora en la carpeta Music';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Android no deja que las apps escriban en la carpeta anterior de estas canciones.',
      one: 'Android no deja que las apps escriban en la carpeta anterior de esta canción.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones están en tu teléfono, pero no en tu biblioteca: Android no cuenta su carpeta como música (por ejemplo, Ringtones).',
      one:
          '1 canción está en tu teléfono, pero no en tu biblioteca: Android no cuenta su carpeta como música (por ejemplo, Ringtones).',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones están en carpetas que desactivaste, así que no están en tu biblioteca. Puedes cambiarlo en Ajustes › Carpetas de música.',
      one:
          '1 canción está en una carpeta que desactivaste, así que no está en tu biblioteca. Puedes cambiarlo en Ajustes › Carpetas de música.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack =>
      'Todo volvió a como estaba. Las canciones que se añadieron se quedan en tu teléfono.';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'Los mismos acordes se repiten, pero no todos encajan en la tonalidad de la canción, $key. La tonalidad puede estar mal, así que los números podrían no ser correctos.';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return 'También $numbers';
  }

  @override
  String get playbackKeepQueue => 'Conservar la cola';

  @override
  String get playbackKeepQueueSubtitle =>
      'Si cierras Suzu o reinicias el teléfono, tu canción y la cola seguirán ahí la próxima vez, en pausa.';

  @override
  String get speedPitchPitchDown => 'Bajar el tono';

  @override
  String get speedPitchPitchUp => 'Subir el tono';

  @override
  String get chordProgressionOnlyThisSongs =>
      'El bucle propio de esta canción. No está en la lista de progresiones de acordes.';

  @override
  String get progressionsPageAllGenres => 'Todos';

  @override
  String get progressionsPageGenres => 'Géneros';
}
