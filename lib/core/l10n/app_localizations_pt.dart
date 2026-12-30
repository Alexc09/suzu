// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'Início';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSearch => 'Buscar';

  @override
  String get topBarSettings => 'Configurações';

  @override
  String get topBarMenuStats => 'Estatísticas';

  @override
  String get topBarMore => 'Mais opções';

  @override
  String get topBarRescanStarted => 'Verificando suas pastas de música…';

  @override
  String get back => 'Voltar';

  @override
  String get close => 'Fechar';

  @override
  String get moreOptions => 'Mais opções';

  @override
  String get pageSettings => 'Configurações';

  @override
  String get pageStats => 'Suas estatísticas';

  @override
  String get unknownArtist => 'Artista desconhecido';

  @override
  String get unknownAlbum => 'Álbum desconhecido';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
      zero: 'Nenhuma música',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount músicas',
      one: '$songCount música',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount com canto',
      zero: 'sem canto',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'Calmo';

  @override
  String get mixMoodEnergetic => 'Enérgico';

  @override
  String get mixOnHome => 'No Início';

  @override
  String aiTagSure(String styles) {
    return 'Soa como: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'Talvez $styles';
  }

  @override
  String get aiTagUnsure => 'Estilo: incerto';

  @override
  String aiTagFixedByYou(String styles) {
    return 'Soa como: $styles. Corrigido por você';
  }

  @override
  String songMoreFor(String title) {
    return 'Mais opções para $title';
  }

  @override
  String get songNowPlaying => 'Tocando agora';

  @override
  String get miniPlayerOpen => 'Abrir Tocando agora';

  @override
  String get play => 'Tocar';

  @override
  String get pause => 'Pausar';

  @override
  String get next => 'Próxima';

  @override
  String get previous => 'Anterior';

  @override
  String get undoFailed => 'Não foi possível desfazer.';

  @override
  String get undoTryAgain => 'Tentar de novo';

  @override
  String get saveFailed => 'Não foi possível salvar. Nada foi alterado.';

  @override
  String get soundSaveFailed =>
      'Não foi possível salvar. O Suzu pode esquecer esta alteração ao ser fechado.';

  @override
  String get undo => 'Desfazer';

  @override
  String get loading => 'Carregando';

  @override
  String get sheetDragHandle => 'Arraste para baixo para fechar';

  @override
  String get libraryTabSongs => 'Músicas';

  @override
  String get libraryTabAlbums => 'Álbuns';

  @override
  String get libraryTabArtists => 'Artistas';

  @override
  String get libraryTabFolders => 'Pastas';

  @override
  String get libraryTabStyles => 'Estilos';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown de $total músicas',
      one: '$shown de $total música',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'Ordenar: $choice. Alterar';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'Ordenar músicas';

  @override
  String get librarySortTitle => 'Título';

  @override
  String get librarySortTitleHint => 'O nome da música';

  @override
  String get librarySortArtist => 'Artista';

  @override
  String get librarySortArtistHint => 'Músicas sem artista ficam por último';

  @override
  String get librarySortAlbum => 'Álbum';

  @override
  String get librarySortAlbumHint => 'Músicas sem álbum ficam por último';

  @override
  String get librarySortDateAdded => 'Data de adição';

  @override
  String get librarySortDateAddedHint => 'Quando o arquivo chegou ao celular';

  @override
  String get librarySortYear => 'Ano de lançamento';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total músicas têm',
      one: '$total música tem',
    );
    return '$withYear de $_temp0 ano nas tags. As demais ficam por último.';
  }

  @override
  String get librarySortLength => 'Duração';

  @override
  String get librarySortLengthHint => 'O tempo de cada música';

  @override
  String get librarySortOrder => 'Ordem';

  @override
  String get librarySortAToZ => 'De A a Z';

  @override
  String get librarySortZToA => 'De Z a A';

  @override
  String get librarySortOldestFirst => 'Antigas primeiro';

  @override
  String get librarySortNewestFirst => 'Novas primeiro';

  @override
  String get librarySortShortestFirst => 'Curtas primeiro';

  @override
  String get librarySortLongestFirst => 'Longas primeiro';

  @override
  String get libraryDone => 'Concluir';

  @override
  String get libraryNoYear => 'Sem ano';

  @override
  String get libraryFilter => 'Filtrar';

  @override
  String libraryFilterOn(int count) {
    return 'Filtrar, $count em uso';
  }

  @override
  String libraryFilterRemove(String name) {
    return 'Remover o filtro $name';
  }

  @override
  String get libraryFilterClearAll => 'Limpar tudo';

  @override
  String get libraryFiltersCleared => 'Filtros limpos';

  @override
  String get libraryFilterEmptyTitle => 'Nenhuma música corresponde a estes filtros';

  @override
  String get libraryFilterEmptyText => 'Remova um filtro acima ou limpe todos.';

  @override
  String get libraryFilterClearFilters => 'Limpar filtros';

  @override
  String get libraryFilterSheetTitle => 'Filtrar músicas';

  @override
  String get libraryFilterSheetSubtitle =>
      'Dentro de um grupo, as músicas podem corresponder a qualquer uma das escolhas. Entre grupos, precisam corresponder a todos.';

  @override
  String get libraryFilterAnalysingNote =>
      'Só as músicas já analisadas têm estilo, clima, andamento e outras tags. As demais entram quando a análise terminar.';

  @override
  String get libraryFilterName => 'Nome';

  @override
  String get libraryFilterNameHint => 'Título ou artista';

  @override
  String get libraryFilterNameLabel => 'Título ou artista contém';

  @override
  String libraryFilterNameChip(String name) {
    return '“$name”';
  }

  @override
  String get libraryFilterAnyTime => 'Qualquer data';

  @override
  String get libraryFilterThisYear => 'Este ano';

  @override
  String get libraryFilterLastYear => 'Ano passado';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year e anteriores';
  }

  @override
  String get libraryFilterAddedThisYear => 'Adicionadas este ano';

  @override
  String get libraryFilterAddedLastYear => 'Adicionadas no ano passado';

  @override
  String libraryFilterAddedYear(String year) {
    return 'Adicionadas em $year';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return 'Adicionadas em $year e antes';
  }

  @override
  String get libraryFilterRating => 'Avaliação';

  @override
  String get libraryFilterRatingGroup => 'Avaliação, no mínimo';

  @override
  String get libraryFilterRatingAny => 'Qualquer avaliação';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars estrelas ou mais',
      one: '$stars estrela ou mais',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 estrelas';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
      zero: 'nenhuma música',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone =>
      'Ainda não há músicas avaliadas aqui. Dê estrelas a uma música em Informações da música.';

  @override
  String get libraryFilterStyle => 'Estilo';

  @override
  String get libraryFilterFindStyle => 'Encontrar um estilo';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return 'Mostrando os $shown maiores de $total estilos. Digite para encontrar os demais.';
  }

  @override
  String get libraryFilterKeepTyping => 'Continue digitando para ver mais.';

  @override
  String libraryFilterNoStyle(String query) {
    return 'Nenhum estilo tem “$query” no nome.';
  }

  @override
  String get libraryFilterLanguage => 'Idioma cantado';

  @override
  String get libraryFilterVoice => 'Voz';

  @override
  String get libraryFilterVocals => 'Com vocais';

  @override
  String get libraryFilterInstrumental => 'Instrumental';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'Relaxado',
      'happy': 'Feliz',
      'sad': 'Triste',
      'aggressive': 'Agressivo',
      'party': 'Festa',
      'other': 'Acústico',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'relaxado',
      'happy': 'feliz',
      'sad': 'triste',
      'aggressive': 'agressivo',
      'party': 'festa',
      'other': 'acústico',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'Clima';

  @override
  String get libraryFilterTempo => 'Andamento';

  @override
  String get libraryTempoAny => 'Qualquer andamento';

  @override
  String libraryTempoUnder(int bpm) {
    return 'Abaixo de $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM ou mais';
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
  String get libraryTempoMedium => 'Médio';

  @override
  String get libraryTempoFast => 'Rápido';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return 'abaixo de $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm ou mais';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar todas as $count músicas',
      one: 'Mostrar a música',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count músicas',
      one: 'Mostrar $count música',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'Nenhuma música corresponde';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders pastas',
      one: '$folders pasta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs músicas',
      one: '$songs música',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(Raiz das músicas)';

  @override
  String get libraryPlayNext => 'Tocar a seguir';

  @override
  String get libraryAddToEndOfQueue => 'Adicionar ao fim da fila';

  @override
  String get libraryAddToPlaylist => 'Adicionar à playlist…';

  @override
  String get libraryGoToAlbum => 'Ir para o álbum';

  @override
  String get libraryGoToArtist => 'Ir para o artista';

  @override
  String get libraryLoadError => 'Não foi possível carregar suas músicas.';

  @override
  String get libraryTryAgain => 'Tentar de novo';

  @override
  String get stylesAnalysingText =>
      'Os números mostram as músicas já analisadas. Eles aumentam conforme a análise avança.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done de $total músicas prontas. Os números mostram as músicas já analisadas.',
      zero: 'Os números mostram as músicas já analisadas.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'A análise não está em execução, então os números incluem só estas músicas. Inicie em Configurações › Recursos de IA.';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas até agora',
      one: '$count música até agora',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'Fixados';

  @override
  String get stylesPickLabels => 'Escolher rótulos';

  @override
  String get stylesNothingPinned =>
      'Nada fixado. Toque em Escolher rótulos para selecionar os estilos que importam para você.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'Idioma cantado';

  @override
  String get stylesMoreStyles => 'Mais estilos';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estilos',
      one: '$count estilo',
    );
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'Mostrar todos os $count estilos, por grupo';
  }

  @override
  String get stylesShowFewer => 'Mostrar menos';

  @override
  String get stylesLanguagesSung => 'Idiomas cantados';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count idiomas',
      one: '$count idioma',
    );
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'Ocultados por você';

  @override
  String get stylesShowAgain => 'Mostrar de novo';

  @override
  String stylesShowsAgain(String label) {
    return '$label volta a aparecer em Estilos';
  }

  @override
  String get stylesBeforeTitle => 'Os estilos aparecem após a análise';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '0 de $total músicas',
      one: '0 de $total música',
    );
    return 'O app ouve cada música uma vez, no seu celular, e a classifica em estilos como J-pop ou Ambient. Ainda não começou: $_temp0 até agora.';
  }

  @override
  String get stylesBeforeStartedText =>
      'O app ouve cada música uma vez, no seu celular, e a classifica em estilos como J-pop ou Ambient. Os primeiros aparecem aqui em breve.';

  @override
  String get stylesBeforeCheck => 'Músicas, álbuns, artistas e pastas funcionam normalmente.';

  @override
  String get stylesMoveUp => 'Mover para cima';

  @override
  String get stylesMoveDown => 'Mover para baixo';

  @override
  String stylesDragHandle(String label) {
    return 'Reordenar $label';
  }

  @override
  String get stylesPickerSubtitle =>
      'Os rótulos fixados aparecem primeiro na aba Estilos. Só são listados os rótulos presentes nas suas músicas.';

  @override
  String get stylesPickerSearch => 'Digite um estilo ou idioma, como K-pop';

  @override
  String get stylesPickerFieldLabel => 'Buscar estilos e idiomas';

  @override
  String get stylesPickerMostSongs => 'Mais músicas';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rótulos',
      one: '$count rótulo',
    );
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'Ainda não há músicas com este rótulo';

  @override
  String get stylesPickerNoMatchText =>
      'Só são listados os estilos e idiomas presentes nas suas músicas.';

  @override
  String get stylesPin => 'Fixar';

  @override
  String get stylesPinToStyles => 'Fixar em Estilos';

  @override
  String get stylesUnpinFromStyles => 'Desafixar de Estilos';

  @override
  String get stylesHideLabel => 'Ocultar este rótulo';

  @override
  String stylesHidden(String label) {
    return '$label não aparece mais em Estilos';
  }

  @override
  String stylesTip(String label) {
    return 'Música errada aqui? Toque em ⋮ ao lado dela e depois em “Não é $label”.';
  }

  @override
  String stylesNotLabel(String label) {
    return 'Não é $label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return 'Removida de $label';
  }

  @override
  String get stylesRemovedByYou => 'Removidas por você';

  @override
  String stylesYouSaidNot(String label) {
    return 'Você disse: não é $label';
  }

  @override
  String get stylesPutBack => 'Colocar de volta';

  @override
  String stylesPutBackIn(String label) {
    return 'Colocar de volta em $label';
  }

  @override
  String get stylesChangesStay => 'Suas alterações são mantidas. Uma nova análise nunca as desfaz.';

  @override
  String get stylesNotStartedTitle => 'Analisando…';

  @override
  String get stylesNotStartedText => 'As músicas aparecem aqui depois que o app as ouvir.';

  @override
  String get stylesEmptyText => 'Você tirou todas. Coloque alguma de volta abaixo.';

  @override
  String get stylesSortTitle => 'Ordenar estilos';

  @override
  String get stylesSortSubtitle => 'Para Mais estilos na aba Estilos';

  @override
  String get stylesSortMost => 'Mais músicas';

  @override
  String get stylesSortMostHint => 'Estilos maiores primeiro';

  @override
  String get stylesSortFewest => 'Menos músicas';

  @override
  String get stylesSortFewestHint => 'Estilos menores primeiro';

  @override
  String get stylesSortAToZ => 'De A a Z';

  @override
  String get stylesSortAToZHint => 'Por nome';

  @override
  String get stylesSortFamily => 'Por família de estilos';

  @override
  String get stylesSortFamilyHint => 'Agrupados, como Pop ou Clássica';

  @override
  String stylesSortButtonLabel(String order) {
    return 'Ordenar estilos: $order. Alterar';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'Mostrar todos os $count estilos';
  }

  @override
  String get stylesHoldToHide => 'Segure um idioma para ocultá-lo.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“$label” ocultado. As $count músicas dele continuam.',
      one: '“$label” ocultado. A $count música dele continua.',
      zero: '“$label” ocultado.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'Nenhuma música aqui';

  @override
  String get stylesEmptyYet => 'Ainda não há músicas aqui';

  @override
  String get mixesAllTitle => 'Todos os mixes por som';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Suas $_temp0, agrupadas no celular pelo jeito que soam. Cada música está em um mix.';
  }

  @override
  String get mixesOnHomeNow => 'No Início agora';

  @override
  String get mixesMore => 'Mais mixes';

  @override
  String get mixesHiddenFromHome => 'Ocultos do Início';

  @override
  String get mixesShowOnHome => 'Mostrar no Início de novo';

  @override
  String mixesShowOnHomeLabel(String title) {
    return 'Mostrar $title no Início de novo';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '“$title” pode aparecer no Início de novo';
  }

  @override
  String get mixesFootnote =>
      'O Início muda estes mixes conforme o que você tocou por último e a hora do dia. Tarde da noite, os mais calmos vêm primeiro.';

  @override
  String mixesNamesTitle(String names) {
    return '$names e mais';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names e mais';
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
    return 'Soa como $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'Principalmente em $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'Soa como $styles · principalmente em $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount músicas',
      one: '$songCount música',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount com canto',
      zero: 'sem canto',
    );
    return '$_temp0 · $_temp1 · escolhidas pelo som';
  }

  @override
  String get mixesSoundsLike => 'Soa como';

  @override
  String get mixesPlay => 'Tocar';

  @override
  String get mixesPlayNext => 'Tocar a seguir';

  @override
  String get mixesAddToEnd => 'Adicionar ao fim da fila';

  @override
  String get mixesAddedToEnd => 'Adicionado ao fim da fila';

  @override
  String get mixesSongIsPlaying => 'Esta música está tocando agora';

  @override
  String get mixesEmptyTitle => 'Ainda não há mixes por som';

  @override
  String get mixesEmptyMessage =>
      'Os mixes por som aparecem aqui depois que suas músicas forem analisadas.';

  @override
  String get mixesLoadError => 'Não foi possível carregar os mixes por som';

  @override
  String get mixesTryAgain => 'Tentar de novo';

  @override
  String get mixesOneTitle => 'Mix por som';

  @override
  String get libraryScanFindingSongs => 'Procurando músicas…';

  @override
  String get libraryScanSavingChanges => 'Atualizando sua biblioteca…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas encontradas',
      one: '$count música encontrada',
      zero: 'Nenhuma música encontrada',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas novas adicionadas',
      one: '$count música nova adicionada',
      zero: 'Nenhuma música nova encontrada',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Sem alterações. $_temp0. Verificado às $time.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Biblioteca atualizada. $_temp0 agora.';
  }

  @override
  String get libraryScanFailed => 'Não foi possível verificar suas músicas. Tente de novo.';

  @override
  String get libraryScanAccessLostTitle => 'O acesso às músicas foi desativado';

  @override
  String get libraryScanAccessLostMessage =>
      'O Android desativou o acesso, geralmente após uma atualização do sistema. Enquanto o acesso não voltar, o app não consegue tocar nem encontrar músicas.';

  @override
  String get libraryScanTurnBackOn => 'Ativar de novo';

  @override
  String get libraryScanTryAgain => 'Tentar de novo';

  @override
  String get libraryScanRescan => 'Verificar biblioteca de novo';

  @override
  String get libraryScanRescanToApply => 'Verificar de novo com estas pastas';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'Músicas direto em $folder';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas · ignoradas',
      one: '$count música · ignorada',
    );
    return '$_temp0';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'Mostrar todas as $count pastas';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'Pastas · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'Nenhuma música encontrada';

  @override
  String get libraryScanNoFoldersMessage =>
      'Ainda não há músicas neste celular. Copie músicas para a pasta Music ou Download e tente de novo.';

  @override
  String get libraryScanFoldersFailed => 'Não foi possível listar suas pastas.';

  @override
  String get libraryScanFoldersPageTitle => 'Pastas de música';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'músicas na sua biblioteca',
      one: 'música na sua biblioteca',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'De todas as $count pastas. Desmarque uma pasta para deixar as músicas dela de fora.',
      one: 'De $count pasta.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount pastas',
      one: '$folderCount pasta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount músicas',
      one: '$songCount música',
    );
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: 'As músicas delas ficam',
      one: 'As músicas dela ficam',
    );
    return 'Ignoradas: $_temp0 com $_temp1. $_temp2 fora do app, mas não são excluídas.';
  }

  @override
  String get libraryScanTickAll => 'Marcar todas as pastas';

  @override
  String get libraryScanNoFolderTicked => 'Marque pelo menos uma pasta.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 após verificar de novo com estas pastas.';
  }

  @override
  String get libraryScanLeaveTitle => 'Verificar de novo com estas pastas?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 após a verificação. Descartar mantém sua biblioteca como está.';
  }

  @override
  String get libraryScanLeaveRescan => 'Verificar';

  @override
  String get libraryScanLeaveDiscard => 'Descartar';

  @override
  String get musicPlacesHeader => 'Onde procurar músicas';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Armazenamento interno · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'Armazenamento interno · nenhuma música encontrada';

  @override
  String get musicPlacesNoneYet => 'Nenhuma música encontrada ainda';

  @override
  String musicPlacesStop(String name) {
    return 'Parar de procurar em $name';
  }

  @override
  String get musicPlacesAdd => 'Adicionar uma pasta';

  @override
  String get musicPlacesAddHint => 'Como uma pasta em um cartão SD';

  @override
  String musicPlacesAddBack(String name) {
    return 'Adicionar $name de novo';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return 'Procurando em $name de novo.';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return 'Parou de procurar em $name. Botão Desfazer disponível.';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'Desfazer: procurar em $name de novo';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Download está fora da lista, e o seletor de pastas do Android não permite escolhê-la. Adicione-a aqui ou escolha outra pasta.';

  @override
  String get musicPlacesMusicOffLine =>
      'Music está fora da lista. Adicione-a aqui ou escolha outra pasta.';

  @override
  String get musicPlacesBothOff =>
      'Music e Download estão fora da lista, e o seletor de pastas do Android não permite escolher Download. Adicione-as aqui ou escolha outra pasta.';

  @override
  String get musicPlacesChooseFolder => 'Escolher uma pasta';

  @override
  String get musicPlacesMusicOff =>
      'O app não procura em Music agora, então as músicas dela ficaram de fora. Elas não foram excluídas.';

  @override
  String get musicPlacesNoSongs =>
      'O app não encontrou músicas nos locais onde procura. Adicione a pasta onde estão suas músicas.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas encontradas.',
      one: '$count música encontrada.',
      zero: 'Nenhuma música nova encontrada.',
    );
    return 'Agora também procurando em $name. $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas encontradas lá.',
      one: '$count música encontrada lá.',
      zero: 'Nenhuma música encontrada lá.',
    );
    return 'Agora também procurando em $name. $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return 'Parou de procurar em $name';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'O app já procura em $name e encontrou $count músicas lá.',
      one: 'O app já procura em $name e encontrou $count música lá.',
      zero: 'O app já procura em $name, mas não encontrou músicas lá.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'Não é possível usar essa pasta. Escolha uma pasta no armazenamento do celular ou em um cartão SD.';

  @override
  String get musicPlacesPickAgain => 'Escolher de novo';

  @override
  String get musicPlacesOtherHeader => 'Outros locais';

  @override
  String get musicPlacesOtherAdd => 'Adicionar pasta';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Etapa $step de $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Suas músicas, no seu celular';

  @override
  String get onboardingGetStarted => 'Começar';

  @override
  String get onboardingPermissionTitle => 'Permitir acesso às músicas';

  @override
  String get onboardingAllowAccess => 'Permitir acesso';

  @override
  String get onboardingDeniedTitle => 'Acesso às músicas desativado';

  @override
  String get onboardingOpenAppSettings => 'Abrir configurações do app';

  @override
  String get onboardingTryAgain => 'Tentar de novo';

  @override
  String get onboardingFoldersTitle => 'Escolher pastas de música';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingAnalysisTitle => 'Análise de músicas';

  @override
  String get onboardingAnalysisQuestion => 'Quando ela deve rodar?';

  @override
  String get onboardingAnalysisStartNow => 'Começar agora';

  @override
  String get onboardingAnalysisStartNowHint =>
      'Roda em segundo plano. Mais rápido com o celular carregando.';

  @override
  String get onboardingAnalysisWhileCharging => 'Só durante a recarga';

  @override
  String get onboardingAnalysisWhileChargingHint => 'Economiza bateria, mas demora mais.';

  @override
  String get onboardingAnalysisNotNow => 'Agora não';

  @override
  String get onboardingAnalysisNotNowHint =>
      'Você pode iniciar depois em Configurações › Recursos de IA.';

  @override
  String get onboardingAnalysisNotificationsNote =>
      'Depois de Concluir, o Android pergunta se o app pode enviar notificações: a análise mostra o progresso nelas.';

  @override
  String get onboardingDone => 'Concluir';

  @override
  String get settingsGroupLibrary => 'Biblioteca';

  @override
  String get settingsMusicFolders => 'Pastas de música';

  @override
  String get settingsMusicFoldersSubtitle => 'Escolha as pastas a verificar';

  @override
  String get settingsRescan => 'Verificar biblioteca de novo';

  @override
  String get settingsRescanRunning => 'Verificando suas músicas…';

  @override
  String get settingsRescanAccessLost =>
      'O acesso às músicas está desativado. Toque para ativar de novo.';

  @override
  String get settingsRescanFailed =>
      'Não foi possível verificar suas músicas. Toque para tentar de novo.';

  @override
  String get settingsDeleteWithoutAsking => 'Excluir sem perguntar';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'Desativado. O Android pergunta antes de cada exclusão e cada Desfazer. Permita este app em Gerenciamento de mídia (Samsung: Gerenciar mídia).';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle =>
      'Desativado. O Suzu pergunta antes de cada exclusão.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'As músicas vão para a lixeira do celular sem aviso. Desfazer ainda as traz de volta.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'Não foi possível abrir as configurações. Abra o app Configurações e procure por Gerenciamento de mídia ou Gerenciar mídia.';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      'Excluir sem perguntar está ativado. Músicas excluídas ainda vão para a lixeira do celular.';

  @override
  String get settingsGroupAi => 'Recursos de IA';

  @override
  String get settingsAiSwitch => 'Análise de músicas e sugestões';

  @override
  String get settingsAiOnSubtitle => 'Tags, sugestões e mixes por som são exibidos.';

  @override
  String get settingsAiOffSubtitle => 'Desativado. Tags, sugestões e mixes por som ficam ocultos.';

  @override
  String get settingsAiOnPhone => 'A análise acontece no seu celular. Nada é enviado.';

  @override
  String get settingsAiOffSnack =>
      'Recursos de IA desativados. Tags, sugestões e mixes por som ficam ocultos.';

  @override
  String get settingsAiOnSnack => 'Recursos de IA ativados';

  @override
  String get settingsGroupLook => 'Aparência';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Escuro';

  @override
  String get settingsThemeSystem => 'Seguir o sistema';

  @override
  String get settingsThemeCandy => 'Doce';

  @override
  String get settingsThemeSky => 'Céu';

  @override
  String get settingsThemeCloud => 'Nuvem';

  @override
  String get settingsThemeFox => 'Raposa';

  @override
  String get settingsColoursFollowSong => 'Cores seguem a música';

  @override
  String get settingsColoursFollowSongNote =>
      'O fundo e os botões usam as cores da capa da música que está tocando.';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'Os botões e Tocando agora usam as cores da capa da música que está tocando.';

  @override
  String get settingsColoursFollowSongNoteOff =>
      'Desativado. As cores são as mesmas em todas as músicas.';

  @override
  String get allFeaturesTitle => 'Todos os recursos';

  @override
  String get allFeaturesRowSubtitle => 'O que o Suzu faz';

  @override
  String allFeaturesIntro(int count) {
    return 'O que o Suzu faz, em $count recursos.';
  }

  @override
  String get featureGroupUnderstands => 'Ele entende suas músicas';

  @override
  String get featureGroupSound => 'Som';

  @override
  String get featureGroupPlayAlong => 'Toque junto';

  @override
  String get featureGroupLibrary => 'Sua biblioteca';

  @override
  String get featureGroupPhone => 'Em todo o celular';

  @override
  String get featureSongAnalysisName => 'Análise de músicas';

  @override
  String get featureSongAnalysisLine =>
      'A IA do celular identifica estilo, clima, andamento, tom e idioma de cada música.';

  @override
  String get featureSearchName => 'Busca pela sensação';

  @override
  String get featureSearchLine => 'Busque por clima, estilo, idioma, voz e instrumento.';

  @override
  String get featureSmartPlaylistsName => 'Playlists inteligentes';

  @override
  String get featureSmartPlaylistsLine =>
      'Defina as regras uma vez; as músicas que combinam entram sozinhas.';

  @override
  String get featureSoundMixesName => 'Mixes por som';

  @override
  String get featureSoundMixesLine =>
      'O Início agrupa sua biblioteca em mixes de músicas que soam parecidas.';

  @override
  String get featureMusicMapName => 'Mapa musical';

  @override
  String get featureMusicMapLine =>
      'Sua música como uma pequena cidade, com um bairro para cada tipo de música.';

  @override
  String get featureMoreLikeThisName => 'Mais como esta';

  @override
  String get featureMoreLikeThisLine =>
      'Músicas da sua biblioteca que soam parecidas com a que está tocando.';

  @override
  String get featureShuffleSimilarityName => 'Aleatório por semelhança';

  @override
  String get featureShuffleSimilarityLine => 'Cada próxima música soa como a anterior.';

  @override
  String get featureEqualizerName => 'Equalizador';

  @override
  String get featureEqualizerLine =>
      'Simples ou Avançado, com 8.850 correções de fones de ouvido incluídas.';

  @override
  String get featureLoudnessName => 'Nivelamento de volume';

  @override
  String get featureLoudnessLine =>
      'Toda música toca em um volume parecido: Baixo, Normal ou Alto.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => 'Onze efeitos e sons prontos. Salve seus próprios sons.';

  @override
  String get featureSongFileLine =>
      'Um arquivo novo com seus efeitos, velocidade e afinação. O original continua igual.';

  @override
  String get featureSpeedPitchName => 'Velocidade e afinação';

  @override
  String get featureSpeedPitchLine =>
      'Da metade ao dobro da velocidade, e seis semitons para cima ou para baixo.';

  @override
  String get featureChordsName => 'Acordes';

  @override
  String get featureChordsLine =>
      'Os acordes enquanto a música toca, para violão, piano, baixo e ukulele.';

  @override
  String get featureProgressionsName => 'Progressões de acordes';

  @override
  String get featureProgressionsLine =>
      'Os acordes que se repetem, pelo nome. Vá direto até eles e veja quais músicas têm a mesma progressão.';

  @override
  String get featureLyricsName => 'Letras em karaokê';

  @override
  String get featureLyricsLine =>
      'A letra acompanha a música linha por linha ou palavra por palavra.';

  @override
  String get featureTrimName => 'Cortar música';

  @override
  String get featureTrimLine => 'Corte o silêncio ou o ruído do começo ou do fim de uma música.';

  @override
  String get featureEditTagsName => 'Editar tags';

  @override
  String get featureEditTagsLine => 'Título, artista, álbum, capa, letra e mais, com Desfazer.';

  @override
  String get featureStatsName => 'Suas estatísticas';

  @override
  String get featureStatsLine =>
      'Quanto tempo você ouviu, quando e quais artistas. Contado no seu celular.';

  @override
  String get featureFavouritesName => 'Favoritas e avaliações';

  @override
  String get featureFavouritesLine =>
      'Um coração e de 1 a 5 estrelas. Os dois valem como regras de playlist.';

  @override
  String get featurePlaylistFilesName => 'Importar e exportar playlists';

  @override
  String get featurePlaylistFilesLine =>
      'Importa M3U e M3U8; exporta sozinhas ou em um zip com as músicas.';

  @override
  String get featureBackupName => 'Backup';

  @override
  String get featureBackupLine =>
      'Playlists, configurações e análise de músicas, em uma pasta que você escolher.';

  @override
  String get featureDeleteName => 'Excluir com Desfazer';

  @override
  String get featureDeleteLine => 'Músicas excluídas vão primeiro para a lixeira do celular.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'Suas playlists, mixes por som, pastas e artistas no carro.';

  @override
  String get featureWidgetsName => 'Widgets';

  @override
  String get featureWidgetsLine =>
      'Dois widgets na tela inicial: tocar e pular, e Curtir no maior.';

  @override
  String get featureSleepTimerName => 'Timer para dormir';

  @override
  String get featureSleepTimerLine =>
      'Diminui o volume após alguns minutos ou para no fim da música.';

  @override
  String get featureThemesName => 'Temas';

  @override
  String get featureThemesLine => 'Claro, Escuro, preto AMOLED e quatro temas em tons pastel.';

  @override
  String get featureLanguagesName => 'Onze idiomas';

  @override
  String get featureLanguagesLine => 'Escolha o idioma do app nas Configurações.';

  @override
  String get featureTourLabel => 'O que o Suzu faz';

  @override
  String get featureTourSkip => 'Pular';

  @override
  String get featureTourNext => 'Avançar';

  @override
  String get featureTourDone => 'OK, vamos lá';

  @override
  String get featureTourSeeAll => 'Ver todos os recursos';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number de $count: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'O Suzu entende suas músicas';

  @override
  String get featureTourAnalysisText =>
      'A IA do celular ouve cada música uma vez e identifica estilo, clima, andamento, tom e o idioma cantado.';

  @override
  String get featureTourMapTitle => 'Sua música como uma pequena cidade';

  @override
  String get featureTourMapText =>
      'Cada bairro é um dos seus estilos. Visite um deles, ou desenhe um passeio e o Suzu toca músicas pelo caminho.';

  @override
  String get featureTourMapCaption => 'As músicas tocam na ordem do seu passeio';

  @override
  String get featureTourSmartTitle => 'Playlists que se atualizam sozinhas';

  @override
  String get featureTourSmartText =>
      'Defina as regras uma vez, como um clima e um andamento. Músicas novas que combinam entram sozinhas.';

  @override
  String get featureTourEffectsTitle => 'Deixe qualquer música do seu jeito';

  @override
  String get featureTourEffectsText =>
      'O EQ & FX tem onze efeitos e sons prontos. Salve seus próprios sons, ou salve a música como um arquivo novo.';

  @override
  String get featureTourChordsTitle => 'Toque junto com os acordes';

  @override
  String get featureTourChordsText =>
      'Veja os acordes enquanto a música toca, para violão, piano, baixo ou ukulele. O Suzu diz o nome da progressão que se repete, e um toque leva você até ela.';

  @override
  String get featureTourSimilarTitle => 'Mais como esta';

  @override
  String get featureTourSimilarText =>
      'Toque músicas que soam parecidas com a que você adora, ou use o aleatório para uma música levar à outra.';

  @override
  String featureTourSampleSong(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {
      'a': 'Lanternas de Papel',
      'b': 'Porto Calmo',
      'c': 'Guarda-chuva de Lata',
      'd': 'Bonde da Manhã',
      'e': 'Órbita Serena',
      'other': 'Jardim de Vidro',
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
  String get featureTourSampleSound => 'Volta de madrugada';

  @override
  String featureTourRuleMood(String mood) {
    return 'Clima é $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'Andamento abaixo de $tempo';
  }

  @override
  String get featureTourJoinCaption => 'Músicas novas que combinam entram sozinhas';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return 'Mais como $title';
  }

  @override
  String get featureTourShuffleCaption =>
      'Aleatório por semelhança: cada próxima música soa como a anterior';

  @override
  String get settingsGroupAbout => 'Sobre';

  @override
  String get settingsAbout => 'Sobre e créditos';

  @override
  String get settingsAboutSubtitle => 'Novidades, licenças';

  @override
  String get settingsEssentiaCredit =>
      'Análise musical por Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get settingsOpenSourceTitle => 'Código aberto (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'Créditos';

  @override
  String get settingsCreditEssentiaModels => 'Modelos do Essentia';

  @override
  String get settingsCreditEssentiaModelsText =>
      'Estilo, canto, clima, dançabilidade, festa, acústico, eletrônico e instrumentos. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Biblioteca Essentia';

  @override
  String get settingsCreditEssentiaLibraryText => 'Andamento e tom. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'O idioma cantado, com o modelo “base” da OpenAI executado pelo whisper.cpp. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText =>
      'Acordes, com o modelo BTC de Jonggwon Park e outros. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'Acordes detalhados. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'Fontes e ícones';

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
  String get settingsAllLicences => 'Todas as licenças de código aberto';

  @override
  String get settingsOpenSourceRowSubtitle => 'Ver o código';

  @override
  String get aboutSourceSheetTitle => 'Gratuito e de código aberto';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'Qualquer pessoa pode ler o código';

  @override
  String get aboutSourceFactReadText =>
      'Assim, qualquer pessoa pode conferir o que o app faz com sua música e seus dados.';

  @override
  String get aboutSourceFactShare => 'Qualquer pessoa pode alterar e compartilhar';

  @override
  String get aboutSourceFactShareText =>
      'Versões alteradas precisam continuar abertas sob a mesma licença.';

  @override
  String get aboutSourceClose => 'Fechar';

  @override
  String get aboutSourceOpenCode => 'Abrir o código';

  @override
  String get aboutPrivacyPolicy => 'Política de privacidade';

  @override
  String get aboutPrivacyPolicySubtitle => 'O que o Suzu lê, guarda e envia';

  @override
  String aboutSourceNotOpened(String address) {
    return 'Nenhum app conseguiu abrir $address';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return 'Novidades da versão $version';
  }

  @override
  String get aboutWhatsNewSeeAll => 'Ver todas as novidades';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Correção de fones de ouvido por Jaakko Pasanen, com medições de oratory1990 e crinacle. MIT';

  @override
  String get settingsReanalyse => 'Analisar biblioteca de novo';

  @override
  String get settingsReanalyseSubtitle => 'Ouvir todas as músicas de novo';

  @override
  String get settingsReanalyseTitle => 'Analisar sua biblioteca de novo?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'O app ouve todas as $count músicas de novo e faz novos palpites de estilo, idioma, clima, instrumentos, andamento e tom.',
      one:
          'O app ouve sua $count música de novo e faz novos palpites de estilo, idioma, clima, instrumentos, andamento e tom.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'Isso demora um pouco';

  @override
  String get settingsReanalyseFactTimeText =>
      'Ele ouve cada música, então uma biblioteca grande demora mais';

  @override
  String get settingsReanalyseFactBackground => 'Roda em segundo plano';

  @override
  String get settingsReanalyseFactBackgroundText => 'Você pode continuar ouvindo.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'Só enquanto o celular carrega, como você escolheu. Você pode continuar ouvindo.';

  @override
  String get settingsReanalyseFactFixes => 'Suas correções são mantidas';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count músicas com tags que você alterou mantêm sua resposta. Uma nova análise nunca sobrescreve uma correção.',
      one:
          '$count música com tags que você alterou mantém sua resposta. Uma nova análise nunca sobrescreve uma correção.',
      zero: 'As tags que você altera nunca são sobrescritas.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'Cancelar';

  @override
  String get settingsReanalyseConfirm => 'Analisar de novo';

  @override
  String get settingsReanalyseStarted => 'Nova análise iniciada. Ela roda em segundo plano.';

  @override
  String get settingsReanalyseStop => 'Cancelar';

  @override
  String get settingsReanalyseStopped =>
      'Nova análise interrompida. As músicas que ela ainda não alcançou mantêm suas tags.';

  @override
  String get settingsThemeAmoled => 'Preto AMOLED';

  @override
  String get settingsThemeSheetSubtitle => 'Muda as cores do app inteiro.';

  @override
  String get settingsThemeDone => 'Concluir';

  @override
  String get settingsThemeSystemNoteNowDark => 'Claro ou escuro, igual ao celular. Agora: escuro.';

  @override
  String get settingsThemeSystemNoteNowLight => 'Claro ou escuro, igual ao celular. Agora: claro.';

  @override
  String get settingsThemeSystemNowDark => 'Seguir o sistema · agora escuro';

  @override
  String get settingsThemeSystemNowLight => 'Seguir o sistema · agora claro';

  @override
  String get settingsAppLanguage => 'Idioma do app';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'Idioma do celular ($language)';
  }

  @override
  String get appLanguageOwnName => 'Português (Brasil)';

  @override
  String get appLanguagePhoneTitle => 'Idioma do celular';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, das configurações do celular';
  }

  @override
  String get appLanguageSearchHint => 'Encontrar um idioma';

  @override
  String appLanguageNoMatch(String query) {
    return 'Nenhum idioma corresponde a “$query”';
  }

  @override
  String get appLanguageNoMatchHint => 'Tente o nome em inglês, como German.';

  @override
  String get settingsCreditInstruments => 'Modelo de instrumentos';

  @override
  String get settingsCreditInstrumentsText =>
      'Treinado no conjunto de dados MTG-Jamendo por Pablo Alonso (MTG). CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'Bibliotecas';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'Domínio público';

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
    return 'Nova playlist $number';
  }

  @override
  String get homeRecentlyPlayed => 'Tocadas recentemente';

  @override
  String get homeRecentEmpty => 'As músicas que você tocar aparecem aqui.';

  @override
  String get homeFavourites => 'Favoritas';

  @override
  String get homeFavouritesEmpty => 'Toque no coração de qualquer música para guardá-la aqui.';

  @override
  String get homeMostPlayed => 'Mais tocadas este mês';

  @override
  String get homeMostPlayedEmpty =>
      'Suas músicas mais tocadas aparecem aqui depois de alguns dias ouvindo.';

  @override
  String get homeMostPlayedNoHistory =>
      'Suas músicas mais tocadas aparecem aqui quando você começar a ouvir.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproduções',
      one: '$count reprodução',
    );
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return 'Tocar $title';
  }

  @override
  String get homeMoreLikeTitle => 'Mais como o que você ouviu';

  @override
  String homeMoreLikeSubtitle(String title) {
    return 'Soa parecido com $title';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names e mais';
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
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 · escolhidas pelo som';
  }

  @override
  String get homeMixWhyLibrary => 'Escolhidos pelo som na sua biblioteca.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'esta manhã',
      'afternoon': 'esta tarde',
      'other': 'esta noite',
    });
    return 'Soam parecidos com suas últimas músicas, para $_temp0.';
  }

  @override
  String get homeMixWhyLateNight =>
      'Mixes mais calmos para o fim da noite, depois das suas últimas músicas.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver todos os $count mixes',
      one: 'Ver $count mix',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'Ocultar esta seção';

  @override
  String homeMixHidden(String title) {
    return '“$title” ocultado. Não voltará ao Início.';
  }

  @override
  String homeRowHidden(String title) {
    return '“$title” ocultado';
  }

  @override
  String homeCollapseRow(String title) {
    return 'Recolher $title';
  }

  @override
  String homeExpandRow(String title) {
    return 'Expandir $title';
  }

  @override
  String homeRowMoreFor(String title) {
    return 'Mais opções para $title';
  }

  @override
  String get homeAccessLostTitle => 'O acesso às músicas foi desativado';

  @override
  String get homeAccessLostMessage =>
      'O Android desativou o acesso, geralmente após uma atualização do sistema. Enquanto o acesso não voltar, o app não consegue tocar nem encontrar músicas.';

  @override
  String get homeAccessTurnOn => 'Ativar de novo';

  @override
  String get homeNoMusicTitle => 'Nenhuma música encontrada neste celular';

  @override
  String get homeNoMusicMessage =>
      'O app procurou em Music e Download. Coloque músicas lá ou escolha a pasta onde estão suas músicas.';

  @override
  String get homeChooseFolder => 'Escolher pasta de músicas';

  @override
  String get homeScanAgain => 'Verificar de novo';

  @override
  String get homeLoadError => 'Não foi possível carregar o Início';

  @override
  String get homeTryAgain => 'Tentar de novo';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'esta manhã',
      'afternoon': 'esta tarde',
      'other': 'esta noite',
    });
    return 'Soam parecidos com suas últimas músicas de $style, para $_temp0.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'Mixes mais calmos para o fim da noite, depois das suas músicas de $style.';
  }

  @override
  String get homeYourLibrary => 'Sua biblioteca';

  @override
  String get homeTileShuffleAll => 'Tudo aleatório';

  @override
  String get homeTileFavouritesHint => 'Suas curtidas';

  @override
  String get homeTileFolders => 'Pastas';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas',
      one: '$count pasta',
    );
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nas suas músicas',
      one: '$count nas suas músicas',
      zero: 'Nenhuma ainda',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'Exportar todas as playlists';

  @override
  String get playlistsNew => 'Nova playlist';

  @override
  String get playlistsFavourites => 'Favoritas';

  @override
  String get playlistsFavouritesHint => 'Músicas curtidas · toque no coração de qualquer música';

  @override
  String get playlistsNone => 'Ainda não há playlists. Toque em Nova playlist para criar uma.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
      zero: 'Nenhuma música ainda',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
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
    return 'Tocar $name';
  }

  @override
  String playlistsPlaying(String name) {
    return 'Tocando “$name”';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return 'Ainda não há músicas em “$name”';
  }

  @override
  String get playlistsOpenMenu => 'Abrir menu';

  @override
  String get playlistsAddSongs => 'Adicionar músicas';

  @override
  String addSongsTitle(String name) {
    return 'Adicionar músicas a “$name”';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 nela agora';
  }

  @override
  String get addSongsSearch => 'Buscar nas suas músicas';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · Já adicionada';
  }

  @override
  String addSongsNone(String query) {
    return 'Nenhuma música corresponde a “$query”.';
  }

  @override
  String addSongsMore(int shown, int count) {
    return 'Mostrando $shown de $count músicas. Digite para encontrar mais.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas adicionadas',
      one: '$count música adicionada',
    );
    return '$_temp0 a “$name”';
  }

  @override
  String get addSongsPick => 'Escolha músicas para adicionar';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adicionar $count músicas',
      one: 'Adicionar $count música',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas aqui',
      one: '$count música aqui',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 · Já adicionadas';
  }

  @override
  String get playlistsRename => 'Renomear';

  @override
  String get playlistsReorder => 'Reordenar';

  @override
  String get playlistsSelectSongs => 'Selecionar músicas';

  @override
  String get playlistsShuffleOptions => 'Opções de aleatório';

  @override
  String get playlistsSortMyOrder => 'Minha ordem';

  @override
  String get playlistsSortMyOrderHint => 'Segure uma música e arraste para mudar esta ordem';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total músicas',
      one: '$total música',
    );
    return '$shown de $_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total músicas',
      one: '$total música',
    );
    return '$shown de $_temp0 até agora';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'Criada com as regras que você definiu. Ela se atualiza sozinha.';

  @override
  String get smartNoteAiTags =>
      'Criada com as regras que você definiu. Usa tags de IA, com suas correções, e se atualiza sozinha quando as tags mudam.';

  @override
  String get playlistsExport => 'Exportar';

  @override
  String get playlistsDelete => 'Excluir';

  @override
  String playlistsCreated(String name) {
    return '“$name” criada';
  }

  @override
  String get playlistsOpen => 'Abrir';

  @override
  String playlistsDeleted(String name) {
    return 'Playlist “$name” excluída';
  }

  @override
  String playlistsRenamed(String name) {
    return 'Renomeada para “$name”';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'Não foi possível desfazer. Outra playlist se chama “$name” agora.';
  }

  @override
  String playlistsRemoved(String title) {
    return '“$title” removida';
  }

  @override
  String get playlistsDone => 'Concluir';

  @override
  String get playlistsOrderSaved => 'Nova ordem salva';

  @override
  String playlistsSortedBy(String sort) {
    return 'As músicas estão ordenadas por $sort';
  }

  @override
  String get playlistsFilterIsOn => 'Há um filtro ativo';

  @override
  String get playlistsUseMyOrder => 'Usar minha ordem';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'Modo de arrastar. $songs em $name. Concluir fica no canto superior direito.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, posição $place de $total';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return 'Posição $place de $total';
  }

  @override
  String get playlistsMoveSongs => 'Mover músicas';

  @override
  String get playlistsOrderUp => 'Mover para cima';

  @override
  String get playlistsOrderDown => 'Mover para baixo';

  @override
  String get playlistsRemoveFromPlaylist => 'Remover da playlist';

  @override
  String get playlistsEmptyTitle => 'Ainda não há músicas';

  @override
  String get playlistsEmptyText => 'Use ⋮ › Adicionar à playlist em qualquer música.';

  @override
  String get playlistsGoToSongs => 'Ir para suas músicas';

  @override
  String get playlistsFavouritesEmptyTitle => 'Ainda não há favoritas';

  @override
  String get playlistsFavouritesEmptyText =>
      'Toque no coração de qualquer música para guardá-la aqui.';

  @override
  String get playlistsLoadFailed => 'Não foi possível carregar suas playlists';

  @override
  String get playlistsTryAgain => 'Tentar de novo';

  @override
  String get playlistsNameNewTitle => 'Nova playlist';

  @override
  String get playlistsNameRenameTitle => 'Renomear playlist';

  @override
  String get playlistsNameNewSubtitle =>
      'Ela começa vazia. Adicione músicas com ⋮ › Adicionar à playlist em qualquer música.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '“$title” entra primeiro.';
  }

  @override
  String get playlistsNameField => 'Nome';

  @override
  String get playlistsNameEmpty => 'Digite um nome primeiro.';

  @override
  String playlistsNameTaken(String name) {
    return 'Você já tem uma playlist chamada “$name”.';
  }

  @override
  String get playlistsCancel => 'Cancelar';

  @override
  String get playlistsCreate => 'Criar';

  @override
  String get playlistsAddTitle => 'Adicionar à playlist';

  @override
  String get playlistsAddNewHint => 'Dê um nome e esta música entra primeiro';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas removidas',
      one: '$count música removida',
    );
    return '$_temp0 de “$name”';
  }

  @override
  String get smartSectionTitle => 'Playlists inteligentes';

  @override
  String get smartSectionSubtitle => 'Criadas com as regras que você definiu.';

  @override
  String get smartNew => 'Nova playlist inteligente';

  @override
  String get smartNewHint => 'Escolha regras, como Idioma é japonês';

  @override
  String get smartNewHintAiOff => 'Escolha regras, como Avaliação é 4 estrelas ou mais';

  @override
  String get smartNeedsAi => 'Precisa dos recursos de IA. Eles estão desativados em Configurações.';

  @override
  String get smartNeedsAiTitle => 'Esta playlist precisa dos recursos de IA';

  @override
  String smartNewNumbered(int number) {
    return 'Nova playlist inteligente $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
      zero: 'Nenhuma música corresponde',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas até agora',
      one: '$count música até agora',
      zero: 'Nenhuma música corresponde até agora',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' e ';

  @override
  String get smartValuesOr => ' ou ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Estilo',
      'mood': 'Clima',
      'energy': 'Energia',
      'instrument': 'Instrumento',
      'bpm': 'Andamento (BPM)',
      'key': 'Tom',
      'vocals': 'Vocais',
      'language': 'Idioma',
      'artist': 'Artista',
      'album': 'Álbum',
      'folder': 'Pasta',
      'progression': 'Progressão de acordes',
      'year': 'Ano de lançamento',
      'length': 'Duração',
      'plays': 'Número de reproduções',
      'liked': 'Favorita',
      'other': 'Avaliação',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Estilo',
      'mood': 'Clima',
      'energy': 'Energia',
      'instrument': 'Instrumento',
      'bpm': 'BPM',
      'key': 'Tom',
      'vocals': 'Vocais',
      'language': 'Idioma',
      'artist': 'Artista',
      'album': 'Álbum',
      'folder': 'Pasta',
      'progression': 'Progressão de acordes',
      'year': 'Ano',
      'length': 'Duração',
      'plays': 'Tocada',
      'liked': 'Favorita',
      'other': 'Avaliação',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'é',
      'isNot': 'não é',
      'has': 'tem',
      'hasNo': 'não tem',
      'isIn': 'está em',
      'isNotIn': 'não está em',
      'below': 'abaixo de',
      'orMore': 'ou mais',
      'between': 'entre',
      'before': 'antes de',
      'from': 'a partir de',
      'moreThan': 'mais de',
      'longerThan': 'Duração maior que',
      'shorterThan': 'Duração menor que',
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
      'style': 'Ex.: K-pop ou Barroco',
      'mood': 'Relaxado, feliz, triste, agressivo, festa, acústico',
      'energy': 'Calma, moderada ou enérgica',
      'instrument': 'Piano, sintetizador, bateria, violão, violino',
      'bpm': 'Ex.: abaixo de 100, ou 120 ou mais',
      'key': 'Ex.: C maior',
      'vocals': 'Com canto ou instrumental',
      'language': 'Idioma cantado, como japonês',
      'artist': 'Um ou mais artistas',
      'album': 'Um ou mais álbuns',
      'folder': 'Onde estão os arquivos',
      'progression': 'Ex.: 1-5-6-4 · Progressão Axis',
      'year': 'Ex.: a partir de 2015',
      'length': 'Ex.: menos de 5:00',
      'plays': 'Ex.: mais de 10 vezes',
      'liked': 'Curtida ou não',
      'other': 'Ex.: 4 estrelas ou mais',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'Calma',
      'steady': 'Moderada',
      'other': 'Enérgica',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'calma',
      'steady': 'moderada',
      'other': 'enérgica',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'Sim, tem canto';

  @override
  String get smartVocalsNo => 'Não, instrumental';

  @override
  String get smartLikedYes => 'Curtida';

  @override
  String get smartLikedNo => 'Não curtida';

  @override
  String get smartYes => 'sim';

  @override
  String get smartNo => 'não';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 estrelas',
      'fourOrMore': '4 estrelas ou mais',
      'threeOrMore': '3 estrelas ou mais',
      'twoOrMore': '2 estrelas ou mais',
      'rated': 'Avaliada',
      'other': 'Sem avaliação',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 estrelas',
      'fourOrMore': '4 estrelas ou mais',
      'threeOrMore': '3 estrelas ou mais',
      'twoOrMore': '2 estrelas ou mais',
      'rated': 'qualquer',
      'other': 'nenhuma',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (pasta principal)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vezes',
      one: '$count vez',
    );
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from e $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number ou mais';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from a $to';
  }

  @override
  String get smartLengthAny => 'Qualquer duração';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'Sem duração mínima';

  @override
  String get smartLengthNoLongest => 'Sem duração máxima';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '$hours hora',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds segundos',
      one: '$seconds segundo',
    );
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'Editar regras';

  @override
  String get smartRename => 'Renomear';

  @override
  String get smartDelete => 'Excluir';

  @override
  String get smartEmptyTitle => 'Nenhuma música corresponde agora';

  @override
  String get smartEmptyText => 'Mude as regras para incluir mais músicas.';

  @override
  String get smartAnalysisRunning =>
      'A análise ainda está em andamento, então mais músicas podem corresponder depois.';

  @override
  String get smartBuilderEditTitle => 'Editar regras';

  @override
  String get smartAiOffNote =>
      'Os recursos de IA estão desativados, então regras de estilo, clima, instrumentos, andamento, tom, vocais e idioma não podem ser adicionadas nem alteradas.';

  @override
  String get smartRulesHeading => 'Músicas que atendem a todas as regras';

  @override
  String get smartAiTag => 'Tag de IA';

  @override
  String get smartRuleOff => 'Não dá para alterar com os recursos de IA desativados';

  @override
  String smartChangeRule(String rule) {
    return 'Alterar regra: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'Remover regra: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '“$rule” removida';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ainda não há regras, então todas as $count músicas correspondem. Adicione uma regra para restringir.',
      one:
          'Ainda não há regras, então $count música corresponde. Adicione uma regra para restringir.',
      zero: 'Ainda não há regras. Adicione uma para escolher as músicas.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'Adicionar regra';

  @override
  String get smartNone => 'Nenhuma';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'músicas correspondem',
      one: 'música corresponde',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'músicas correspondem até agora',
      one: 'música corresponde até agora',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…e mais $count músicas',
      one: '…e mais $count música',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'Nenhuma música corresponde';

  @override
  String get smartNoMatchText => 'Remova uma regra ou escolha mais valores em uma delas.';

  @override
  String get smartNoMusicTitle => 'Ainda não há músicas na sua biblioteca';

  @override
  String get smartNoMusicText =>
      'As músicas que atendem às suas regras aparecem aqui quando o app encontrar músicas.';

  @override
  String get smartNoMatchTextSoFar =>
      'A análise ainda está em andamento, então mais músicas podem corresponder depois. Remova uma regra ou escolha mais valores em uma delas.';

  @override
  String get smartSave => 'Salvar';

  @override
  String get smartSaveChanges => 'Salvar alterações';

  @override
  String get smartNeedRule => 'Adicione pelo menos uma regra primeiro';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '“$name” salva · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '“$name” salva';
  }

  @override
  String get smartOpen => 'Abrir';

  @override
  String get smartAddRuleSubtitle => 'As músicas precisam atender a todas as regras.';

  @override
  String get smartGroupAi => 'Tags de IA';

  @override
  String get smartGroupChords => 'Dos acordes';

  @override
  String get smartGroupFiles => 'Seus arquivos e o que você ouve';

  @override
  String get smartAiOffGroupNote =>
      'Os recursos de IA estão desativados. Ative-os em Configurações para usar estas regras.';

  @override
  String get smartFieldInUse => 'Em uso · toque para mudar';

  @override
  String get smartFieldOffAi => 'Desativado com os recursos de IA desligados';

  @override
  String get smartFromFiles => 'Dos seus arquivos de música.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'Uma música pode ter vários climas, como feliz e festa.',
      'energy': 'Com base na dançabilidade e no clima, em uma escala de Calma a Enérgica.',
      'language': 'Idioma cantado. Só aparece quando a IA tem certeza.',
      'folder': 'Músicas em subpastas também contam.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'Batidas por minuto. Lento é abaixo de $mediumFrom, rápido é $fastFrom ou mais.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas têm um ano nas tags. As demais nunca correspondem.',
      one: '$count música tem um ano nas tags. As demais nunca correspondem.',
    );
    return '$withYear de $_temp0';
  }

  @override
  String get smartNoPlays => 'Ainda não há histórico. A contagem começa na primeira reprodução.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Buscar estilos',
      'key': 'Buscar tons',
      'language': 'Buscar idiomas',
      'artist': 'Buscar artistas',
      'album': 'Buscar álbuns',
      'other': 'Buscar pastas',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return 'Mais $count. Digite para encontrá-los.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'Nada detectado nas suas músicas ainda.',
      'other': 'Nada nas suas músicas ainda.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return 'Nada chamado “$query”.';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'Vezes', 'other': 'Ano'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'De';

  @override
  String get smartTo => 'Até';

  @override
  String get smartAnd => 'e';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'músicas correspondem com esta regra',
      one: 'música corresponde com esta regra',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'músicas correspondem com esta regra até agora',
      one: 'música corresponde com esta regra até agora',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'Escolha pelo menos um para ver quantas músicas correspondem';

  @override
  String get smartPickNumberToCount => 'Escolha um número para ver quantas músicas correspondem';

  @override
  String get smartPickLengthToCount => 'Mova um controle para ver quantas músicas correspondem';

  @override
  String get smartCancel => 'Cancelar';

  @override
  String get smartAddRuleButton => 'Adicionar regra';

  @override
  String get smartDone => 'Concluir';

  @override
  String get smartSongsWith => 'Músicas com';

  @override
  String get smartAnyOfThese => 'Qualquer um destes';

  @override
  String get smartAllOfThese => 'Todos estes';

  @override
  String get smartHowItMatches => 'Como combinar';

  @override
  String get exportPlaylistTitle => 'Exportar playlist';

  @override
  String get exportAllTitle => 'Exportar todas as playlists';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '“$name” · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlists',
      one: '$playlistCount playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount músicas',
      one: '$songCount música',
    );
    return '$_temp0, $_temp1. Um arquivo para cada playlist.';
  }

  @override
  String get exportWhoOpens => 'Quem vai abrir o arquivo?';

  @override
  String get exportForPhone => 'Para outro app neste celular';

  @override
  String get exportForPhoneHint => 'Lista o caminho completo de cada música no celular';

  @override
  String get exportForComputer => 'Para um computador';

  @override
  String get exportForComputerHint => 'Funciona quando você copia a pasta Music inteira';

  @override
  String get exportFileLooks => 'Como fica o arquivo';

  @override
  String get exportFirstFile => 'Primeiro arquivo';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '…e mais $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'Salvar em';

  @override
  String get exportChange => 'Alterar';

  @override
  String exportChangeFolder(String folder) {
    return 'Alterar pasta, agora $folder';
  }

  @override
  String get exportUtf8Note =>
      'Salvo como texto M3U8, para os nomes de músicas em japonês e coreano ficarem corretos.';

  @override
  String get exportShare => 'Compartilhar';

  @override
  String get exportSave => 'Salvar';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '“$name” exportada ($_temp0) para “$folder”';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlists exportadas',
      one: '$playlistCount playlist exportada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount músicas',
      one: '$songCount música',
    );
    return '$_temp0 ($_temp1) para “$folder”';
  }

  @override
  String get exportFailed => 'Não foi possível salvar o arquivo. Tente de novo.';

  @override
  String get exportLoadFailed => 'Não foi possível carregar as músicas para exportar.';

  @override
  String get exportNothing => 'Não há músicas para exportar.';

  @override
  String get exportFallbackFileName => 'Playlist';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'as $count músicas que ela tem agora',
      one: 'a $count música que ela tem agora',
    );
    return 'Salva $_temp0. O arquivo não muda depois.';
  }

  @override
  String get exportSnapshotNoteAll =>
      'Playlists inteligentes salvam as músicas que têm agora. Os arquivos não mudam depois.';

  @override
  String exportChoiceTitle(String name) {
    return 'Exportar “$name”';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0. O que você quer salvar?';
  }

  @override
  String get exportChoiceFile => 'Só o arquivo da playlist';

  @override
  String get exportChoiceFileHint => 'Um arquivo .m3u8 pequeno. As músicas ficam onde estão.';

  @override
  String get exportChoiceZip => 'Playlist e suas músicas';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'os $count arquivos de música',
      one: '$count arquivo de música',
    );
    return 'Um .zip com o arquivo da playlist e $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'os $count arquivos de música',
      one: '$count arquivo de música',
    );
    return 'Um .zip com o arquivo da playlist e $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'as $count músicas que tem agora',
      one: 'a $count música que tem agora',
    );
    return 'Salva $_temp0.';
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
    return 'Salvar “$file”';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '$count arquivo',
    );
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => 'Dentro do .zip';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos de música',
      one: '$count arquivo de música',
    );
    return '…e mais $_temp0';
  }

  @override
  String get exportZipNote =>
      'O arquivo da playlist aponta para as músicas ao lado dele, então funciona onde quer que o .zip seja extraído.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'Cancelar';

  @override
  String exportZipSaving(String done, String total) {
    return 'Salvando… $done de $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '“$file” salvo em “$folder”';
  }

  @override
  String get exportZipStopped => 'Exportação interrompida. Nada foi salvo.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos de música não podem ser lidos, então ficam de fora.',
      one: '$count arquivo de música não pode ser lido, então fica de fora.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return 'Não há espaço para $size. Nada foi salvo.';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'Este armazenamento não aceita um arquivo de $size. Nada foi salvo.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return 'Não foi possível ler “$file”. Nada foi salvo.';
  }

  @override
  String get exportZipFolderGone => 'Não foi possível salvar nesta pasta. Nada foi salvo.';

  @override
  String get exportZipFailed => 'Não foi possível salvar o .zip. Nada foi salvo.';

  @override
  String exportZipInterrupted(String file) {
    return 'O app fechou antes de salvar “$file”. Exporte de novo.';
  }

  @override
  String get searchFieldLabel => 'Buscar músicas, artistas, álbuns, playlists e letras';

  @override
  String get searchFieldHint => 'Músicas, artistas, álbuns, letras';

  @override
  String get searchClearField => 'Limpar busca';

  @override
  String get searchRecent => 'Buscas recentes';

  @override
  String get searchClear => 'Limpar';

  @override
  String get searchRecentEmpty => 'Suas buscas aparecem aqui. Elas ficam neste celular.';

  @override
  String searchRemoveRecent(String query) {
    return 'Remover $query das buscas recentes';
  }

  @override
  String get searchRecentCleared => 'Buscas recentes apagadas';

  @override
  String get searchBrowseBy => 'Navegar por';

  @override
  String get searchBrowseStyles => 'Estilos';

  @override
  String get searchBrowseLanguages => 'Idiomas cantados';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'Músicas';

  @override
  String get searchGroupArtists => 'Artistas';

  @override
  String get searchGroupAlbums => 'Álbuns';

  @override
  String get searchGroupPlaylists => 'Playlists';

  @override
  String get searchSeeAll => 'Ver tudo';

  @override
  String get searchShowLess => 'Mostrar menos';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return 'Nenhum resultado para “$query”';
  }

  @override
  String get searchNoResultsHint =>
      'Confira a ortografia ou tente menos palavras, um nome de artista ou um trecho da letra.';

  @override
  String get searchClearSearch => 'Limpar busca';

  @override
  String get searchLoadFailed => 'Não foi possível carregar sua biblioteca para a busca';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Artista · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Álbum · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
      zero: 'Suas músicas curtidas',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
      zero: 'Nenhuma música ainda',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Playlist inteligente · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Mix por som · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => 'Os números incluem as músicas já analisadas.';

  @override
  String get searchBrowseHoldHint => 'Segure um idioma para ocultá-lo.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'As $count músicas dele continuam',
      one: 'A $count música dele continua',
    );
    return '“$label” ocultado. $_temp0.';
  }

  @override
  String get searchVocals => 'Vocais';

  @override
  String get searchInstrumental => 'Instrumental';

  @override
  String get searchClearBlocks => 'Limpar tudo';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'e', 'other': 'ou'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': 'Unido com e. Mudar para ou',
      'other': 'Unido com ou. Mudar para e',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'estilo',
      'language': 'idioma',
      'voice': 'voz',
      'mood': 'clima',
      'other': 'instrumento',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return 'Remover $label ($kind) da busca';
  }

  @override
  String searchPhraseLanguage(String language) {
    return 'cantadas em $language';
  }

  @override
  String get searchPhraseVocals => 'com vocais';

  @override
  String get searchPhraseInstrumental => 'instrumentais';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'relaxadas',
      'happy': 'felizes',
      'sad': 'tristes',
      'aggressive': 'agressivas',
      'party': 'boas para festa',
      'other': 'acústicas',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'um clima relaxado',
      'happy': 'um clima feliz',
      'sad': 'um clima triste',
      'aggressive': 'um clima agressivo',
      'party': 'um clima de festa',
      'other': 'um clima acústico',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return 'com $feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return 'com $instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left ou $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left e $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, e $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'Músicas que são $words';
  }

  @override
  String searchSentence(String words) {
    return 'Músicas $words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, e que correspondem a “$text”';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'Busca “$text”';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'Busca: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'Busca “$text” · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return 'Abrir a página de $label';
  }

  @override
  String get searchAddToSearch => 'Adicionar à busca:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Adicionar $label, $kind, $_temp0, à busca';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return 'Nenhuma música corresponde a $blocks';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return 'Nenhuma música corresponde a $blocks e “$text”';
  }

  @override
  String get searchBlocksNoMatchHintMany => 'Remova um bloco acima ou una-os com “ou”.';

  @override
  String get searchBlocksNoMatchHintOne => 'Tente outra palavra ou remova o bloco acima.';

  @override
  String get searchSwitchToOr => 'Mudar para ou';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'Voz',
      'style': 'Estilo',
      'language': 'Idioma',
      'mood': 'Clima',
      'other': 'Instrumentos',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count escolhidos';
  }

  @override
  String get searchPickerFindStyle => 'Encontrar um estilo';

  @override
  String get searchPickerFindInstrument => 'Encontrar um instrumento';

  @override
  String get searchPickerHint => 'Toque para adicionar. Toque em um escolhido para tirá-lo.';

  @override
  String get searchPickerFieldLabel => 'Encontrar um rótulo para adicionar';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return 'Mostrando os $shown maiores de $total estilos. Digite para encontrar os demais.';
  }

  @override
  String get searchPickerKeepTyping => 'Continue digitando para ver mais.';

  @override
  String searchPickerNone(String query) {
    return 'Nenhum rótulo começa com “$query”';
  }

  @override
  String get searchPickerNoneHint => 'Só são listados os rótulos presentes nas suas músicas.';

  @override
  String get searchPickerNotAnalysed =>
      'Os rótulos aparecem aqui depois que suas músicas forem analisadas.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Mostrar $_temp0';
  }

  @override
  String get searchPickerDone => 'Concluir';

  @override
  String get nowPlayingPlayingFrom => 'Tocando de';

  @override
  String get nowPlayingClose => 'Fechar Tocando agora';

  @override
  String get nowPlayingNothing => 'Nada está tocando';

  @override
  String get nowPlayingAddFavourite => 'Adicionar às Favoritas';

  @override
  String get nowPlayingRemoveFavourite => 'Remover das Favoritas';

  @override
  String get nowPlayingAddedToFavourites => 'Adicionada às Favoritas';

  @override
  String get nowPlayingRemovedFromFavourites => 'Removida das Favoritas';

  @override
  String get nowPlayingRepeatOff => 'Repetir desativado';

  @override
  String get nowPlayingRepeatAll => 'Repetir tudo';

  @override
  String get nowPlayingRepeatOne => 'Repetir esta música';

  @override
  String get aiTagOpenHint => 'abrir Informações da música';

  @override
  String get nowPlayingSeek => 'Posição na música';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position de $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => 'Mais como esta';

  @override
  String get nowPlayingSongInfo => 'Informações da música';

  @override
  String get nowPlayingQueue => 'Fila';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'Músicas da sua biblioteca que soam parecidas com $title.';
  }

  @override
  String get nowPlayingVeryClose => 'Muito parecida';

  @override
  String get nowPlayingCloseMatch => 'Parecida';

  @override
  String get nowPlayingLooselySimilar => 'Um pouco parecida';

  @override
  String get nowPlayingMoreLikeNone =>
      'Nenhuma outra música da sua biblioteca soa parecida com esta ainda.';

  @override
  String get nowPlayingMoreLikeError =>
      'Não foi possível encontrar músicas como esta. Tente mais tarde.';

  @override
  String get nowPlayingPlayTheseNext => 'Tocar estas a seguir';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'A seguir: $_temp0 que soam como esta';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return 'Tocar $title';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'Sua avaliação · opcional';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars estrelas',
      one: '$stars estrela',
    );
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => 'Você pode usar avaliações como filtro nas playlists.';

  @override
  String get nowPlayingRatingNoteRated =>
      'Toque na mesma estrela de novo para limpar. Você pode usar avaliações como filtro nas playlists.';

  @override
  String get nowPlayingTagsLabel => 'Tags';

  @override
  String get nowPlayingNotAnalysed => 'Ainda não analisada';

  @override
  String get nowPlayingCantAnalyse => 'Não dá para analisar';

  @override
  String get nowPlayingStyleLabel => 'Estilo';

  @override
  String get nowPlayingVoiceLabel => 'Voz';

  @override
  String get nowPlayingLanguageLabel => 'Idioma';

  @override
  String get nowPlayingTempoLabel => 'Andamento';

  @override
  String get nowPlayingKeyLabel => 'Tom';

  @override
  String get nowPlayingMoodLabel => 'Clima';

  @override
  String get nowPlayingEnergyLabel => 'Energia';

  @override
  String get nowPlayingHintSure => 'Bastante certeza';

  @override
  String get nowPlayingHintMaybe => 'Sem certeza, um palpite';

  @override
  String get nowPlayingHintUnsure => 'Incerto demais para dizer';

  @override
  String get nowPlayingFixedByYou => 'Corrigido por você';

  @override
  String get nowPlayingVocals => 'Vocais';

  @override
  String get nowPlayingInstrumental => 'Instrumental';

  @override
  String get nowPlayingLanguageUnsure => 'Incerto';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'Talvez $language, incerto demais para mostrar';
  }

  @override
  String get nowPlayingNoSinging => 'Sem canto';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lento',
      'medium': 'médio',
      'other': 'rápido',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'Calma';

  @override
  String get nowPlayingEnergyEnergetic => 'Enérgica';

  @override
  String get nowPlayingFile => 'Arquivo';

  @override
  String get nowPlayingLength => 'Duração';

  @override
  String get nowPlayingMenuLabel => 'Mais opções';

  @override
  String get nowPlayingAdd => 'Adicionar';

  @override
  String get nowPlayingAddLabel => 'Adicionar à playlist';

  @override
  String get sleepTimerTitle => 'Timer para dormir';

  @override
  String get sleepTimerMenuOn => 'Timer para dormir · ligado';

  @override
  String get sleepTimerSubtitle => 'A música diminui e para.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 hora';

  @override
  String get sleepTimerEndOfSong => 'Fim desta música';

  @override
  String get sleepTimerTurnOff => 'Desligar o timer';

  @override
  String sleepTimerStopsIn(String time) {
    return 'A música para em $time';
  }

  @override
  String get sleepTimerStopsAfterSong => 'A música para depois desta';

  @override
  String get sleepTimerCancel => 'Cancelar';

  @override
  String get sleepTimerOff => 'Timer para dormir desligado';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'Fila';

  @override
  String get queueClose => 'Fechar fila';

  @override
  String get queueNowPlaying => 'TOCANDO AGORA';

  @override
  String queuePlayingFrom(String listName) {
    return 'Tocando de $listName';
  }

  @override
  String get queueAddedByYou => 'Adicionadas por você';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · a seguir';
  }

  @override
  String get queueUpNext => 'A seguir';

  @override
  String queueThenFrom(String listName) {
    return 'Depois, de $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: 'Mais $hidden músicas',
      one: 'Mais $hidden música',
    );
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return 'Mostrar mais $count';
  }

  @override
  String get queuePlayNext => 'Tocar a seguir';

  @override
  String get queueRemove => 'Remover';

  @override
  String queueRemoved(String title) {
    return '“$title” removida';
  }

  @override
  String queuePlaysNext(String title) {
    return '“$title” toca a seguir';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas tocam a seguir',
      one: '$count música toca a seguir',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return 'Reordenar $title. Pressione, segure e arraste para mover.';
  }

  @override
  String get queueEmptyTitle => 'Nada na sequência';

  @override
  String get queueEmptyMessage => 'Quando esta música acabar, a reprodução para.';

  @override
  String get queuePlayMoreLikeThis => 'Tocar mais como esta';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas antes desta',
      one: '$count música antes desta',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'Nenhuma música antes desta';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return 'Mostrando as últimas $shown de $total';
  }

  @override
  String queuePlaySong(String title) {
    return 'Tocar $title';
  }

  @override
  String get queueClear => 'Limpar';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas que você adicionou removidas',
      one: '$count música que você adicionou removida',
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
      'calm': 'Calma',
      'steady': 'Moderada',
      'other': 'Enérgica',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Estilo errado?',
      'language': 'Idioma errado?',
      'vocals': 'Cantada ou instrumental?',
      'bpm': 'Andamento errado?',
      'longFile': 'Mix ou peça única?',
      'other': 'Tom errado?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'Voltar às informações da música';

  @override
  String get aiTagMix => 'Mix de várias músicas';

  @override
  String aiTagMixStyle(String style) {
    return 'Mix · $style';
  }

  @override
  String get songInfoLongFileLabel => 'Arquivo longo';

  @override
  String get songInfoLongFileMix => 'Mix de várias músicas';

  @override
  String get songInfoLongFileMixHint => 'Andamento e tom mudam de música para música';

  @override
  String get songInfoLongFileOnePiece => 'Peça única';

  @override
  String get songInfoLongFileOnePieceHint => 'Uma música, com andamento e tom próprios';

  @override
  String songInfoAppSaid(String value) {
    return 'O app disse: $value';
  }

  @override
  String get songInfoMixValue => 'Mix';

  @override
  String get songInfoMixChanges => 'Muda de música para música';

  @override
  String get songInfoMixBlend => 'Uma média do mix inteiro';

  @override
  String get songInfoMixBlendRough => 'Uma média do mix inteiro, um palpite';

  @override
  String get songInfoMixLanguage => 'De uma parte do mix';

  @override
  String get tagFixAppGuessed => 'O app achou';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return 'Mais de $minutes minutos e “$word” está no nome.';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return 'Mais de $minutes minutos, mas sem palavra como “mix” no nome.';
  }

  @override
  String get tagFixThisIsMix => 'É um mix';

  @override
  String get tagFixThisIsMixDetail =>
      'Várias músicas em um arquivo. Andamento e tom mostram “Mix”, e ele fica fora dos filtros de andamento e tom.';

  @override
  String get tagFixThisIsOnePiece => 'É uma peça única';

  @override
  String get tagFixThisIsOnePieceDetail =>
      'Uma música ou peça longa. Mostra andamento e tom próprios.';

  @override
  String get tagFixMarkedMix => 'Marcado como mix';

  @override
  String get tagFixMarkedOnePiece => 'Marcado como peça única';

  @override
  String get tagFixBackToApp => 'Voltar ao palpite do app';

  @override
  String get tagFixMixGuess => 'Mix (muda de música para música)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'Nos $minutes minutos do meio, ouviu $bpm BPM.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'Nos $minutes minutos do meio, ouviu $key.';
  }

  @override
  String get tagFixAiGuessed => 'A IA achou';

  @override
  String get tagFixPickRight => 'Escolha a resposta certa';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'As músicas aparecem em cada palpite de $percent% ou mais.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% de certeza';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% de certeza, incerto demais para mostrar';
  }

  @override
  String get tagFixNoSinging => 'Sem canto';

  @override
  String get tagFixUnknown => 'Desconhecido';

  @override
  String get tagFixHasSinging => 'Tem canto';

  @override
  String get tagFixInstrumental => 'Instrumental';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lento',
      'medium': 'médio',
      'other': 'rápido',
    });
    return 'Andamento $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'Tom: $key';
  }

  @override
  String tagFixNoteName(String note) {
    String _temp0 = intl.Intl.selectLogic(note, {
      'C': 'C',
      'Cs': 'C#',
      'D': 'D',
      'Eb': 'E♭',
      'E': 'E',
      'F': 'F',
      'Fs': 'F#',
      'G': 'G',
      'Ab': 'A♭',
      'A': 'A',
      'Bb': 'B♭',
      'other': 'B',
    });
    return '$_temp0';
  }

  @override
  String tagFixKeyValue(String note, String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'maior', 'other': 'menor'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Digite um estilo, como K-pop',
      'other': 'Digite um idioma, como coreano',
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
    return 'Palpite da IA, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'O palpite da IA';

  @override
  String get tagFixTheAppsGuess => 'O palpite do app';

  @override
  String get tagFixKeepTyping => 'Continue digitando para ver mais.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Nada começa com “$typed”. A IA só conhece uma lista fixa de estilos.',
      'other': 'Nada começa com “$typed”. A IA só conhece uma lista fixa de idiomas.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'Não tem canto';

  @override
  String get tagFixNoSingingChoiceDetail => 'Marca como Instrumental e remove o idioma';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'Também remove o idioma ($language)';
  }

  @override
  String get tagFixTempoSlower => '1 BPM mais lento';

  @override
  String get tagFixTempoFaster => '1 BPM mais rápido';

  @override
  String get tagFixTempoField => 'Andamento em BPM';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp =>
      'Os palpites de andamento costumam ser a metade ou o dobro da velocidade real.';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'Metade: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'Dobro: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'Salvar andamento';

  @override
  String get tagFixSaveKey => 'Salvar tom';

  @override
  String get tagFixKeyNote => 'Nota do tom';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Maior', 'other': 'Menor'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'Nenhuma destas / não marcar';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'A música não aparece em nenhum estilo',
      'language': 'Nenhum idioma é mostrado',
      'vocals': 'A voz não é mostrada',
      'bpm': 'Nenhum andamento é mostrado',
      'other': 'Nenhum tom é mostrado',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp =>
      'Sua correção fica neste app. Ela não é gravada no arquivo de música.';

  @override
  String tagFixStyleSet(String style) {
    return 'Estilo definido como $style';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'Idioma definido como $language';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'Clima definido como $mood';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'Andamento definido como $bpm BPM';
  }

  @override
  String tagFixKeySet(String key) {
    return 'Tom definido como $key';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Tag de estilo removida',
      'language': 'Idioma removido',
      'vocals': 'Tag de voz removida',
      'bpm': 'Tag de andamento removida',
      'other': 'Tag de tom removida',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'Marcada como Instrumental';

  @override
  String get tagFixMarkedInstrumentalLanguageToo =>
      'Marcada como Instrumental. O idioma também foi removido.';

  @override
  String get tagFixMarkedSinging => 'Marcada como cantada';

  @override
  String tagFixAiSaid(String value) {
    return 'A IA disse: $value';
  }

  @override
  String get tagFixBackToAi => 'Voltar ao palpite da IA';

  @override
  String get tagFixLoadError => 'Não foi possível carregar as tags desta música.';

  @override
  String get tagFixSimilarTitle => 'Corrigir músicas parecidas também?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count músicas que soam como esta também estão marcadas como $language. $language será removido delas.',
      one:
          '$count música que soa como esta também está marcada como $language. $language será removido dela.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count músicas que soam como esta também estão marcadas como $language. Elas serão marcadas como Instrumental, e $language removido.',
      one:
          '$count música que soa como esta também está marcada como $language. Ela será marcada como Instrumental, e $language removido.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count músicas que soam como esta também estão marcadas como $style e na mesma pasta. As tags de estilo delas serão removidas.',
      one:
          '$count música que soa como esta também está marcada como $style e na mesma pasta. A tag de estilo dela será removida.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return 'Marcada como $language, $percent% de certeza';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return 'Marcada como $style';
  }

  @override
  String get tagFixSimilarNote =>
      'Só uma sugestão, baseada em como as músicas soam. Desmarque qualquer música que esteja certa.';

  @override
  String get tagFixNotNow => 'Agora não';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigir $count músicas',
      one: 'Corrigir $count música',
      zero: 'Não corrigir nenhuma',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mais $count músicas corrigidas',
      one: 'Mais $count música corrigida',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'Adicionada por você';

  @override
  String get languageEn => 'Inglês';

  @override
  String get languageZh => 'Chinês';

  @override
  String get languageDe => 'Alemão';

  @override
  String get languageEs => 'Espanhol';

  @override
  String get languageRu => 'Russo';

  @override
  String get languageKo => 'Coreano';

  @override
  String get languageFr => 'Francês';

  @override
  String get languageJa => 'Japonês';

  @override
  String get languagePt => 'Português';

  @override
  String get languageTr => 'Turco';

  @override
  String get languagePl => 'Polonês';

  @override
  String get languageCa => 'Catalão';

  @override
  String get languageNl => 'Holandês';

  @override
  String get languageAr => 'Árabe';

  @override
  String get languageSv => 'Sueco';

  @override
  String get languageIt => 'Italiano';

  @override
  String get languageId => 'Indonésio';

  @override
  String get languageHi => 'Híndi';

  @override
  String get languageFi => 'Finlandês';

  @override
  String get languageVi => 'Vietnamita';

  @override
  String get languageHe => 'Hebraico';

  @override
  String get languageUk => 'Ucraniano';

  @override
  String get languageEl => 'Grego';

  @override
  String get languageMs => 'Malaio';

  @override
  String get languageCs => 'Tcheco';

  @override
  String get languageRo => 'Romeno';

  @override
  String get languageDa => 'Dinamarquês';

  @override
  String get languageHu => 'Húngaro';

  @override
  String get languageTa => 'Tâmil';

  @override
  String get languageNo => 'Norueguês';

  @override
  String get languageTh => 'Tailandês';

  @override
  String get languageUr => 'Urdu';

  @override
  String get languageHr => 'Croata';

  @override
  String get languageBg => 'Búlgaro';

  @override
  String get languageLt => 'Lituano';

  @override
  String get languageLa => 'Latim';

  @override
  String get languageMi => 'Maori';

  @override
  String get languageMl => 'Malaiala';

  @override
  String get languageCy => 'Galês';

  @override
  String get languageSk => 'Eslovaco';

  @override
  String get languageTe => 'Télugo';

  @override
  String get languageFa => 'Persa';

  @override
  String get languageLv => 'Letão';

  @override
  String get languageBn => 'Bengali';

  @override
  String get languageSr => 'Sérvio';

  @override
  String get languageAz => 'Azerbaijano';

  @override
  String get languageSl => 'Esloveno';

  @override
  String get languageKn => 'Canarês';

  @override
  String get languageEt => 'Estoniano';

  @override
  String get languageMk => 'Macedônio';

  @override
  String get languageBr => 'Bretão';

  @override
  String get languageEu => 'Basco';

  @override
  String get languageIs => 'Islandês';

  @override
  String get languageHy => 'Armênio';

  @override
  String get languageNe => 'Nepalês';

  @override
  String get languageMn => 'Mongol';

  @override
  String get languageBs => 'Bósnio';

  @override
  String get languageKk => 'Cazaque';

  @override
  String get languageSq => 'Albanês';

  @override
  String get languageSw => 'Suaíli';

  @override
  String get languageGl => 'Galego';

  @override
  String get languageMr => 'Marata';

  @override
  String get languagePa => 'Panjabi';

  @override
  String get languageSi => 'Cingalês';

  @override
  String get languageKm => 'Khmer';

  @override
  String get languageSn => 'Shona';

  @override
  String get languageYo => 'Iorubá';

  @override
  String get languageSo => 'Somali';

  @override
  String get languageAf => 'Africâner';

  @override
  String get languageOc => 'Occitano';

  @override
  String get languageKa => 'Georgiano';

  @override
  String get languageBe => 'Bielorrusso';

  @override
  String get languageTg => 'Tadjique';

  @override
  String get languageSd => 'Sindi';

  @override
  String get languageGu => 'Guzerate';

  @override
  String get languageAm => 'Amárico';

  @override
  String get languageYi => 'Iídiche';

  @override
  String get languageLo => 'Laosiano';

  @override
  String get languageUz => 'Uzbeque';

  @override
  String get languageFo => 'Feroês';

  @override
  String get languageHt => 'Crioulo haitiano';

  @override
  String get languagePs => 'Pachto';

  @override
  String get languageTk => 'Turcomeno';

  @override
  String get languageNn => 'Norueguês nynorsk';

  @override
  String get languageMt => 'Maltês';

  @override
  String get languageSa => 'Sânscrito';

  @override
  String get languageLb => 'Luxemburguês';

  @override
  String get languageMy => 'Birmanês';

  @override
  String get languageBo => 'Tibetano';

  @override
  String get languageTl => 'Tagalo';

  @override
  String get languageMg => 'Malgaxe';

  @override
  String get languageAs => 'Assamês';

  @override
  String get languageTt => 'Tártaro';

  @override
  String get languageHaw => 'Havaiano';

  @override
  String get languageLn => 'Lingala';

  @override
  String get languageHa => 'Hauçá';

  @override
  String get languageBa => 'Basquir';

  @override
  String get languageJw => 'Javanês';

  @override
  String get languageSu => 'Sundanês';

  @override
  String get languageYue => 'Cantonês';

  @override
  String languageCodeFallback(String code) {
    return 'Código de idioma $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Piano',
      'synth': 'Sintetizador',
      'drums': 'Bateria',
      'guitar': 'Violão/guitarra',
      'other': 'Violino',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'piano',
      'synth': 'sintetizador',
      'drums': 'bateria',
      'guitar': 'violão/guitarra',
      'other': 'violino',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return 'Sem $instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Estilo',
      'language': 'Idioma',
      'mood': 'Clima',
      'other': 'Instrumento',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => 'Errado?';

  @override
  String get appSongInfoChange => 'Alterar';

  @override
  String get shuffleTitle => 'Aleatório';

  @override
  String get shuffleScopeWholeLibrary => 'Biblioteca inteira';

  @override
  String get shuffleKindOff => 'Desativado';

  @override
  String get shuffleKindOffDetail => 'As músicas tocam na ordem da lista';

  @override
  String get shuffleKindRandom => 'Aleatório';

  @override
  String get shuffleKindRandomDetail => 'Ordem aleatória';

  @override
  String get shuffleKindSimilarity => 'Aleatório por semelhança';

  @override
  String get shuffleKindSimilarityDetail =>
      'Cada próxima música soa como a anterior. A mesma comparação de Mais como esta.';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'Aleatório: $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'Um player gratuito para as músicas que são suas. Funciona offline e entende sua música.';

  @override
  String get onboardingAccessBody =>
      'O Android vai pedir “Música e áudio”, para o app encontrar e tocar as músicas deste celular.';

  @override
  String get onboardingAccessFactOnlyAudio => 'Só arquivos de música e áudio';

  @override
  String get onboardingAccessFactOnlyAudioHint => 'Não suas fotos, vídeos ou outros arquivos.';

  @override
  String get onboardingAccessFactFilesKept => 'Seus arquivos continuam como estão';

  @override
  String get onboardingAccessFactFilesKeptHint =>
      'O app só altera ou exclui um arquivo quando você pede.';

  @override
  String get onboardingAccessFactNothingSent => 'Nada é enviado para lugar nenhum';

  @override
  String get onboardingAccessFactNothingSentHint => 'Sua música fica neste celular.';

  @override
  String get onboardingDeniedBody =>
      'Sem isso, o app não consegue encontrar músicas. Toque em Tentar de novo e escolha Permitir.';

  @override
  String get onboardingDeniedNote =>
      'O Android pergunta no máximo duas vezes. Depois disso, o acesso às músicas só pode ser ativado nas configurações do celular.';

  @override
  String get onboardingBlockedTitle => 'Ative o acesso às músicas nas configurações';

  @override
  String get onboardingBlockedBody =>
      'O Android não vai perguntar de novo. Você ainda pode ativar o acesso nas configurações do celular para este app.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return 'Toque em $button.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return 'Toque em $permissions e depois em $musicAndAudio.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return 'Escolha $allow e volte. O app continua sozinho.';
  }

  @override
  String get onboardingAndroidPermissions => 'Permissões';

  @override
  String get onboardingAndroidMusicAndAudio => 'Música e áudio';

  @override
  String get onboardingAndroidAllow => 'Permitir';

  @override
  String get onboardingFoldersBody =>
      'Desmarque as pastas que você não quer na biblioteca, como audiolivros ou toques. Assim elas ficam fora das músicas e dos mixes.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$songs em $folders';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas',
      one: '$count pasta',
    );
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas ignoradas. As músicas delas ficam fora do app, mas não são excluídas.',
      one: '$count pasta ignorada. As músicas dela ficam fora do app, mas não são excluídas.',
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
      other: '$count pastas pareciam ter audiolivros ou toques, então começam desmarcadas.',
      one: '$count pasta parecia ter audiolivros ou toques, então começa desmarcada.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'Nenhuma das suas pastas parece ter audiolivros ou toques.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return 'parece ser de $kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'O app ouve cada música uma vez para identificar estilo, clima e andamento. É isso que alimenta “Mais como esta” e os mixes no Início.';

  @override
  String get onboardingAnalysisFactOnPhone => 'Neste celular';

  @override
  String get onboardingAnalysisFactOnPhoneHint => 'Nada sai do celular e funciona offline.';

  @override
  String get onboardingAnalysisFactBackground => 'Em segundo plano';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'Continue usando o app.';

  @override
  String get onboardingAnalysisFactCharging => 'Mais rápido com o celular carregando';

  @override
  String shuffleSheetStartList(String list) {
    return 'Começar $list em uma nova ordem.';
  }

  @override
  String get shuffleSheetStartLibrary => 'Embaralhar a biblioteca inteira.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return 'Tocando de $list. Muda o que vem a seguir.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '$analysed de $total músicas analisadas até agora. As demais tocam depois delas, em ordem aleatória.';
  }

  @override
  String get shuffleSimilarityAiOff =>
      'Precisa dos recursos de IA. Eles estão desativados em Configurações.';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'Precisa da análise de músicas. Nenhuma música foi analisada ainda. Inicie em Configurações.';

  @override
  String get shuffleSimilarityAnalysing =>
      'Precisa da análise de músicas. A análise começou; isto funciona quando o primeiro lote de músicas estiver pronto.';

  @override
  String get shuffleSimilarityNoneInList => 'Nenhuma destas músicas foi analisada ainda.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Embaralha as $count músicas em $list',
      one: 'Embaralha a $count música em $list',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Embaralha todas as $count músicas',
      one: 'Embaralha a $count música',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'Concluir';

  @override
  String get shuffleOn => 'Aleatório ativado';

  @override
  String get shuffleSimilarityOn => 'Aleatório por semelhança ativado';

  @override
  String get shuffleOffSnack => 'Aleatório desativado · de volta à ordem da lista';

  @override
  String get shuffleOptions => 'Opções';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 da playlist “$name”';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 da playlist inteligente “$name”';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 do mix “$name”';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 do álbum “$name”';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 de $name';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 da pasta “$name”';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 no estilo “$name”';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas cantadas',
      one: '$count música cantada',
    );
    return '$_temp0 em $name';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 das Favoritas';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 dos resultados da busca';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 de Tocadas recentemente';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 das Mais tocadas';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 de “$name”';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas marcadas',
      one: '$count música marcada',
    );
    return '$_temp0 como “$name”';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 com $name';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 com a progressão de acordes “$name”';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 da sua biblioteca';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'todas as $count músicas da sua biblioteca';
  }

  @override
  String shuffleSnackRandom(String what) {
    return 'Aleatório: $what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'Aleatório por semelhança · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · Toque de novo para o aleatório por semelhança';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'Aleatório por semelhança · Cada próxima música soa como a anterior.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'Aleatório por semelhança · Cada próxima música soa como a anterior. $analysed de $total foram analisadas; as demais tocam depois.';
  }

  @override
  String get shuffleTapHintTurnOn => 'ativar o aleatório';

  @override
  String get shuffleTapHintNext => 'mudar o aleatório';

  @override
  String get shuffleTapHintTurnOff => 'desativar o aleatório';

  @override
  String get shuffleMoreWays => 'Mais opções de aleatório';

  @override
  String get shuffleRowOff => 'O aleatório está desativado';

  @override
  String get shuffleRowOn => 'O aleatório está ativado';

  @override
  String get shuffleRowSimilarityOn => 'O aleatório por semelhança está ativado';

  @override
  String get shuffleRowSimilarityDetail => 'Cada próxima música soa como a anterior';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · em ordem aleatória';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · aleatório por semelhança';
  }

  @override
  String get shuffleWholeLibrary => 'Biblioteca inteira no aleatório';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Biblioteca inteira no aleatório toca todas as $count músicas em ordem aleatória.',
      one: 'Biblioteca inteira no aleatório toca a $count música em ordem aleatória.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      'Mais como esta adiciona músicas que soam como esta.';

  @override
  String get shuffleAiOffFallback =>
      'Recursos de IA desativados, então o aleatório por semelhança virou aleatório comum';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Clima errado?',
      'other': 'Instrumento errado?',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'Aparece';

  @override
  String get tagFamilyNotShown => 'Não aparece';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'Um clima aparece quando a IA tem pelo menos $percent% de certeza. O mais forte dos quatro primeiros sempre aparece. Uma música que é Triste e Relaxada mostra só Triste.';
  }

  @override
  String get tagFamilyTurnOnMoods => 'Ative todos os climas que combinam';

  @override
  String get tagFixSaveMood => 'Salvar clima';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'Um instrumento aparece quando está entre os $rank que a IA mais ouve, com $percent% ou mais.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'Remove $tag desta música';
  }

  @override
  String get tagFamilyAddMissing => 'Adicionar um que falta';

  @override
  String tagFamilyAiSure(int percent) {
    return 'A IA: $percent% de certeza';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Nenhum clima é mostrado',
      'other': 'Nenhum instrumento é mostrado',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Tags de clima removidas',
      'other': 'Tags de instrumento removidas',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'Nenhum';

  @override
  String get songInfoInstrumentsLabel => 'Instrumentos';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. Errado? Altere';
  }

  @override
  String get songInfoAddInstrument => 'Adicionar um instrumento';

  @override
  String get stylesMoodsAndInstruments => 'Climas e instrumentos';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => 'Os instrumentos estão errados? Altere';

  @override
  String get songInfoNotTagged => 'Sem tag';

  @override
  String get songInfoNoStyle => 'Sem estilo';

  @override
  String get songInfoNoLanguage => 'Sem idioma';

  @override
  String get songInfoLanguageNotShown => 'Não mostrado';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'Você ocultou $language. Mostre de novo em Biblioteca › Estilos.';
  }

  @override
  String get songInfoLanguageRemovedHint => 'Removido quando você marcou como Instrumental';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label está errado? Altere';
  }

  @override
  String get songInfoLoudnessLabel => 'Volume';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'Ainda não medido';

  @override
  String get songInfoLoudnessCantMeasure => 'Não dá para medir';

  @override
  String get songInfoLoudnessFromTag => 'Da tag ReplayGain do arquivo';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB mais alta';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB mais baixa';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'sua meta de $target LUFS ($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'sua meta de $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'O nivelamento de volume a deixa $change em $output, para chegar a $target.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'O nivelamento de volume a deixa $change em $output, o máximo que o Suzu aumenta. Ela continua $missing que $target.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'O nivelamento de volume a deixa $change em $output, o máximo que o Suzu reduz. Ela continua $missing que $target.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'Já está em $target, então o nivelamento de volume a deixa como está.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return 'O nivelamento de volume está desativado para $output, então não muda esta música.';
  }

  @override
  String get songInfoLoudnessNextStart =>
      'Isso vale a partir da próxima vez que você tocar a música.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'A música pode ser silenciosa, curta demais ou estar danificada, então',
      'other': 'O Suzu mede quando analisa a música. Até lá,',
    });
    return '$_temp0 o nivelamento de volume a deixa como está.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'A música pode ser silenciosa, curta demais ou estar danificada, então',
      'other': 'O Suzu mede quando analisa a música. Até lá,',
    });
    return '$_temp0 o nivelamento de volume a deixa $change, como se ela tivesse $loudness LUFS.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'A música pode ser silenciosa, curta demais ou estar danificada.',
      'other': 'O Suzu mede quando analisa a música.',
    });
    return '$_temp0 O nivelamento de volume está desativado para $output, então não muda esta música.';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '“Suavizar partes altas” também abaixa as partes altas que ela tiver.';

  @override
  String get songInfoLoudnessUnit =>
      'LUFS é a unidade do volume que se percebe em uma música, na média.';

  @override
  String get songInfoLoudnessScaleQuieter => 'Mais baixo';

  @override
  String get songInfoLoudnessScaleLouder => 'Mais alto';

  @override
  String get songInfoLoudnessKeyFile => 'O arquivo';

  @override
  String get songInfoLoudnessKeyAfter => 'Após nivelar';

  @override
  String get songInfoLoudnessKeyTarget => 'Sua meta';

  @override
  String get songInfoLoudnessSettings => 'Configurações de nivelamento de volume';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return 'Tag removida: $tag';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return 'Tag adicionada: $tag';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'O palpite da IA. Também remove o idioma ($language)';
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
      other: '$done de $total músicas analisadas',
      one: '$done de $total música analisada',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Começando a analisar $total músicas',
      one: 'Começando a analisar $total música',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'Calculando o tempo restante';

  @override
  String get analysisTimeLeftUnderAMinute => 'Falta menos de um minuto';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'Faltam cerca de $minutes min';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'Faltam cerca de $hours h';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'Faltam cerca de $hours h $minutes min';
  }

  @override
  String get analysisWaitingForCharging => 'Pausada · esperando a recarga';

  @override
  String analysisSongsDone(int done, int total) {
    return '$done de $total músicas prontas';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done de $total músicas analisadas',
      one: '$done de $total música analisada',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'Começar agora';

  @override
  String get analysisStartedNowSnack => 'Analisando agora, sem esperar a recarga';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Todas as $total músicas analisadas',
      one: '$total música analisada',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done de $total músicas analisadas · parada',
      zero: 'Não iniciada',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'Iniciar análise de músicas';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas ainda não analisadas. Você escolheu “Agora não” na configuração.',
      one: '$count música ainda não analisada. Você escolheu “Agora não” na configuração.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'Iniciar';

  @override
  String get settingsAnalysisStartsWhenCharging =>
      'A análise de músicas começa quando o celular carregar';

  @override
  String get settingsAnalysisStarted => 'Análise de músicas iniciada';

  @override
  String get settingsAnalysisChargingOnly => 'Analisar só durante a recarga';

  @override
  String get settingsAnalysisPause => 'Pausar análise de músicas';

  @override
  String get settingsAnalysisPauseButton => 'Pausar';

  @override
  String get settingsAnalysisPaused => 'A análise de músicas está pausada';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas ainda não analisadas.',
      one: '$count música ainda não analisada.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'Retomar';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tudo pronto. Analisando $count músicas em segundo plano.',
      one: 'Tudo pronto. Analisando $count música em segundo plano.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => 'Tudo pronto. Analisando suas músicas em segundo plano.';

  @override
  String get onboardingDoneWhenCharging =>
      'Tudo pronto. A análise começa quando o celular carregar.';

  @override
  String get onboardingDoneNotNow =>
      'Tudo pronto. Inicie a análise de músicas quando quiser em Configurações.';

  @override
  String get speedPitchTitle => 'Velocidade e afinação';

  @override
  String get speedPitchSubtitle => 'Para esta música e as próximas, até você redefinir.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '“$sound” define esta velocidade. Uma mudança aqui altera seus efeitos.',
      'pitch': '“$sound” define esta afinação. Uma mudança aqui altera seus efeitos.',
      'other': '“$sound” define esta velocidade e afinação. Uma mudança aqui altera seus efeitos.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Seus efeitos definem esta velocidade. Uma mudança aqui os altera.',
      'pitch': 'Seus efeitos definem esta afinação. Uma mudança aqui os altera.',
      'other': 'Seus efeitos definem esta velocidade e afinação. Uma mudança aqui os altera.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'Velocidade';

  @override
  String get speedPitchPitch => 'Afinação';

  @override
  String get speedPitchReset => 'Redefinir';

  @override
  String get speedPitchResetSpeed => 'Redefinir velocidade';

  @override
  String get speedPitchResetPitch => 'Redefinir afinação';

  @override
  String get speedPitchFollowsSpeed => 'Afinação segue a velocidade';

  @override
  String get speedPitchFollowsSpeedHint =>
      'Como um disco de vinil: mais lento soa mais grave, mais rápido soa mais agudo.';

  @override
  String get speedPitchFooter => 'A afinação sobe ou desce o tom sem mudar a velocidade.';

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
    return 'Velocidade e afinação alteradas: $value. Abrir velocidade e afinação';
  }

  @override
  String get settingsGroupPlayback => 'Reprodução';

  @override
  String get settingsBatteryHelper => 'A música para em segundo plano?';

  @override
  String get settingsBatteryHelperSubtitle =>
      'Ajuda com a bateria: passos para Samsung, Xiaomi, Pixel';

  @override
  String get playbackRowTitle => 'Reprodução';

  @override
  String get playbackRowSubtitle => 'Sem pausas, transições, página inicial';

  @override
  String get playbackPageTitle => 'Reprodução';

  @override
  String get playbackGroupBetweenSongs => 'Entre as músicas';

  @override
  String get playbackGapless => 'Reprodução sem pausas';

  @override
  String get playbackGaplessSubtitle =>
      'Sem silêncio entre as faixas de um álbum contínuo, como um disco ao vivo';

  @override
  String get playbackSongFade => 'Transição suave entre músicas';

  @override
  String get playbackSongFadeOff => 'Desativada';

  @override
  String get playbackSongFadeShort => 'Curta';

  @override
  String get playbackSongFadeLong => 'Longa';

  @override
  String get playbackSongFadeOffSubtitle => 'As músicas tocam uma após a outra.';

  @override
  String get playbackSongFadeShortSubtitle =>
      'O fim de cada música diminui e a próxima aumenta, em 2 segundos.';

  @override
  String get playbackSongFadeLongSubtitle =>
      'O fim de cada música diminui e a próxima aumenta, em 6 segundos.';

  @override
  String get playbackFadeOnPause => 'Suavizar ao pausar e tocar';

  @override
  String get playbackFadeOnPauseSubtitle => 'O volume diminui e aumenta aos poucos, sem corte seco';

  @override
  String get playbackGroupStartStop => 'Início e parada';

  @override
  String get playbackStartPage => 'Abrir o app em';

  @override
  String get playbackStartHome => 'Início';

  @override
  String get playbackStartLibrary => 'Biblioteca';

  @override
  String get playbackStartLast => 'Última página';

  @override
  String playbackStartSnack(String page) {
    return 'Na próxima vez, o app abre em $page';
  }

  @override
  String get playbackStartLastSnack => 'Na próxima vez, o app abre na página em que você saiu';

  @override
  String get playbackResumeAfterCall => 'Retomar após uma ligação';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'A música pausa na ligação e volta quando ela termina';

  @override
  String get playbackHeadphones => 'Tocar ao conectar fones';

  @override
  String get playbackHeadphonesSubtitle => 'Fones com fio e USB';

  @override
  String get playbackGroupAdvanced => 'Avançado';

  @override
  String get playbackSkipSilence => 'Pular silêncio';

  @override
  String get playbackSkipSilenceSubtitle =>
      'Pula trechos longos e silenciosos no começo e no fim das músicas';

  @override
  String get batteryHelperTitle => 'Ajuda com a bateria';

  @override
  String get batteryHelperIntro =>
      'Alguns celulares fecham apps em segundo plano para economizar bateria, e a música para com a tela desligada. Estes passos deixam o app continuar tocando.';

  @override
  String get batteryUseOptimisedTitle => 'Uso da bateria: Otimizado';

  @override
  String get batteryUseOptimisedBody => 'O Android pode parar a música depois de um tempo.';

  @override
  String get batteryUseUnrestrictedTitle => 'Uso da bateria: Sem restrições';

  @override
  String get batteryUseUnrestrictedBody => 'O Android não vai parar a música.';

  @override
  String get batteryUseRestrictedTitle => 'Uso da bateria: Restrito';

  @override
  String get batteryUseRestrictedBody =>
      'O Android para a música quando o app está em segundo plano. Escolha “Sem restrições”.';

  @override
  String get batteryUseUnknownTitle =>
      'O app não conseguiu verificar o uso da bateria neste celular';

  @override
  String get batteryUseUnknownBody =>
      'Se a música parar com a tela desligada, siga os passos abaixo.';

  @override
  String get batteryOpenSettings => 'Abrir configurações de bateria';

  @override
  String get batteryOpenSettingsFailed =>
      'Não foi possível abrir as configurações de bateria. Abra o app Configurações e depois Apps.';

  @override
  String get batteryStepsHeader => 'Passos para o seu celular';

  @override
  String get batteryPhoneBrand => 'Marca do celular';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'Outra';

  @override
  String batteryStepsSamsung(String app) {
    return 'Abra Configurações › Apps › $app › Bateria.\nEscolha “Sem restrições”.\nAbra Configurações › Bateria › Limites de uso em segundo plano.\nConfira se $app não está em “Apps em suspensão” ou “Apps em suspensão profunda”. Você pode adicioná-lo a “Apps nunca em suspensão”.';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'Abra Configurações › Apps › Gerenciar apps › $app.\nAtive “Início automático”.\nToque em “Economia de bateria” e escolha “Sem restrições”.\nAbra os apps recentes, pressione e segure $app e toque no cadeado. Assim, limpar os recentes o mantém em execução.';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'Abra Configurações › Apps › $app › Uso da bateria do app.\nEscolha “Sem restrições”.';
  }

  @override
  String batteryStepsOther(String app) {
    return 'Abra Configurações › Apps › $app.\nEncontre “Bateria” e escolha “Sem restrições” ou “Não otimizar”.';
  }

  @override
  String get batteryNotePixel =>
      'Celulares Pixel raramente param a música. Faça isso só se acontecer.';

  @override
  String get batteryNoteOther => 'O dontkillmyapp.com tem os passos para a maioria das marcas.';

  @override
  String get batteryCheckHeader => 'Confira se funciona';

  @override
  String get batteryCheckLockTitle => 'Toque uma música e bloqueie o celular';

  @override
  String get batteryCheckLockBody =>
      'Espere 10 minutos. Se a música continuar tocando, está tudo certo.';

  @override
  String get batteryCheckSaverTitle => 'A economia de bateria ainda pode parar a música';

  @override
  String get batteryCheckSaverBody =>
      'Com a economia de bateria ativada, alguns celulares param todos os apps em segundo plano.';

  @override
  String get batteryCredit =>
      'Os passos seguem o dontkillmyapp.com. Os nomes dos menus mudam conforme o modelo do celular e a versão do Android.';

  @override
  String get statsListening => 'Escuta';

  @override
  String get statsListeningTime => 'Tempo ouvido';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Há $weeks semanas',
      one: 'Semana passada',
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
    return 'Nas últimas $weeks semanas. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'A semana em que você mais ouviu foi há $weeks semanas.',
      one: 'A semana passada foi a que você mais ouviu.',
      zero: 'Esta semana foi a que você mais ouviu.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'São cerca de $time por dia nos últimos 7 dias.';
  }

  @override
  String get statsDaysChart => 'Tempo tocado a cada dia';

  @override
  String get statsTimeOfDay => 'Hora do dia';

  @override
  String statsBusiestHour(String time) {
    return 'seu horário de pico, $time';
  }

  @override
  String get statsHoursChart => 'Tempo tocado em cada hora do dia';

  @override
  String statsUntil(String time, String end) {
    return '$time até $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$start a $end';
  }

  @override
  String get statsMornings => 'Você ouve mais pela manhã.';

  @override
  String get statsAfternoons => 'Você ouve mais à tarde.';

  @override
  String get statsEvenings => 'Você ouve mais à noite.';

  @override
  String get statsLateNights => 'Você ouve mais de madrugada.';

  @override
  String get statsDayOfWeek => 'Dia da semana';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'em $weeks semanas',
      one: 'nos últimos 7 dias',
    );
    return '$time $_temp0';
  }

  @override
  String get statsWeekdaysChart => 'Tempo tocado em cada dia da semana';

  @override
  String statsWeekdayShare(String day, int percent) {
    return 'Só $day representa $percent% do que você ouve.';
  }

  @override
  String get statsTopSong => 'Música mais tocada';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você a tocou $count vezes',
      one: 'Você a tocou $count vez',
    );
    return '$_temp0 em $weeks semanas.';
  }

  @override
  String get statsTopArtist => 'Artista mais ouvido';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $more a mais que $artist.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, o mesmo que $artist.';
  }

  @override
  String get statsChooseCard => 'Escolha um cartão';

  @override
  String statsCardOf(int number, int count) {
    return 'Cartão $number de $count';
  }

  @override
  String get statsListeningEmptyTitle => 'Mais tocadas, artistas mais ouvidos, tempo por semana';

  @override
  String get statsListeningEmptyText => 'A contagem começa na primeira reprodução.';

  @override
  String get statsLoadError => 'Não foi possível carregar suas estatísticas';

  @override
  String get statsYourLibrary => 'Sua biblioteca';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'músicas neste celular',
      one: 'música neste celular',
    );
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'Com vocais e instrumentais';

  @override
  String get statsWithVocals => 'com vocais';

  @override
  String get statsInstrumental => 'instrumentais';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals com vocais, $instrumental instrumentais';
  }

  @override
  String get statsSoFar => 'Até agora';

  @override
  String get statsTopStyles => 'Principais estilos';

  @override
  String get statsMoods => 'Climas';

  @override
  String get statsTopLanguages => 'Principais idiomas cantados';

  @override
  String get statsNoneAnalysed => 'Nenhuma música analisada ainda.';

  @override
  String get statsNoneDetected => 'Nada detectado nas suas músicas.';

  @override
  String searchShowingResultsFor(String words) {
    return 'Mostrando resultados para $words';
  }

  @override
  String get searchGroupLyrics => 'Letras';

  @override
  String get searchLyricsSearching => 'Buscando nas letras…';

  @override
  String get searchLyricsNone => 'Nenhuma letra neste celular corresponde';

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
  String get nowPlayingShowCover => 'Mostrar capa';

  @override
  String get nowPlayingLyrics => 'Letra';

  @override
  String get lyricsKaraoke => 'Karaokê';

  @override
  String get lyricsTranslation => 'Tradução';

  @override
  String get lyricsNone => 'Sem letra para esta música';

  @override
  String get lyricsOnlineNote =>
      'Procura a letra no LRCLIB quando a música não tem. Este é o único recurso que usa a internet.';

  @override
  String get lyricsTurnOnOnline => 'Ativar letras online';

  @override
  String get lyricsOnlineOnSnack => 'Letras online ativadas. Só a busca de letras usa a internet.';

  @override
  String get lyricsSearchesNote => 'Busca no LRCLIB por título, artista, álbum e duração.';

  @override
  String get lyricsFindOnline => 'Buscar letra online';

  @override
  String get lyricsSearching => 'Buscando no LRCLIB…';

  @override
  String get lyricsNotOnLrclib => 'O LRCLIB não tem a letra desta música';

  @override
  String get lyricsInstrumentalOnLrclib => 'O LRCLIB lista esta música como instrumental';

  @override
  String get lyricsSearchAgain => 'Buscar de novo';

  @override
  String get lyricsNoInternet => 'Sem conexão com a internet. A busca de letras precisa dela';

  @override
  String get lyricsUnreachable => 'Não foi possível acessar o LRCLIB. Tente mais tarde';

  @override
  String get lyricsTryAgain => 'Tentar de novo';

  @override
  String get lyricsFromLrclib => 'Letra do LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => 'Letra do LRCLIB · sem sincronia';

  @override
  String get lyricsWrong => 'Letra errada';

  @override
  String get lyricsRemoved => 'Letra removida';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'Instrumental, $time';
  }

  @override
  String get settingsGroupLyrics => 'Letras';

  @override
  String get settingsLyricsOnline => 'Buscar letra online';

  @override
  String get settingsLyricsOnlineOff => 'Desativado';

  @override
  String get settingsLyricsTranslation => 'Mostrar tradução';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'Uma segunda linha abaixo de cada verso, quando o arquivo de letra tem';

  @override
  String get settingsLyricsKaraoke => 'Karaokê (palavra por palavra)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'Destaca cada palavra enquanto é cantada, quando o arquivo de letra tem a marcação por palavra';

  @override
  String get settingsLyricsFiles => 'Ler arquivos de letra';

  @override
  String get settingsLyricsFilesSubtitle =>
      'Escolha sua pasta de música uma vez para os arquivos .lrc ao lado das músicas serem lidos';

  @override
  String get settingsCreditLrclib => 'Letras do LRCLIB';

  @override
  String get settingsCreditLrclibText => 'Só quando “Buscar letra online” está ativado';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'Equalizador, efeitos e fones';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'Efeitos';

  @override
  String get effectsOff => 'Desativado';

  @override
  String get effectsAllOff => 'Desativados. Você ouve o original.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count efeitos ativados',
      one: '$count efeito ativado',
    );
    return '$_temp0';
  }

  @override
  String get effectsHint =>
      'Toque em um bloco para ativar. Arraste para o lado para ajustar a intensidade.';

  @override
  String get effectsYourSounds => 'Seus sons';

  @override
  String get effectsEditSounds => 'Editar';

  @override
  String get effectsEditSoundsDone => 'Concluir';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, alterado';
  }

  @override
  String get effectsSave => 'Salvar';

  @override
  String get effectsSaveLabel => 'Salvar como seu próprio som';

  @override
  String effectsSavedLabel(String sound) {
    return 'Salvo como $sound';
  }

  @override
  String get effectsSaveSound => 'Salvar som';

  @override
  String get effectsCopySound => 'Copiar som';

  @override
  String get effectsCopy => 'Copiar';

  @override
  String effectsCopyLabel(String sound) {
    return 'Copiar $sound como seu próprio som';
  }

  @override
  String effectsCopyTitle(String sound) {
    return 'Copiar “$sound”';
  }

  @override
  String get effectsSaveChangesTitle => 'Salvar suas alterações';

  @override
  String get effectsSaveNewTitle => 'Salvar como seu próprio som';

  @override
  String effectsCopyNote(String sound) {
    return '“$sound” continua como está. A cópia é sua para alterar, renomear ou excluir.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '“$sound” continua como está. Suas alterações viram um novo som.';
  }

  @override
  String get effectsAddSound => 'Adicionar seu som';

  @override
  String get effectsMakeSoundTitle => 'Crie seu próprio som';

  @override
  String get effectsMakeSoundNote =>
      'Defina abaixo uma velocidade, uma afinação ou um efeito. O que você definir aparece aqui, pronto para salvar.';

  @override
  String get effectsNothingYet => 'Nada ainda';

  @override
  String get effectsNothingSet => 'Defina primeiro uma velocidade, uma afinação ou um efeito.';

  @override
  String effectsSaveInto(String sound) {
    return 'Salvar em “$sound”';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return 'Substitui o que “$sound” tinha.';
  }

  @override
  String get effectsSaveAsNew => 'Salvar como um novo som';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '“$sound” continua como era.';
  }

  @override
  String get effectsSoundName => 'Nome';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'Digite um nome primeiro.';

  @override
  String effectsNameTaken(String sound) {
    return 'Você já tem um som chamado “$sound”.';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '“$sound” é um som pronto. Escolha outro nome.';
  }

  @override
  String effectsNameLongest(int most) {
    return 'Os nomes podem ter até $most caracteres.';
  }

  @override
  String get effectsMySound => 'Meu som';

  @override
  String effectsMyCopy(String sound) {
    return 'Meu $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'Neste som';

  @override
  String get effectsKnobOn => 'ligado';

  @override
  String get effectsKnobOff => 'desligado';

  @override
  String get effectsEqualizerNotSaved => 'O equalizador não é salvo. Cada saída mantém o seu.';

  @override
  String get effectsCancel => 'Cancelar';

  @override
  String get effectsSaveCopy => 'Salvar cópia';

  @override
  String effectsSoundSaved(String sound) {
    return '“$sound” salvo';
  }

  @override
  String effectsChangesSaved(String sound) {
    return 'Alterações em “$sound” salvas';
  }

  @override
  String effectsChangesCleared(String sound) {
    return 'Alterações em “$sound” descartadas';
  }

  @override
  String get effectsOwnCleared => 'Seus efeitos foram limpos';

  @override
  String get effectsRename => 'Renomear';

  @override
  String effectsRenameLabel(String sound) {
    return 'Renomear “$sound”';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return 'Excluir “$sound”';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'Renomeado para “$sound”';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '“$sound” excluído';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count efeitos',
      one: '$count efeito',
    );
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'Sons prontos';

  @override
  String get effectsSlowedReverb => 'Slowed + reverb';

  @override
  String get effectsSingAlong => 'Cantar junto';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'Rádio antigo';

  @override
  String get effectsDreamy => 'Sonhador';

  @override
  String get effectsCathedral => 'Catedral';

  @override
  String effectsSpeedOn(String speed) {
    return 'Velocidade $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'Afinação $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'Tocando na sua velocidade $speed. Mova um controle para incluí-la no som.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'Tocando na sua afinação $pitch. Mova um controle para incluí-la no som.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'Tocando na sua velocidade $speed e afinação $pitch. Mova um controle para incluí-las no som.';
  }

  @override
  String get effectsSetSpeedFirst => 'Defina uma velocidade primeiro.';

  @override
  String get effectsReverb => 'Reverb';

  @override
  String get effectsDelay => 'Delay';

  @override
  String get effectsChorus => 'Chorus';

  @override
  String get effectsFlanger => 'Flanger';

  @override
  String get effectsLofi => 'Lo-fi';

  @override
  String get effectsLowerVocals => 'Baixar os vocais';

  @override
  String get effectsStereoWidth => 'Largura estéreo';

  @override
  String get effectsCompressor => 'Compressor';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'Filtro';

  @override
  String get effectsPhaser => 'Phaser';

  @override
  String get effectsRoomLabel => 'Tipo de ambiente';

  @override
  String get effectsSmallRoom => 'Sala pequena';

  @override
  String get effectsStage => 'Palco';

  @override
  String get effectsHall => 'Auditório';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount% mais largo';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount% mais estreito';
  }

  @override
  String get effectsOriginalWidth => 'Original';

  @override
  String get effectsTileOnHint => 'ativar';

  @override
  String get effectsTileOffHint => 'desativar';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, ajustes próprios';
  }

  @override
  String get effectsMono =>
      'Esta música é mono. A largura estéreo não a muda, e Baixar os vocais funciona só um pouco.';

  @override
  String get effectsStay =>
      'Os efeitos ficam ativos em todas as músicas e saídas até você desativá-los.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'Efeitos ativos: $names. Abrir efeitos';
  }

  @override
  String effectsSettingsOf(String effect) {
    return 'Ajustes de $effect';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return 'Ajustes de $effect, alterados';
  }

  @override
  String get effectsStandardSound => 'Som padrão';

  @override
  String get effectsReverbSettingsNote =>
      'Sala pequena, Palco e Auditório começam cada um com seus próprios ajustes.';

  @override
  String effectsSetBy(String sound) {
    return 'Definido por $sound.';
  }

  @override
  String get effectsLofiSettingsNote => 'A intensidade do bloco move tudo isto junto.';

  @override
  String get effectsDecay => 'Decaimento';

  @override
  String get effectsDecayHint =>
      'Quanto tempo o reverb leva para sumir, o que faz o espaço soar menor ou maior.';

  @override
  String get effectsPreDelay => 'Pré-delay';

  @override
  String get effectsPreDelayHint => 'Atrasa o início do reverb, deixando o original mais nítido.';

  @override
  String get effectsHighCut => 'Corte de agudos';

  @override
  String get effectsSize => 'Tamanho';

  @override
  String get effectsTime => 'Tempo';

  @override
  String get effectsTimeHint =>
      'Tempo entre os ecos, em batidas, sincronizado com o BPM da música.';

  @override
  String get effectsFeedback => 'Feedback';

  @override
  String get effectsPingPong => 'Ping-pong';

  @override
  String get effectsPingPongHint => 'Alterna os ecos entre a esquerda e a direita.';

  @override
  String get effectsTone => 'Timbre';

  @override
  String get effectsRate => 'Taxa';

  @override
  String get effectsDepth => 'Profundidade';

  @override
  String get effectsLowPass => 'Passa-baixa';

  @override
  String get effectsWowFlutter => 'Wow & flutter';

  @override
  String get effectsDrive => 'Drive';

  @override
  String get effectsCrackle => 'Chiado de vinil';

  @override
  String get effectsCrackleHint => 'Adiciona estalos aleatórios.';

  @override
  String get effectsLowPassHint =>
      'Corta as frequências altas, deixando o som mais escuro e abafado.';

  @override
  String get effectsWowFlutterHint => 'Faz a afinação oscilar, e as notas saem um pouco do tom.';

  @override
  String get effectsDriveHint =>
      'Adiciona distorção harmônica, deixando o som mais quente e áspero.';

  @override
  String get effectsHissHint => 'Adiciona um ruído agudo constante sob a música.';

  @override
  String get effectsHighCutHint => 'Corta as frequências altas do reverb.';

  @override
  String get effectsSizeHint => 'Define o tamanho da sala, afastando mais os reflexos.';

  @override
  String get effectsFeedbackHint => 'Realimenta cada eco, gerando mais repetições.';

  @override
  String get effectsToneHint => 'Filtra os ecos, do mais escuro ao mais brilhante.';

  @override
  String get effectsChorusRateHint => 'Velocidade da modulação da afinação.';

  @override
  String get effectsChorusDepthHint =>
      'Quantidade de modulação da afinação, e a cópia desafina mais.';

  @override
  String get effectsFlangerRateHint => 'Velocidade da varredura.';

  @override
  String get effectsFlangerDepthHint => 'Alcance da varredura.';

  @override
  String get effectsFlangerFeedbackHint => 'Realimenta a varredura, deixando o som mais metálico.';

  @override
  String get effectsCutHint => 'Quanto o centro é baixado, em dB.';

  @override
  String get effectsHiss => 'Chiado de fita';

  @override
  String get effectsBand => 'Faixa';

  @override
  String get effectsBandHint =>
      'Faixa de frequências cortada do centro. Estreita mantém mais instrumentos; larga remove mais voz.';

  @override
  String get effectsBandNarrow => 'Estreita';

  @override
  String get effectsBandNormal => 'Normal';

  @override
  String get effectsBandWide => 'Larga';

  @override
  String get effectsCut => 'Corte';

  @override
  String get effectsMonoBass => 'Graves em mono';

  @override
  String get effectsMonoBassHint =>
      'Mantém em mono as frequências abaixo disto, para os graves ficarem firmes.';

  @override
  String get effectsThreshold => 'Limiar';

  @override
  String get effectsThresholdHint =>
      'Nível acima do qual as partes altas são reduzidas; um limiar menor nivela mais a música.';

  @override
  String get effectsRatio => 'Proporção';

  @override
  String get effectsRatioHint =>
      'A força com que as partes altas são reduzidas. Em 4:1, 4 dB acima do limiar saem como 1 dB.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'Ataque';

  @override
  String get effectsAttackHint =>
      'A rapidez com que reduz um som alto; um ataque lento deixa passar as batidas da bateria.';

  @override
  String get effectsRelease => 'Liberação';

  @override
  String get effectsReleaseHint => 'A rapidez com que solta depois de um som alto.';

  @override
  String get effectsCompressorSettingsNote =>
      'A intensidade do bloco o mistura com o original. O ganho de compensação é automático, então o volume fica parecido.';

  @override
  String get effectsEightDRateHint =>
      'Velocidade do giro em volta da cabeça. Em 0,1 Hz, uma volta leva 10 s.';

  @override
  String get effectsEightDSync => 'Sincronizar com a batida';

  @override
  String get effectsEightDSyncHint =>
      'Arredonda a taxa para cada volta durar um número inteiro de compassos da música.';

  @override
  String get effectsEightDSettingsNote =>
      'A intensidade do bloco define até onde o som gira em volta da cabeça. Melhor com fones.';

  @override
  String get effectsFilterType => 'Tipo';

  @override
  String get effectsFilterTypeHint =>
      'Passa-baixa corta os agudos, passa-alta corta os graves, passa-faixa mantém só o meio.';

  @override
  String get effectsHighPass => 'Passa-alta';

  @override
  String get effectsBandPass => 'Passa-faixa';

  @override
  String get effectsResonance => 'Ressonância';

  @override
  String get effectsResonanceHint =>
      'Reforça as frequências no ponto de corte, deixando o filtro mais marcante.';

  @override
  String get effectsFilterSettingsNote =>
      'A intensidade do bloco move o ponto de corte: mais intensidade corta mais.';

  @override
  String effectsAbove(String frequency) {
    return 'Acima de $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'Velocidade da varredura.';

  @override
  String get effectsPhaserDepthHint => 'Alcance da varredura.';

  @override
  String get effectsPhaserFeedbackHint => 'Realimenta a varredura, e o giro ressoa mais.';

  @override
  String get effectsStages => 'Estágios';

  @override
  String get effectsStagesHint =>
      'Número de vales na varredura; mais estágios deixam o giro mais profundo.';

  @override
  String get effectsBeatQuarter => '¼ de batida';

  @override
  String get effectsBeatHalf => '½ batida';

  @override
  String get effectsBeatThreeQuarters => '¾ de batida';

  @override
  String get effectsBeatOne => '1 batida';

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
    return 'Abaixo de $frequency';
  }

  @override
  String get effectsNone => 'Nada';

  @override
  String get effectsEndDark => 'Escuro';

  @override
  String get effectsEndBright => 'Brilhante';

  @override
  String get effectsEndSmall => 'Pequeno';

  @override
  String get effectsEndBig => 'Grande';

  @override
  String get effectsEndOneEcho => 'Um eco';

  @override
  String get effectsEndManyEchoes => 'Muitos ecos';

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
  String get effectsEndDull => 'Abafado';

  @override
  String get effectsEndSteady => 'Estável';

  @override
  String get effectsEndWobbly => 'Oscilante';

  @override
  String get effectsEndClean => 'Limpo';

  @override
  String get effectsEndWarm => 'Quente';

  @override
  String get effectsEndALot => 'Muito';

  @override
  String get effectsEndGentle => 'Suave';

  @override
  String get effectsEndHard => 'Forte';

  @override
  String get effectsEndSmooth => 'Macio';

  @override
  String get effectsEndRinging => 'Ressonante';

  @override
  String get effectsEndSharp => 'Agudo';

  @override
  String get soundTitle => 'Equalizador';

  @override
  String soundPlayingOn(String output) {
    return 'Tocando em: $output';
  }

  @override
  String get soundOutputPhone => 'Alto-falante do celular';

  @override
  String get soundOutputWired => 'Com fio';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'Saída a editar';

  @override
  String get soundChipPlayingNow => 'Tocando agora';

  @override
  String get soundChipNotPlaying => 'Usa os próprios ajustes quando conectado';

  @override
  String get soundChipOptions => 'Mostrar opções';

  @override
  String get soundNoteApplies => 'As alterações valem na hora.';

  @override
  String soundNoteNewDevice(String output) {
    return '$output é novo aqui, então começa plano. As alterações valem na hora.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output não está conectado. Usa os próprios ajustes quando conectado.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output (Bluetooth) não está conectado. Usa os próprios ajustes quando conectado.';
  }

  @override
  String get soundViewLabel => 'Visualização do equalizador';

  @override
  String get soundViewSimple => 'Simples';

  @override
  String get soundViewAdvanced => 'Avançado';

  @override
  String get soundEqualizer => 'Equalizador';

  @override
  String soundEqOn(String preset) {
    return 'Ativado · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'Ativado · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'Desativado · o som toca sem alterações';

  @override
  String get soundPresetsLabel => 'Predefinições';

  @override
  String get soundPresetFlat => 'Plana';

  @override
  String get soundPresetBass => 'Mais graves';

  @override
  String get soundPresetVocal => 'Vocal';

  @override
  String get soundPresetTreble => 'Mais agudos';

  @override
  String get soundPresetClassical => 'Clássica';

  @override
  String get soundPresetNight => 'Noturna';

  @override
  String get soundPresetCustom => 'Personalizada';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset substituiu seus pontos de Personalizada.';
  }

  @override
  String get soundSourceResponse => 'Resposta';

  @override
  String soundSourceParametric(int count, int max) {
    return 'Paramétrico · $count de $max pontos';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'Remover';

  @override
  String get soundBass => 'Graves';

  @override
  String get soundTreble => 'Agudos';

  @override
  String get soundPreamp => 'Pré-amp';

  @override
  String get soundPreampAuto => 'Auto';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption =>
      'O pré-amp baixa o som inteiro para os reforços terem espaço. Auto define isso para você.';

  @override
  String soundPointHint(int max) {
    return 'Toque no gráfico para adicionar um ponto (até $max). Arraste um ponto para movê-lo. Faça pinça para alargá-lo ou estreitá-lo.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'Ponto $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'Remover ponto $number';
  }

  @override
  String get soundWidth => 'Largura (Q)';

  @override
  String get soundWidthWide => 'Larga';

  @override
  String get soundWidthNarrow => 'Estreita';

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
  String get soundDistortsAbove => 'Distorce acima daqui';

  @override
  String get soundHeadroom => 'Margem';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · mais largo';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · mais estreito';
  }

  @override
  String get soundReleaseToRemove => 'Solte para remover';

  @override
  String soundMaxPoints(int max) {
    return 'Até $max pontos. Remova um para adicionar outro.';
  }

  @override
  String get soundPointRemoved => 'Ponto removido';

  @override
  String get soundClipTitle => 'Algumas músicas podem distorcer.';

  @override
  String soundClipBody(String amount) {
    return 'O limitador vai segurar os picos, ou baixe o pré-amp em $amount dB.';
  }

  @override
  String get soundLowerPreamp => 'Baixar pré-amp';

  @override
  String soundPreampLowered(String value) {
    return 'Pré-amp baixado para $value dB';
  }

  @override
  String get soundFindHeadphones => 'Encontre seu fone';

  @override
  String get soundFindHeadphonesSubtitle =>
      'O AutoEq corrige o som do seu modelo. Funciona offline.';

  @override
  String get soundAutoEqSpeakerNote => 'Só para fones, não para o alto-falante do celular.';

  @override
  String get soundHeadphoneCorrection => 'Correção de fone';

  @override
  String get soundCorrectionRemoved => 'Correção de fone removida';

  @override
  String soundAutoEqOn(String output, String model) {
    return 'AutoEq ativado em $output: $model';
  }

  @override
  String get soundLevelling => 'Nivelamento de volume';

  @override
  String get soundLevellingSubtitle => 'Faz músicas baixas e altas tocarem em um volume parecido';

  @override
  String get soundTarget => 'Meta';

  @override
  String get soundTargetLabel => 'Volume desejado';

  @override
  String get soundTargetQuiet => 'Baixo';

  @override
  String get soundTargetNormal => 'Normal';

  @override
  String get soundTargetLoud => 'Alto';

  @override
  String get soundTargetCaption =>
      'LUFS é a unidade do volume que se percebe em uma música, na média.';

  @override
  String get soundSoftening => 'Suavizar partes altas';

  @override
  String get soundSofteningSubtitle => 'Também nivela as partes altas dentro de uma música';

  @override
  String get soundFooter => 'As alterações são guardadas separadamente para cada saída.';

  @override
  String get soundResetOutput => 'Redefinir esta saída';

  @override
  String soundResetDone(String output) {
    return '$output voltou ao som padrão';
  }

  @override
  String get soundForgetHint => 'Pressione e segure um dispositivo Bluetooth para esquecê-lo.';

  @override
  String get soundForgetDevice => 'Esquecer este dispositivo';

  @override
  String soundForgot(String output) {
    return '$output e seus ajustes de som foram esquecidos';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output está tocando agora, então não dá para esquecê-lo.';
  }

  @override
  String soundNewDevice(String output) {
    return '$output conectado. Começa plano, com ajustes próprios.';
  }

  @override
  String get soundCopySettings => 'Copiar ajustes';

  @override
  String soundCopyTitle(String output) {
    return 'Copiar ajustes para $output';
  }

  @override
  String get soundCopySubtitle =>
      'Equalizador, correção de fone e nivelamento de volume. Você pode alterar depois.';

  @override
  String get soundCopyEqOff => 'Equalizador desativado';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · Nivelamento $target';
  }

  @override
  String soundCopied(String from, String to) {
    return 'Ajustes de $from copiados para $to';
  }

  @override
  String get soundSettingsLevelling => 'Nivelamento de volume';

  @override
  String get soundSettingsLevellingSubtitle =>
      'Faz músicas baixas e altas tocarem em um volume parecido';

  @override
  String get soundSettingsGroup => 'Som';

  @override
  String autoEqSubtitle(String output) {
    return 'Corrige o som do seu fone em $output. Medições do projeto AutoEq.';
  }

  @override
  String get autoEqSearchHint => 'Modelo do fone, ex.: HD 600';

  @override
  String get autoEqSearchLabel => 'Buscar modelos de fone';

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
      one: '$count filtro',
    );
    return '$fit · medido por $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'Over-ear';

  @override
  String get autoEqFitInEar => 'Intra-auricular';

  @override
  String get autoEqFitEarbud => 'Earbud';

  @override
  String get autoEqApplied => 'Ativo';

  @override
  String autoEqNoMatch(String query) {
    return 'Nenhum fone corresponde a “$query”';
  }

  @override
  String get autoEqNoMatchHint => 'Confira a ortografia ou busque pela marca.';

  @override
  String autoEqShowingFirst(int count) {
    return 'Mostrando os primeiros $count. Digite mais para refinar a lista.';
  }

  @override
  String get autoEqLoading => 'Carregando modelos de fone';

  @override
  String get autoEqLoadFailed => 'Não foi possível carregar a lista de fones';

  @override
  String get autoEqCredit =>
      'AutoEq por Jaakko Pasanen (licença MIT). Medições de oratory1990, crinacle e outros avaliadores.';

  @override
  String get playlistImportMenu => 'Importar playlist';

  @override
  String playlistImportedTitle(String name) {
    return '“$name” importada';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total músicas',
      one: '$total música',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing músicas não estão',
      one: '$missing música não está',
    );
    return 'Encontradas: $found de $_temp0. $_temp1 neste celular.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total músicas',
      one: '$total música',
    );
    String _temp1 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Todas estão',
      one: 'Ela está',
    );
    return 'Encontradas: $found de $_temp0. $_temp1 neste celular.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return 'Você já tem uma playlist chamada “$baseName”, então esta é “$name”.';
  }

  @override
  String get playlistImportRename => 'Renomear';

  @override
  String get playlistImportMissingHeader => 'Não estão neste celular';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'Elas ficam fora da playlist. Copie-as',
      one: 'Ela fica fora da playlist. Copie-a',
    );
    return '$_temp0 para a sua pasta Music e importe o arquivo de novo.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'as músicas',
      one: 'a música',
    );
    return 'Copie $_temp0 para a sua pasta Music e importe o arquivo de novo.';
  }

  @override
  String get playlistImportNothingTitle => 'Nada importado';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Nenhuma das $total músicas em “$name” está neste celular.',
      one: 'A única música em “$name” não está neste celular.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return 'Não foi possível ler “$fileName”';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'O arquivo pode estar danificado ou vazio. Nenhuma playlist foi criada.';

  @override
  String get playlistImportDone => 'Concluir';

  @override
  String get playlistImportOpen => 'Abrir playlist';

  @override
  String get playlistImportOk => 'OK';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'Playlist';

  @override
  String get playlistImportFailed => 'Não foi possível importar a playlist.';

  @override
  String get playlistImportTryAgain => 'Tentar de novo';

  @override
  String get backupSettingsGroup => 'Backup';

  @override
  String get backupSettingsRowTitle => 'Fazer backup de playlists e ajustes';

  @override
  String get backupSettingsRowSubtitle => 'Em uma pasta que você pode ver';

  @override
  String get backupSettingsRowFailed => 'O último backup falhou. Toque para corrigir.';

  @override
  String get backupRestoreRowTitle => 'Restaurar do backup';

  @override
  String get backupPageTitle => 'Backup';

  @override
  String get backupStatusSafeTitle => 'Suas playlists e configurações têm backup';

  @override
  String get backupStatusOffTitle => 'O backup automático está desativado';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'Último backup: $when. Os arquivos estão em “$folder”, onde qualquer gerenciador de arquivos pode vê-los.';
  }

  @override
  String get backupStatusNoneTitle => 'Ainda não há backups';

  @override
  String get backupStatusNoneAutoBody =>
      'O app faz o primeiro sozinho quando você tiver uma playlist, uma favorita ou uma avaliação.';

  @override
  String get backupStatusNoneNoFolderBody =>
      'Primeiro escolha uma pasta neste celular. Seus backups são salvos lá.';

  @override
  String get backupStatusNoneOffBody =>
      'O backup automático está desativado. Faça um agora para proteger suas playlists e configurações.';

  @override
  String get backupStatusFailedTitle => 'O último backup falhou';

  @override
  String backupStatusFailedBody(String folder) {
    return 'Não foi possível fazer o backup. O app não consegue salvar em “$folder”. A pasta pode ter sido excluída, ou o cartão SD retirado. Suas playlists e configurações neste celular estão bem.';
  }

  @override
  String get backupChooseFolder => 'Escolher pasta';

  @override
  String get backupTryAgain => 'Tentar de novo';

  @override
  String get backupNow => 'Fazer backup agora';

  @override
  String get backupNowBusy => 'Fazendo backup…';

  @override
  String get backupAutoHeader => 'Backup automático';

  @override
  String get backupAutoSwitch => 'Fazer backup automaticamente';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'Uma vez por dia, mesmo com o app fechado. Os últimos $count backups são mantidos.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'Uma vez por semana, mesmo com o app fechado. Os últimos $count backups são mantidos.';
  }

  @override
  String get backupAutoOffSubtitle => 'Desativado. Use “Fazer backup agora” para criar um.';

  @override
  String get backupAutoNoFolderSubtitle => 'Começa quando você escolher uma pasta';

  @override
  String get backupAutoOffNoFolderSubtitle => 'Desativado';

  @override
  String get backupHowOften => 'Frequência';

  @override
  String get backupEveryDay => 'Todo dia';

  @override
  String get backupEveryWeek => 'Toda semana';

  @override
  String get backupFolderSubtitle => 'Pasta de backup';

  @override
  String get backupFolderCantSave => 'Não dá para salvar aqui';

  @override
  String get backupFolderNone => 'Nenhuma pasta escolhida ainda';

  @override
  String get backupFolderChange => 'Alterar';

  @override
  String get backupFolderChoose => 'Escolher';

  @override
  String get backupHoldsHeader => 'O que o backup guarda';

  @override
  String get backupHoldsPlaylists => 'Playlists';

  @override
  String get backupHoldsFavourites => 'Favoritas';

  @override
  String get backupHoldsRatings => 'Avaliações';

  @override
  String get backupHoldsTagFixes => 'Correções de tags';

  @override
  String get backupHoldsAnalysis => 'Análise de músicas';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'Nenhuma ainda';

  @override
  String get backupAnalysisAddedNote => 'Adicionada às músicas ainda não analisadas neste celular';

  @override
  String get backupAnalysisSomeNote =>
      'As demais já foram analisadas, mudaram ou não estão neste celular';

  @override
  String get backupAnalysisZeroNote =>
      'As músicas já foram analisadas, mudaram ou não estão neste celular';

  @override
  String get backupHoldsChords => 'Acordes';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'Nenhum ainda';

  @override
  String get backupChordsAddedNote =>
      'Adicionados às músicas que ainda não têm acordes neste celular';

  @override
  String get backupChordsSomeNote => 'As demais já têm acordes neste celular ou não estão nele';

  @override
  String get backupChordsZeroNote => 'Estas músicas já têm acordes neste celular ou não estão nele';

  @override
  String get backupHoldsSettings => 'Configurações';

  @override
  String get backupHoldsAll => 'Todas';

  @override
  String get backupHoldsSounds => 'Seus sons';

  @override
  String get backupHoldsSoundsNote => 'Seus próprios sons no EQ & FX';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sons',
      one: '$count som',
      zero: 'Nenhum',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'Suas progressões de acordes';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count progressões',
      one: '$count progressão',
      zero: 'Nenhuma',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied =>
      'Seus arquivos de música não são copiados. Eles ficam onde estão.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · Antes de restaurar';
  }

  @override
  String get backupRecentHeader => 'Backups recentes';

  @override
  String backupRecentNone(String fileName) {
    return 'Os backups aparecem aqui, com nomes como $fileName.';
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
    return 'Hoje, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'Ontem, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'hoje, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'ontem, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'Escolha um backup e veja antes o que ele guarda';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return 'Backup salvo em $folder/$fileName';
  }

  @override
  String get backupNothingToSaveSnack =>
      'Ainda não há o que salvar. Crie uma playlist, adicione uma favorita ou avalie uma música primeiro.';

  @override
  String get backupUnchangedSnack =>
      'Nada mudou desde o último backup, então não foi preciso um novo arquivo.';

  @override
  String backupFailedSnack(String folder) {
    return 'Não foi possível fazer o backup. O app não consegue salvar em “$folder”.';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return 'Mostrando os backups em $folder';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'Novos backups vão para “$folder”. Os antigos ficam onde estão.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'Os backups vão para “$folder”';
  }

  @override
  String get backupRestoreIntro =>
      'Escolha um backup. Você vê o que ele guarda antes de qualquer mudança.';

  @override
  String backupRestoreInFolder(String folder) {
    return 'Em $folder';
  }

  @override
  String get backupChooseFile => 'Escolher um arquivo de backup…';

  @override
  String get backupChooseFileSubtitle => 'De outra pasta, ou um backup do seu celular antigo';

  @override
  String backupRestoreNoneTitle(String folder) {
    return 'Nenhum backup em $folder';
  }

  @override
  String get backupRestoreNoneBody =>
      'Um backup do seu celular antigo pode estar em outra pasta, como Download.';

  @override
  String get backupRestoreNoFolderTitle => 'Nenhuma pasta de backup escolhida ainda';

  @override
  String get backupRestoreNoFolderBody =>
      'Escolha a pasta onde estão seus backups ou um arquivo de backup.';

  @override
  String backupRestoreListFailed(String folder) {
    return 'O app não consegue abrir $folder';
  }

  @override
  String get backupChangeFolder => 'Alterar pasta';

  @override
  String get backupRestoreListFailedBody => 'Em vez disso, escolha um arquivo de backup.';

  @override
  String get backupRestoreConfirmTitle => 'Restaurar este backup?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'Isto substitui suas playlists, favoritas, avaliações, correções de tags e configurações atuais.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'Isto substitui suas playlists, favoritas, avaliações, correções de tags, configurações e sons próprios no EQ & FX.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'Isto substitui suas playlists, favoritas, avaliações, correções de tags, configurações, sons próprios no EQ & FX e progressões de acordes próprias.';

  @override
  String get backupRestoreWarningRest =>
      'Seus arquivos de música não são tocados. O app antes faz um backup de como tudo está agora, para você poder voltar.';

  @override
  String get backupCancel => 'Cancelar';

  @override
  String get backupRestoreAction => 'Restaurar';

  @override
  String get backupRestoring => 'Restaurando…';

  @override
  String get backupWrongNotBackupTitle => 'Este não é um backup deste app';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '“$fileName” não tem playlists nem configurações que este app consiga ler.';
  }

  @override
  String get backupWrongDamagedTitle => 'Este backup está danificado';

  @override
  String backupWrongDamagedBody(String fileName) {
    return 'Não dá para abrir “$fileName”. Ele pode ter sido cortado durante a cópia.';
  }

  @override
  String get backupWrongNewerTitle => 'Este backup é de uma versão mais nova do app';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'Atualize o app e tente “$fileName” de novo.';
  }

  @override
  String get backupNothingChangedTitle => 'Nada foi alterado';

  @override
  String get backupNothingChangedBody =>
      'Suas playlists, favoritas, avaliações, anotações, correções de tags, configurações, sons próprios no EQ & FX e progressões de acordes próprias estão como antes.';

  @override
  String get backupChooseAnother => 'Escolher outro';

  @override
  String get backupOk => 'OK';

  @override
  String backupOpenFailedSnack(String fileName) {
    return 'Não foi possível abrir $fileName. Tente de novo.';
  }

  @override
  String get backupRestoreFailedSnack => 'Não foi possível restaurar. Nada foi alterado.';

  @override
  String get backupDoneTitle => 'Backup restaurado';

  @override
  String backupDoneFrom(String when, String fileName) {
    return 'De $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'O que voltou';

  @override
  String get backupDoneMusicNotTouched => 'Seus arquivos de música não foram tocados.';

  @override
  String get backupDoneFoldersNotInBackup =>
      'Sua escolha de pastas de música não vai no backup. Você pode conferir em Configurações › Pastas de música.';

  @override
  String get backupUndoRestore => 'Desfazer restauração';

  @override
  String get backupDone => 'Concluir';

  @override
  String get backupUndoFailedSnack => 'Não foi possível desfazer a restauração';

  @override
  String get backupUndoneSnack => 'Tudo voltou a como estava antes da restauração';

  @override
  String get backupUndoneAnalysisStaysSnack =>
      'Tudo voltou a como estava. A análise de músicas permanece.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'Tudo voltou a como estava. A análise de músicas e os acordes permanecem.';

  @override
  String get backupUndoneChordsStaySnack => 'Tudo voltou a como estava. Os acordes permanecem.';

  @override
  String get backupMissingHeader => 'Não estão neste celular';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas do backup não estão neste celular. O que é delas ficou de fora:',
      one: '$count música do backup não está neste celular. O que é dela ficou de fora:',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'Músicas em playlists';

  @override
  String get backupMissingPlays => 'Reproduções';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'Mostrar todas as $count';
  }

  @override
  String get tagEditorMenuItem => 'Editar tags';

  @override
  String get tagEditorEditAlbum => 'Editar tags';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editar tags de todas as $count músicas',
      one: 'Editar tags desta música',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'Editar tags';

  @override
  String tagEditorTitleMany(int count) {
    return 'Editar $count músicas';
  }

  @override
  String get tagEditorSave => 'Salvar';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'Músicas escolhidas';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'Mostrar todas as $count músicas';
  }

  @override
  String get tagEditorShowFewer => 'Mostrar menos';

  @override
  String get tagEditorBackupNoteTitle => 'Um backup é guardado';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'Antes de qualquer arquivo mudar, as tags antigas são copiadas para “$folder”. Você também pode desfazer logo após salvar.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'Antes de qualquer arquivo mudar, as tags antigas são copiadas para sua pasta de backup. Você escolhe essa pasta ao salvar. Também dá para desfazer logo após salvar.';

  @override
  String get tagEditorTagsHeader => 'Tags';

  @override
  String get tagEditorFieldTitle => 'Título';

  @override
  String get tagEditorFieldArtist => 'Artista';

  @override
  String get tagEditorFieldAlbum => 'Álbum';

  @override
  String get tagEditorFieldAlbumArtist => 'Artista do álbum';

  @override
  String get tagEditorFieldGenre => 'Gênero';

  @override
  String get tagEditorFieldYear => 'Ano';

  @override
  String get tagEditorFieldTrackNumber => 'Número da faixa';

  @override
  String get tagEditorChanged => 'Alterado';

  @override
  String tagEditorRevert(String field) {
    return 'Desfazer alteração em $field';
  }

  @override
  String tagEditorWas(String value) {
    return 'Era: “$value”';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Para todas as $count músicas',
      two: 'Para as duas músicas',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Diferente em cada música: $values. Digite para definir um valor para todas as $count.',
      two: 'Diferente em cada música: $values. Digite para definir um valor para as duas.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown e mais $count';
  }

  @override
  String tagEditorQuoted(String value) {
    return '“$value”';
  }

  @override
  String get tagEditorEmptyValue => '(vazio)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Cada música mantém o próprio título. Digite só se quiser o mesmo título em todas as $count.',
      two: 'Cada música mantém o próprio título. Digite só se quiser o mesmo título nas duas.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'Manter valores diferentes';

  @override
  String get tagEditorNoYear => 'Sem ano';

  @override
  String get tagEditorNoTrackNumber => 'Sem número de faixa';

  @override
  String get tagEditorTrackKeepsOwn => 'Cada música mantém o seu';

  @override
  String tagEditorTrackNow(String values) {
    return 'Agora: $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'Agora: $values ($count sem número).';
  }

  @override
  String get tagEditorTrackAlone => 'Para mudar o número de uma faixa, edite a música sozinha.';

  @override
  String get tagEditorEmpty => 'Vazio';

  @override
  String get tagEditorYearError => 'Digite um ano com 4 dígitos, como 2016';

  @override
  String get tagEditorTrackNumberError => 'Digite um número de faixa, como 3 ou 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return 'Remover “$part” do título?';
  }

  @override
  String get tagEditorRemove => 'Remover';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'Parecem ser $count artistas. Separar para cada um ter sua própria página de artista?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'Parecem ser $count gêneros. Separar?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'Só uma sugestão: alguns nomes têm vírgula, & ou /, como AC/DC ou Earth, Wind & Fire.';

  @override
  String get tagEditorSplitGenresNote =>
      'Só uma sugestão: alguns gêneros têm / ou &, como R&B ou Drum & Bass.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return 'Separar em $count artistas';
  }

  @override
  String get tagEditorSplit => 'Separar';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas têm mais de um artista em um só nome, como “$example”.',
      one: '$count música tem mais de um artista em um só nome, como “$example”.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas têm mais de um gênero em um só nome, como “$example”.',
      one: '$count música tem mais de um gênero em um só nome, como “$example”.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'Separar cada uma';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas terão os artistas separados.',
      one: '$count música terá os artistas separados.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas terão os gêneros separados.',
      one: '$count música terá os gêneros separados.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'Não separar';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'Artistas · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'Gêneros · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'Salvos como $count artistas separados no arquivo.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'Salvos como $count gêneros separados no arquivo.';
  }

  @override
  String get tagEditorJoin => 'Juntar em um só nome';

  @override
  String get tagEditorAiNote =>
      'Tags de IA (estilo, clima, instrumentos, idioma) não são editadas aqui. Toque em uma em Tocando agora › Informações da música e use “Errado?”.';

  @override
  String get tagEditorDiscardTitle => 'Descartar suas alterações?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'As alterações em $count músicas não foram salvas. Os arquivos ficam como estão.',
      one: 'As alterações nesta música não foram salvas. Os arquivos ficam como estão.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'Continuar editando';

  @override
  String get tagEditorDiscard => 'Descartar';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salvar alterações em $count arquivos?',
      one: 'Salvar alterações neste arquivo?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count já iguais';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas escolhidas',
      one: '$count música escolhida',
    );
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return 'Separado em $count: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'Unido em um só nome: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'Separar em artistas diferentes';

  @override
  String get tagEditorSplitSeparateGenres => 'Separar em gêneros diferentes';

  @override
  String get tagEditorRemoved => 'Removido';

  @override
  String get tagEditorBackedUpFirst => 'Antes, as tags antigas vão para o backup';

  @override
  String tagEditorBackedUpTo(String path) {
    return 'Para $path. Suas correções de tags de IA não mudam.';
  }

  @override
  String get tagEditorCancel => 'Cancelar';

  @override
  String tagEditorSaveFiles(int count) {
    return 'Salvar $count arquivos';
  }

  @override
  String get tagEditorSaving => 'Salvando…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return 'Salvando $done de $total arquivos…';
  }

  @override
  String get tagEditorSavedOne => 'Salvo. As tags antigas estão no backup.';

  @override
  String tagEditorSavedMany(int count) {
    return '$count arquivos salvos. As tags antigas estão no backup.';
  }

  @override
  String get tagEditorUndoneOne => 'Desfeito. O arquivo tem de novo as tags antigas.';

  @override
  String tagEditorUndoneMany(int count) {
    return 'Desfeito. $count arquivos têm de novo as tags antigas.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Desfeito em $done de $total arquivos. Os outros mantêm as tags novas.',
      one: 'Desfeito em $done de $total arquivos. O outro mantém as tags novas.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Não foi possível desfazer. Os $count arquivos mantêm as tags novas.',
      one: 'Não foi possível desfazer. $count arquivo mantém as tags novas.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total músicas salvas',
      one: '$total música salva',
    );
    return '$saved de $_temp0';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não puderam ser alteradas, então ficaram como estavam.',
      one: '$count não pôde ser alterada, então ficou como estava.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'Nenhuma música foi alterada';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nenhuma das $count músicas pôde ser alterada. Elas ficaram como estavam.',
      one: 'Esta música não pôde ser alterada. Ficou como estava.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'Não puderam ser alteradas';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'As tags antigas das $count músicas salvas estão no backup',
      one: 'As tags antigas de $count música salva estão no backup',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return 'Em $path. Desfazer as coloca de volta.';
  }

  @override
  String get tagEditorOk => 'OK';

  @override
  String get tagEditorNoFolderTitle => 'Escolha primeiro uma pasta de backup';

  @override
  String get tagEditorNoFolderBody =>
      'As tags antigas são copiadas para lá antes de qualquer arquivo mudar, para você poder restaurá-las.';

  @override
  String get tagEditorFolderFailedTitle => 'Não foi possível fazer backup das tags antigas';

  @override
  String get tagEditorFolderFailedBody =>
      'Nada foi alterado. A pasta de backup não pode ser usada. Escolha outra pasta e salve de novo.';

  @override
  String get tagEditorChooseFolder => 'Escolher pasta';

  @override
  String tagEditorProblemFileType(String type) {
    return 'Arquivo $type. O app não consegue gravar tags neste tipo de arquivo.';
  }

  @override
  String get tagEditorProblemStorage => 'Está no cartão SD, que este app não pode alterar.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'Este celular usa Android 10 ou anterior. O app altera arquivos a partir do Android 11.';

  @override
  String get tagEditorProblemSpace =>
      'Não há espaço livre suficiente no celular para alterar este arquivo com segurança.';

  @override
  String get tagEditorProblemAccess => 'Você não permitiu que o app alterasse este arquivo.';

  @override
  String get tagEditorProblemNotFound => 'O arquivo sumiu. Pode ter sido movido ou excluído.';

  @override
  String get tagEditorProblemRead => 'Não foi possível ler as tags do arquivo.';

  @override
  String get tagEditorProblemWrite => 'A gravação das novas tags falhou.';

  @override
  String get tagEditorProblemVerify => 'As novas tags não foram lidas de volta como esperado.';

  @override
  String tagEditorProblemRestore(String path) {
    return 'A gravação falhou e não foi possível recolocar o arquivo antigo. A música antiga está em $path.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'A gravação falhou e não foi possível recolocar o arquivo antigo. O app guarda a música antiga e pede para recolocá-la na próxima vez que abrir.';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'O app fechou enquanto salvava esta música, e ela ainda não foi recolocada.';

  @override
  String get tagEditorFieldLyrics => 'Letra';

  @override
  String get tagEditorLyricsHeader => 'Letra';

  @override
  String get tagEditorNoLyrics => 'Sem letra. Digite ou cole aqui.';

  @override
  String get tagEditorKeepEachLyrics => 'Manter a letra de cada música';

  @override
  String get tagEditorLyricsHelp => 'Texto simples, salvo dentro do arquivo de música.';

  @override
  String get tagEditorLyricsFileWins =>
      'Salvo dentro do arquivo de música. O Suzu mostra o arquivo .lrc desta música em vez deste texto.';

  @override
  String get tagEditorTimedLyricsWin =>
      'Salvo dentro do arquivo de música. O Suzu mostra a letra sincronizada desta música em vez deste texto.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$count de $total músicas têm letra. Digite para substituir em todas as $total.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nova letra, $count linhas',
      one: 'Nova letra, $count linha',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'Capa';

  @override
  String get tagEditorFieldCover => 'Capa';

  @override
  String get tagEditorCoverInFile => 'Capa do arquivo';

  @override
  String get tagEditorCoverInFileBody => 'A imagem salva dentro da música';

  @override
  String get tagEditorNoCoverInFile => 'Sem capa no arquivo';

  @override
  String get tagEditorNoCoverInFileBody => 'O app mostra uma capa padrão';

  @override
  String get tagEditorKeepEachCover => 'Manter a capa de cada música';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$count de $total músicas têm uma';
  }

  @override
  String get tagEditorChooseImage => 'Escolher uma imagem…';

  @override
  String get tagEditorChooseImageBody => 'Das suas fotos';

  @override
  String get tagEditorImagePicked => 'Escolhida das suas fotos';

  @override
  String get tagEditorRemoveCover => 'Remover a capa';

  @override
  String get tagEditorRemoveCoverBody => 'A capa padrão aparece no lugar';

  @override
  String get tagEditorNewCover => 'Nova imagem';

  @override
  String get tagEditorCoverRemoved => 'Removida. A capa padrão aparece.';

  @override
  String get trimSongMenu => 'Cortar música';

  @override
  String get trimSongTitle => 'Cortar música';

  @override
  String get trimSongSave => 'Salvar';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint =>
      'Arraste as duas alças para escolher o trecho a manter. Faça pinça para ampliar.';

  @override
  String get trimSongReading => 'Lendo a música…';

  @override
  String get trimSongWaveformFailed => 'Não foi possível ler o som desta música.';

  @override
  String get trimSongWaveformFailedBody =>
      'O arquivo pode estar danificado. A música continua tocando como antes.';

  @override
  String get trimSongTryAgain => 'Tentar de novo';

  @override
  String trimSongUnsupported(String type) {
    return 'Ainda não dá para cortar arquivos $type.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'Este arquivo $type não pode ser cortado.';
  }

  @override
  String get trimSongUnsupportedBody =>
      'A maioria das músicas em MP3, WAV, M4A, FLAC, OGG e Opus pode ser cortada.';

  @override
  String get trimSongAndroidTooOld => 'Para cortar músicas, é preciso Android 11 ou mais novo.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'Este celular usa Android $version. A música continua tocando como antes.';
  }

  @override
  String get trimSongStartHandle => 'Início do trecho a manter';

  @override
  String get trimSongEndHandle => 'Fim do trecho a manter';

  @override
  String trimSongStartValue(String time) {
    return 'Início $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'Fim $time';
  }

  @override
  String get trimSongPlayFromView => 'Tocar a partir do meio do trecho visível';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '$secondsString segundo',
    );
    return 'Mover o trecho mantido $_temp0 para antes';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '$secondsString segundo',
    );
    return 'Mover o trecho mantido $_temp0 para depois';
  }

  @override
  String get trimSongZoomOut => 'Diminuir zoom';

  @override
  String get trimSongZoomIn => 'Aumentar zoom';

  @override
  String get trimSongInView => 'Trecho da música visível';

  @override
  String trimSongRange(String start, String end) {
    return '$start a $end';
  }

  @override
  String get trimSongStart => 'Início';

  @override
  String get trimSongEnd => 'Fim';

  @override
  String get trimSongNewLength => 'Nova duração';

  @override
  String trimSongOldLength(String length) {
    return 'era $length';
  }

  @override
  String get trimSongPlay => 'Tocar';

  @override
  String trimSongPlayLast(int seconds) {
    return 'Tocar os últimos $seconds s';
  }

  @override
  String get trimSongStop => 'Parar';

  @override
  String get trimSongTapTip => 'Toque dentro do trecho mantido para tocar a partir dali.';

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
      one: '$secondsString segundo',
    );
    return 'Mover o início $_temp0 para antes';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '$secondsString segundo',
    );
    return 'Mover o início $_temp0 para depois';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '$secondsString segundo',
    );
    return 'Mover o fim $_temp0 para antes';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString segundos',
      one: '$secondsString segundo',
    );
    return 'Mover o fim $_temp0 para depois';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return 'Cortar “$title” para $length?';
  }

  @override
  String get trimSongConfirmBody => 'As partes cortadas são removidas do arquivo para sempre.';

  @override
  String get trimSongKeeps => 'Mantém';

  @override
  String get trimSongLength => 'Duração';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'Cancelar';

  @override
  String get trimSongConfirmCut => 'Cortar e salvar';

  @override
  String get trimSongTrimming => 'Cortando…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '“$title” cortada · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return 'Não foi possível cortar “$title”.';
  }

  @override
  String get trimSongFileUnchanged => 'O arquivo não foi alterado.';

  @override
  String get trimSongNoSpace =>
      'Não há espaço livre suficiente no celular para cortar esta música com segurança.';

  @override
  String trimSongRestoreFailed(String path) {
    return 'A gravação falhou e não foi possível recolocar o arquivo antigo. A música antiga está em $path.';
  }

  @override
  String get trimSongRestoreKept =>
      'A gravação falhou e não foi possível recolocar o arquivo antigo. O app guarda a música antiga e pede para recolocá-la na próxima vez que abrir.';

  @override
  String get trimSongBrokenEarlier =>
      'O app fechou enquanto salvava esta música, e ela ainda não foi recolocada.';

  @override
  String songRescueTitle(String title) {
    return 'O app fechou enquanto salvava “$title”';
  }

  @override
  String get songRescueBody =>
      'O arquivo da música ficou incompleto. O app ainda tem a música inteira como era antes.';

  @override
  String get songRescuePutBack => 'Recolocar a música';

  @override
  String get songRescuePuttingBack => 'Recolocando…';

  @override
  String get songRescueNotNow => 'Agora não';

  @override
  String songRescueDone(String title) {
    return '“$title” está como antes';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '“$title” está como antes. O arquivo que estava no lugar dela está em $path.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return 'Não foi possível recolocar “$title”';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '“$title” foi salva em outra pasta';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'Não foi possível voltar ao lugar antigo. A música inteira está em $path.';
  }

  @override
  String get songRescueCopyKept =>
      'O app guarda a música antiga e pergunta de novo na próxima vez que abrir.';

  @override
  String songRescueOtherFileAt(String path) {
    return 'O arquivo que estava no lugar dela está em $path.';
  }

  @override
  String get songRescueOk => 'OK';

  @override
  String get trimSongOk => 'OK';

  @override
  String get whatsNewTitle => 'Novidades';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'Versão $version';
  }

  @override
  String get whatsNewPromiseTitle => 'Nossa promessa: nenhuma atualização remove um recurso';

  @override
  String get whatsNewPromiseBody =>
      'Grandes mudanças de visual são sempre escolha sua, e o layout atual continua até você trocar.';

  @override
  String whatsNewVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get whatsNewFooter => 'Todas as versões estão listadas aqui, com o que mudou.';

  @override
  String get settingsGroupCar => 'Carro e Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Começar a tocar quando o Bluetooth conectar';

  @override
  String get batteryStillStopsTitle => 'Ainda para? Veja os passos';

  @override
  String get batteryStillStopsSubtitle =>
      'Xiaomi e alguns outros celulares têm sua própria economia de bateria';

  @override
  String get deleteFromPhone => 'Excluir do celular';

  @override
  String deleteConfirmTitleOne(String title) {
    return 'Excluir “$title”?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count músicas?',
      one: 'Excluir esta música?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Elas vão para a lixeira do celular. Você pode desfazer.',
      one: 'Ela vai para a lixeira do celular. Você pode desfazer.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'Cancelar';

  @override
  String get deleteUndoDeleted => 'Excluída';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '“$title”';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => 'Na lixeira por 30 dias';

  @override
  String deleteUndoStrip(String title) {
    return '“$title” excluída';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'Desfazer: recolocar $what';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '“$title” movida para a lixeira do celular. Botão Desfazer disponível.';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count músicas movidas para a lixeira do celular. Botão Desfazer disponível.';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Desfazer fechado. As músicas continuam na lixeira do celular.',
      one: 'Desfazer fechado. $count música continua na lixeira do celular.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '“$title” restaurada';
  }

  @override
  String deleteRestoredMany(int count) {
    return '$count músicas restauradas';
  }

  @override
  String get deleteNeedsAndroid11 => 'Para excluir músicas, é preciso Android 11 ou mais novo.';

  @override
  String selectionCount(int count) {
    return '$count selecionadas';
  }

  @override
  String get selectionNone => 'Selecione músicas';

  @override
  String get selectionClose => 'Fechar seleção';

  @override
  String get selectionSelectAll => 'Selecionar tudo';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Selecionar todas as $count músicas desta lista',
      one: 'Selecionar a $count música desta lista',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'Desmarcar tudo';

  @override
  String get selectionDeselectAllLabel => 'Desmarcar todas as músicas';

  @override
  String get selectionTopBarLabel => 'Músicas selecionadas';

  @override
  String get selectionActionsLabel => 'Ações para as músicas selecionadas';

  @override
  String get selectionAddToPlaylist => 'Adicionar à playlist';

  @override
  String get selectionDelete => 'Excluir';

  @override
  String get selectionRemove => 'Remover';

  @override
  String get selectionMore => 'Mais';

  @override
  String addManyTitle(int count) {
    return 'Adicionar $count músicas a…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second e mais $more';
  }

  @override
  String addManyNewHint(int count) {
    return 'Dê um nome e estas $count músicas entram primeiro';
  }

  @override
  String addManyAllIn(int count) {
    return 'Todas as $count já estão';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$inCount de $count já estão';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas adicionadas',
      one: '$count música adicionada',
    );
    return '$_temp0 a $name';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas adicionadas',
      one: '$count música adicionada',
    );
    return '$_temp0 a $name · $already já estavam';
  }

  @override
  String addManyNameSubtitle(int count) {
    return 'As $count músicas escolhidas entram primeiro.';
  }

  @override
  String get addToPlaylistPick => 'Escolha uma playlist';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '$count playlist',
    );
    return 'Adicionar a $_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '$count playlist',
    );
    return 'Remover de $_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => 'Salvar alterações';

  @override
  String addToPlaylistAdded(String where) {
    return 'Adicionada a $where';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return 'Removida de $where';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '“$name”';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first e $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count playlists';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return 'Não foi possível tocar “$title”, então ela foi pulada.';
  }

  @override
  String playerSongFailed(String title) {
    return 'Não foi possível tocar “$title”.';
  }

  @override
  String get playerSongFailedNoTitleSkipped =>
      'Não foi possível tocar uma música, então ela foi pulada.';

  @override
  String get playerSongFailedNoTitle => 'Não foi possível tocar esta música.';

  @override
  String get openedFileListName => 'Arquivo aberto';

  @override
  String openedFileFailed(String name) {
    return 'Não foi possível abrir “$name”.';
  }

  @override
  String get openedFileFailedNoName => 'Não foi possível abrir este arquivo.';

  @override
  String get nowPlayingStyleUnsure => 'Incerto';

  @override
  String get lyricsWithChords => 'Com acordes';

  @override
  String get chordsTitle => 'Acordes';

  @override
  String get chordsAnalysingFast => 'Analisando a música com os acordes no modo Rápido…';

  @override
  String get chordsAnalysingDetailed => 'Analisando a música com os acordes no modo Detalhado…';

  @override
  String get chordsAnalysingText =>
      'Os acordes rápidos levam alguns segundos, ou alguns minutos em músicas muito longas. Eles ficam salvos para esta música, então não precisa fazer de novo. Você pode continuar ouvindo.';

  @override
  String get chordsAnalysingDetailedText =>
      'Os acordes detalhados levam mais ou menos o tempo da música. Eles ficam salvos para esta música, então não precisa fazer de novo. Você pode continuar ouvindo.';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => 'Parar';

  @override
  String get chordsUseFast => 'Usar Rápido nesta música';

  @override
  String get chordsNotAnalysed => 'Esta música ainda não foi analisada';

  @override
  String get chordsAnalyse => 'Analisar música';

  @override
  String get chordsNone => 'Nenhum acorde detectado';

  @override
  String get chordsNoneText => 'Isso pode acontecer com fala, bateria ou ruído.';

  @override
  String get chordsFailed => 'Não foi possível analisar esta música';

  @override
  String get chordsAiNote => 'Detectados por IA. Alguns acordes podem estar errados.';

  @override
  String get chordsAiNoteShort => 'Detectados por IA, podem estar errados.';

  @override
  String get chordsGetDetailed => 'Obter os detalhados';

  @override
  String get chordsDetailedFailed => 'Os acordes detalhados não funcionaram.';

  @override
  String get chordsDetailedWaiting => 'Os acordes detalhados estão esperando outra música…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'Acordes detalhados… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'Acordes rápidos… $progress';
  }

  @override
  String get chordsDetailedReady => 'Os acordes detalhados estão prontos';

  @override
  String get chordsShowDetailed => 'Mostrar';

  @override
  String get chordsModelFast => 'Rápido';

  @override
  String get chordsModelFastText =>
      'Usa um modelo menor, o ChordMini BTC. Acordes básicos (M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => 'Detalhado';

  @override
  String get chordsModelDetailedText =>
      'Usa um modelo maior, o Tsumugi Chords. Conhece mais tipos de acorde, como C/E, add e alt. Leva alguns minutos por música.';

  @override
  String chordsModelChip(String model) {
    return 'Acordes: $model. Alterar para esta música';
  }

  @override
  String get chordsOfThisSong => 'Acordes desta música';

  @override
  String get chordProgression => 'Progressão de acordes';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Progressão Axis',
      'fifties': 'Progressão dos anos 50',
      'komuro': 'Progressão Komuro',
      'turnaround': 'Turnaround',
      'circleOfFifths': 'Círculo das quintas',
      'twoFiveOne': 'Dois-cinco-um',
      'threeChords': 'Truque dos três acordes',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Progressão Just the Two of Us',
      'andalusian': 'Cadência andaluza',
      'canon': 'Cânone de Pachelbel',
      'mixolydian': 'Vamp mixolídio',
      'twelveBarBlues': 'Blues de 12 compassos',
      'hopscotch': 'Progressão Hopscotch',
      'marioCadence': 'Cadência Mario',
      'junjo': 'Progressão Junjo',
      'ragtime': 'Progressão ragtime',
      'backdoor': 'Progressão backdoor',
      'dameronTurnaround': 'Turnaround de Tadd Dameron',
      'coltraneChanges': 'Coltrane changes',
      'minorTwoFiveOne': 'Dois-cinco-um menor',
      'aeolianShuttle': 'Vaivém eólio',
      'lament': 'Lamento',
      'extendedPlagal': 'Progressão plagal estendida',
      'minorBlues': 'Blues menor',
      'eightBarBlues': 'Blues de 8 compassos',
      'sixteenBarBlues': 'Blues de 16 compassos',
      'cityPopDescent': 'Descida city pop',
      'stepwiseDescent': 'Descida por graus',
      'plagalSigh': 'Suspiro plagal',
      'creep': 'Progressão Creep',
      'lydianCadence': 'Cadência lídia',
      'chromaticDescent': 'Descida cromática',
      'risingSun': 'Progressão Rising Sun',
      'folia': 'La Folia',
      'romanesca': 'Romanesca',
      'passamezzoAntico': 'Passamezzo antico',
      'neapolitanCadence': 'Cadência napolitana',
      'tritoneTwoFiveOne': 'Substituição de trítono',
      'tritoneTurnaround': 'Turnaround de trítono',
      'aTrain': 'Progressão A Train',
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
    return 'Progressão de acordes: $numbers';
  }

  @override
  String get chordProgressionTwo => 'Dois loops se repetem nesta música.';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'Detectada só nos acordes do modo $model';
  }

  @override
  String get chordProgressionPlaying => 'Tocando agora';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trechos · toque em um para ouvir',
      one: '$count trecho · toque para ouvir',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trechos · toque em um para ouvir esta música',
      one: '$count trecho · toque para ouvir esta música',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trechos',
      one: '$count trecho',
    );
    return 'Onde ela toca na música, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return 'Tocando a partir de $time';
  }

  @override
  String progressionPlayFrom(String time) {
    return 'Tocar a partir de $time';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'Tocar esta música a partir de $time';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return 'Tocando “$title” a partir de $time';
  }

  @override
  String get chordProgressionNoName => 'Sem nome';

  @override
  String get progressionYours => 'Sua';

  @override
  String get progressionAll => 'Todas as progressões de acordes';

  @override
  String chordProgressionText(String key, String note) {
    return 'Cada número é um grau da escala de $key, então 1 é $note.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression (em $key)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'Os acordes cabem melhor neste tom do que no tom da música ($key).';
  }

  @override
  String get chordProgressionNone => 'Nenhum acorde repetido detectado nesta música.';

  @override
  String get chordProgressionNotAnalysed =>
      'Os acordes desta música ainda não foram analisados. A progressão de acordes aparece quando forem.';

  @override
  String get chordProgressionOpenChords => 'Abrir Acordes';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Só as suas $count músicas com acordes podem corresponder.',
      one: 'Só a sua $count música com acordes pode corresponder.',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Só as $count músicas daqui com acordes podem corresponder.',
      one: 'Só a $count música daqui com acordes pode corresponder.',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'Ainda não há músicas com acordes. Toque uma música e abra Acordes em Tocando agora. Quando os acordes dela estiverem prontos, as progressões aparecem aqui.';

  @override
  String get progressionNoChordsHere =>
      'Ainda não há músicas com acordes nesta playlist. Toque uma música e abra Acordes em Tocando agora. Quando os acordes dela estiverem prontos, as progressões aparecem aqui.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Só as suas $count músicas com acordes',
      one: 'Só a sua $count música com acordes',
    );
    return 'Ex.: 1-5-6-4 · Progressão Axis. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'Ainda não há músicas com acordes. Toque uma música e abra Acordes em Tocando agora. Quando os acordes dela estiverem prontos, você pode usar esta regra.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs Cada número é um grau da escala.';
  }

  @override
  String get progressionsAbout => 'Sobre as progressões de acordes';

  @override
  String get progressionCommonLoop => 'Loop comum';

  @override
  String get progressionAddOwn => 'Adicionar sua progressão';

  @override
  String progressionEditOwn(String name) {
    return 'Editar $name';
  }

  @override
  String get progressionEditOwnAll => 'Adicionar ou editar suas progressões';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nenhuma progressão conhecida nas $count músicas com acordes.',
      one: 'Nenhuma progressão conhecida na $count música com acordes.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'O Suzu ainda está descobrindo as progressões de acordes das suas músicas, então mais músicas podem corresponder em instantes.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'O Suzu não conseguiu descobrir as progressões de acordes de $_temp0, então podem faltar músicas aqui. Ele tenta de novo na próxima vez que você abrir o app.';
  }

  @override
  String get progressionUnknownRule =>
      'Esta versão do Suzu não conhece a progressão de acordes das regras. Atualize o Suzu ou escolha outra.';

  @override
  String get progressionDeletedRule =>
      'Todas as progressões de acordes da regra foram excluídas, então nenhuma música corresponde. Escolha outra.';

  @override
  String get progressionDeletedFilter =>
      'Todas as progressões de acordes que você escolheu foram excluídas, então nenhuma música corresponde.';

  @override
  String get progressionDeleted => 'Progressão excluída';

  @override
  String progressionMajorStep(String step) {
    return '$step maior';
  }

  @override
  String progressionMinorStep(String step) {
    return '$step menor';
  }

  @override
  String get progressionUnknown => 'Progressão desconhecida';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'Trabalhando nesta música… $progress';
  }

  @override
  String get chordsWaitingForSong => 'Esperando outra música…';

  @override
  String get chordsModelFailed => 'Não funcionou. Toque para tentar de novo.';

  @override
  String get chordsForEverySong => 'Para todas as músicas';

  @override
  String get chordsDetail => 'Detalhe dos acordes';

  @override
  String get allChordsTitle => 'Analisar acordes de todas as músicas';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas sem acordes',
      one: '$count música sem acordes',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'Ainda não há músicas na sua biblioteca';

  @override
  String get allChordsRunning => 'Analisando acordes de todas as músicas';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done de $total músicas',
      one: '$done de $total música',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'falta cerca de $time';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'falta menos de um minuto';

  @override
  String get allChordsAfterAnalysis => 'Continua depois da análise de músicas';

  @override
  String get allChordsStop => 'Parar';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Parado. $count músicas receberam acordes.',
      one: 'Parado. $count música recebeu acordes.',
      zero: 'Parado. Nenhuma música recebeu acordes.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Acordes prontos para $count músicas',
      one: 'Acordes prontos para $count música',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'Todas as músicas têm acordes.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todas as músicas têm acordes, menos $count músicas com mais de $length.',
      one: 'Todas as músicas têm acordes, menos $count música com mais de $length.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas não puderam ser analisadas.',
      one: '$count música não pôde ser analisada.',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas ainda não têm acordes no modo $model.',
      one: '$count música ainda não tem acordes no modo $model.',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas já têm.',
      one: '$count música já tem.',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return 'Não há mais músicas para analisar com $model.';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Acordes básicos, como menor, sétima e sus4. Cerca de $seconds segundos por música.',
      one: 'Acordes básicos, como menor, sétima e sus4. Cerca de $seconds segundo por música.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'Mais tipos de acorde, como C/E e add9. Leva mais ou menos o tempo de cada música.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todas as $count músicas: cerca de $time',
      one: '$count música: cerca de $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Todas as $count músicas: menos de um minuto',
      one: '$count música: menos de um minuto',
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
  String get allChordsBattery => 'Usa bateria e continua em segundo plano';

  @override
  String get allChordsBatteryText => 'Você pode continuar ouvindo ou fechar o app.';

  @override
  String get allChordsBatteryCharging =>
      'Só enquanto o celular carrega, como você escolheu. Você pode continuar ouvindo ou fechar o app.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas com mais de $length ficam de fora',
      one: '$count música com mais de $length fica de fora',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Para analisar uma, toque-a e abra Acordes.',
      one: 'Para analisá-la, toque-a e abra Acordes.',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '$hours hora',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas não podem ser lidas e ficam de fora',
      one: '$count música não pode ser lida e fica de fora',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'O Suzu não consegue saber a duração delas, ou o app fechou enquanto as analisava.';

  @override
  String get allChordsCancel => 'Cancelar';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analisar $count músicas',
      one: 'Analisar $count música',
      zero: 'Analisar',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'Próximo';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'em $count batidas',
      one: 'em $count batida',
    );
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return 'em $time';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Próximo em $count batidas',
      one: 'Próximo em $count batida',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'Próximo em $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count batidas',
      one: '$count batida',
    );
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'Acordes lado a lado';

  @override
  String get chordsAllBeats => 'Todos os acordes, batida por batida';

  @override
  String get chordsLast => 'Último acorde';

  @override
  String get chordsNoMore => 'Não há mais acordes';

  @override
  String get chordsNoChord => 'Sem acorde';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'bemol',
      'sharp': 'sustenido',
      'major': 'maior',
      'minor': 'menor',
      'dim': 'diminuto',
      'aug': 'aumentado',
      'sus': 'sus',
      'add': 'add',
      'over': 'com baixo em',
      'n2': 'dois',
      'n4': 'quatro',
      'n5': 'cinco',
      'n6': 'seis',
      'n7': 'sete',
      'n9': 'nove',
      'n11': 'onze',
      'n13': 'treze',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. Próximo: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return 'soa como $chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'Baixo: $note';
  }

  @override
  String get chordsNow => 'Agora';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, em $time. Ir para lá';
  }

  @override
  String get chordsComing => 'Próximos acordes';

  @override
  String get chordsViewTitle => 'Visualização dos acordes';

  @override
  String chordsViewChip(String view) {
    return 'Visualização dos acordes: $view. Alterar';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · capotraste $fret';
  }

  @override
  String get chordsShapes => 'Posições';

  @override
  String get chordsOverview => 'Visão geral';

  @override
  String get chordsGroupsLabel => 'Com posições ou só os acordes';

  @override
  String get chordsGuitar => 'Violão';

  @override
  String get chordsPiano => 'Piano';

  @override
  String get chordsBass => 'Baixo';

  @override
  String get chordsUkulele => 'Ukulele';

  @override
  String get chordsStyle => 'Estilo';

  @override
  String get chordsStyleBig => 'Acorde grande';

  @override
  String get chordsStyleCards => 'Cartões';

  @override
  String get chordsStyleTable => 'Tabela';

  @override
  String get chordsBigLetters => 'Letras grandes';

  @override
  String get chordsCapo => 'Capotraste';

  @override
  String get chordsCapoText => 'Os acordes mostram as posições que você faz';

  @override
  String get chordsCapoOff => 'Desativado';

  @override
  String chordsCapoFret(int fret) {
    return 'Casa $fret';
  }

  @override
  String get chordsCapoDown => 'Capotraste uma casa abaixo';

  @override
  String get chordsCapoUp => 'Capotraste uma casa acima';

  @override
  String get chordsLeftHanded => 'Canhoto';

  @override
  String get chordsLeftHandedText => 'Inverte as posições';

  @override
  String get chordsInTable => 'Na tabela';

  @override
  String get chordsInTableBoth => 'Ambos';

  @override
  String get chordsInTableNumbers => 'Números';

  @override
  String get chordsNotation => 'Notação';

  @override
  String get chordsNotationFull => 'Completa';

  @override
  String get chordsNotationJazz => 'Jazz';

  @override
  String chordsSpokenNumber(String number) {
    return 'número $number';
  }

  @override
  String get progressionsPageTitle => 'Progressões de acordes';

  @override
  String get progressionsPageNoChords =>
      'Ainda não há músicas com acordes. Toque uma música e abra Acordes em Tocando agora.';

  @override
  String get progressionsPageStep => 'Cada número é um grau da escala.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count progressões de acordes conhecidas detectadas.',
      one: '$count progressão de acordes conhecida detectada.',
      zero: 'Nenhuma progressão de acordes conhecida detectada ainda.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'Suas';

  @override
  String get progressionsPageAdd => 'Adicionar sua progressão';

  @override
  String progressionsPageEdit(String name) {
    return 'Editar $name';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'Pop',
      'japanesePop': 'Pop japonês',
      'kPop': 'K-pop',
      'cityPop': 'City pop',
      'jazz': 'Jazz',
      'gospelSoul': 'Gospel e soul',
      'bluesRock': 'Blues e rock',
      'folkCountry': 'Folk e country',
      'latinFlamenco': 'Latina e flamenco',
      'electronic': 'Eletrônica',
      'filmGames': 'Filmes e jogos',
      'classical': 'Clássica e barroca',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'Loops comuns';

  @override
  String get progressionsPageLoopsNote => 'Sem nome usual, então só os números aparecem.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
      zero: 'Nenhuma das suas músicas ainda',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'Em um tom menor $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'Termina em um acorde maior.';

  @override
  String get progressionsPageEndsMinor => 'Termina em um acorde menor.';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'Os acordes duram $bars e $last compassos.';
  }

  @override
  String get progressionsPageMajorThree => 'O 3 é um acorde maior.';

  @override
  String get progressionsPageMinorThree => 'O 3 é um acorde menor.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'Nenhuma das suas músicas tem esta progressão de acordes';

  @override
  String get progressionSongsDeleted => 'Você excluiu esta progressão';

  @override
  String get progressionSongsNotYet => 'Nenhuma música ainda';

  @override
  String get ownProgressionNew => 'Nova progressão';

  @override
  String get ownProgressionEdit => 'Editar progressão';

  @override
  String get ownProgressionName => 'Nome';

  @override
  String get ownProgressionNameHint => 'Ex.: Loop de dia de chuva';

  @override
  String get ownProgressionLoop => 'O loop';

  @override
  String get ownProgressionLoopEmpty => 'Seu loop aparece aqui';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'Toque nos números para montar o loop. Um loop tem de $fewest a $most graus.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adicione mais $count graus.',
      one: 'Adicione mais $count grau.',
    );
    return '$_temp0 Um loop tem de $fewest a $most.';
  }

  @override
  String get ownProgressionRepeats => 'Graus repetidos contam só uma vez.';

  @override
  String ownProgressionKnown(String name) {
    return 'Este loop é conhecido: $name. O Suzu já o conhece, então as músicas com ele aparecem com esse nome.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'Estes são os acordes de “$name”, que o Suzu já conhece. As músicas aparecem com esse nome quando cada acorde também dura o mesmo que em “$name”.';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'Você já tem este loop: $name.';
  }

  @override
  String get ownProgressionNeedsName => 'Dê um nome para salvar.';

  @override
  String get ownProgressionCounting => 'Contando suas músicas com este loop…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count das suas músicas repetem este loop.',
      one: '$count das suas músicas repete este loop.',
      zero:
          'Nenhuma das suas músicas repete este loop ainda. O Suzu procura por ele em todas as músicas com acordes analisados.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady =>
      'O Suzu procura este loop em todas as músicas com acordes analisados.';

  @override
  String ownProgressionStep(int number) {
    return 'Grau $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'Grau $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'Remover o grau $number';
  }

  @override
  String get ownProgressionRemoveLast => 'Remover o último grau';

  @override
  String get ownProgressionSignChoice => 'Bemol ou sustenido';

  @override
  String get ownProgressionFlat => 'Bemol';

  @override
  String get ownProgressionNatural => 'Nem bemol nem sustenido';

  @override
  String get ownProgressionSharp => 'Sustenido';

  @override
  String get ownProgressionKindChoice => 'Maior ou menor';

  @override
  String get ownProgressionMajor => 'Maior';

  @override
  String get ownProgressionMinor => 'Menor';

  @override
  String get ownProgressionEither => 'Qualquer um';

  @override
  String get ownProgressionPickStep =>
      'Toque em um grau acima para torná-lo bemol, sustenido, maior ou menor.';

  @override
  String ownProgressionFull(int most) {
    return '$most graus é o máximo.';
  }

  @override
  String get ownProgressionExplain =>
      'Cada número é um grau de uma escala maior, como na lista. O Suzu também detecta o loop em um tom menor e a partir de qualquer acorde inicial.';

  @override
  String get ownProgressionSave => 'Salvar';

  @override
  String get ownProgressionSaveChanges => 'Salvar alterações';

  @override
  String get ownProgressionDelete => 'Excluir progressão';

  @override
  String ownProgressionSaved(String name) {
    return '“$name” salva';
  }

  @override
  String ownProgressionChanged(String name) {
    return 'Alterações em “$name” salvas';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'Não foi possível desfazer. Outra progressão se chama “$name” agora.';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'Não foi possível desfazer. “$name” tem agora os números antigos.';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '“$name” excluída';
  }

  @override
  String ownProgressionFailed(String name) {
    return 'Não foi possível salvar “$name”. Tente de novo.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return 'Não foi possível excluir “$name”. Tente de novo.';
  }

  @override
  String get ownProgressionDiscardTitle => 'Descartar suas alterações?';

  @override
  String get ownProgressionDiscardBody => 'A progressão ainda não foi salva.';

  @override
  String get ownProgressionDiscardChangesBody => 'Suas alterações ainda não foram salvas.';

  @override
  String get smartDiscardBody => 'A playlist inteligente ainda não foi salva.';

  @override
  String get ownProgressionKeepEditing => 'Continuar editando';

  @override
  String get ownProgressionDiscard => 'Descartar';

  @override
  String get mapKindOther => 'Outras músicas';

  @override
  String get mapKindContemporaryClassical => 'Clássica contemporânea';

  @override
  String get mapKindModernClassical => 'Clássica moderna';

  @override
  String get mapKindRomanticClassical => 'Clássica romântica';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'Metais e marchas';

  @override
  String get genreChildren => 'Música infantil';

  @override
  String get genreFolk => 'Folk, world e country';

  @override
  String get genreFunk => 'Funk e soul';

  @override
  String get genreHipHop => 'Hip hop';

  @override
  String get genreStage => 'Cinema, jogos e palco';

  @override
  String get genreBlues => 'Blues';

  @override
  String get genreClassical => 'Clássica';

  @override
  String get genreElectronic => 'Eletrônica';

  @override
  String get genreJazz => 'Jazz';

  @override
  String get genreLatin => 'Latina';

  @override
  String get genreNonMusic => 'Fala e sons';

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
  String get mapKindLineGenre => 'Todas as suas músicas deste tipo';

  @override
  String get mapKindLineGenreRest => 'Suas outras músicas deste tipo';

  @override
  String get mapKindLineOther => 'Músicas e sons sem estilo';

  @override
  String get mapListIntro =>
      'O mapa em palavras: cada tipo de música com suas músicas, do maior para o menor. As músicas de um tipo soam parecidas.';

  @override
  String get mapListIntroNoKinds => 'Nenhuma das suas músicas está no mapa ainda. O motivo:';

  @override
  String get mapListWalkLine => 'Escolha bairros em ordem; as músicas deles tocam uma após a outra';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return 'Tocar $kind';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mostrar todas as $countString músicas';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mostrar todas as $countString músicas, $kind';
  }

  @override
  String get mapListShowFewer => 'Mostrar menos';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'Mostrar menos, $kind';
  }

  @override
  String get mapListNotYet => 'Ainda não está no mapa';

  @override
  String get mapListNotYetLine => 'Elas entram assim que forem analisadas';

  @override
  String get mapListFailed => 'Não puderam ser analisadas';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'O Suzu não conseguiu ler como estas músicas soam, então elas não podem ir para o mapa. Elas continuam tocando em todos os outros lugares.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mixes longos não estão no mapa ($countString): as músicas de um mesmo arquivo soam diferentes demais para posicionar.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'Mapa musical · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'Seu passeio pelo mapa';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0 do seu passeio pelo mapa';
  }

  @override
  String get homeMapTitle => 'Mapa das suas músicas';

  @override
  String get homeMapLine => 'Sua música como uma pequena cidade. Toque em um bairro para ouvi-lo.';

  @override
  String get homeMapNotYetLine => 'Começa quando as músicas forem analisadas';

  @override
  String get mapTitle => 'Mapa musical';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString músicas',
      one: '$countString música',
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
    return 'Mapa de $songs. Para uma lista das mesmas músicas, use Ver como lista.';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. Visitar';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'paradas',
      one: 'parada',
    );
    return '$kind, $songs, $_temp0 $numbers do seu passeio. Visitar';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town Passeio por $songs, $count paradas.';
  }

  @override
  String get mapTapHint => 'Toque em um bairro para visitá-lo';

  @override
  String get mapWalkButton => 'Passear entre bairros';

  @override
  String get mapDrawHint => 'Desenhe de um bairro ao outro. Você pode voltar a um deles.';

  @override
  String get mapDrawScrollHint => 'Desenhe de um bairro ao outro. Role com dois dedos.';

  @override
  String get mapDrawChooseFromList => 'Escolher em uma lista';

  @override
  String get mapDrawTooFewStops => 'Passe por pelo menos dois bairros';

  @override
  String get mapWalkIntro =>
      'Toque nos bairros na ordem em que quer visitar. Você pode voltar a um deles depois.';

  @override
  String get mapWalkNoStops => 'Nenhuma parada ainda. Toque em um bairro abaixo.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paradas.',
      one: '$count parada. Adicione mais uma para começar.',
      zero: 'Adicione 2 paradas ou mais.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count paradas. É o máximo que um passeio pode ter.';
  }

  @override
  String get mapWalkStopsLabel => 'Paradas em ordem';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'Remover a parada $number, $kind';
  }

  @override
  String get mapWalkPlacesLabel => 'Bairros: toque para adicionar uma parada';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return 'Adicionar $kind, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return 'Adicionar $kind (já é a última parada)';
  }

  @override
  String get mapWalkCancel => 'Cancelar';

  @override
  String get mapWalkStart => 'Começar o passeio';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '$songs no seu passeio · $count paradas';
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
  String get mapWalkClear => 'Limpar o passeio';

  @override
  String get mapWalkSave => 'Salvar como playlist';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'Entram $songs do seu passeio, na mesma ordem.';
  }

  @override
  String mapWalkName(String from, String to) {
    return 'Passeio de $from a $to';
  }

  @override
  String mapWalkNameBack(String from) {
    return 'Passeio saindo de $from e voltando';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'Passeio limpo';

  @override
  String mapNewsTitle(String names) {
    return 'Novo na sua cidade: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first e $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second e $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second e mais $count';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você tem músicas suficientes destes estilos para bairros só deles.',
      one: 'Você tem músicas suficientes deste estilo para um bairro só dele.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'OK';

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

    return '$onMapString de $totalString músicas estão no mapa até agora.';
  }

  @override
  String get mapOthersJoin => 'As demais entram assim que forem analisadas.';

  @override
  String get mapAiOffTitle => 'O mapa precisa da análise de músicas';

  @override
  String get mapAiOffText =>
      'O Suzu posiciona cada música pelo jeito que soa. Para isso é preciso a Análise de músicas e sugestões, que está desativada.';

  @override
  String get mapAiOffButton => 'Ativar a análise de músicas';

  @override
  String get mapNoSongsTitle => 'Ainda não há músicas para o mapa';

  @override
  String get mapNoSongsText =>
      'Mixes longos e músicas que não puderam ser analisadas não estão no mapa. Ver como lista explica o motivo.';

  @override
  String get mapEmptyTitle => 'Seu mapa começa quando as músicas forem analisadas';

  @override
  String get mapEmptyText => 'As músicas aparecem no mapa assim que cada uma fica pronta.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. As músicas aparecem no mapa assim que cada uma fica pronta.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return 'Tocar $title, $artist';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'e mais $countString';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'E mais $countString: mostrar todas as músicas em lista';
  }

  @override
  String get mapBackToTown => 'Voltar à cidade inteira';

  @override
  String get mapBackInTown => 'De volta à cidade inteira';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, mais tocadas primeiro';
  }

  @override
  String get songFileMenu => 'Salvar como arquivo de música…';

  @override
  String get songFileTitle => 'Salvar como arquivo de música';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'Editada';

  @override
  String get songFileName => 'Nome do arquivo';

  @override
  String get songFileNameEmpty => 'Digite um nome de arquivo.';

  @override
  String songFileNameSign(String sign) {
    return '“$sign”';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs e $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return 'Tire $signs. Nomes de arquivo não podem ter / \\ : * ? \" < > |';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'Nomes de arquivo podem ter até $count caracteres.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return 'Já existe um arquivo chamado “$file” em “$folder”.';
  }

  @override
  String songFileUseName(String name) {
    return 'Usar “$name”';
  }

  @override
  String get songFileInsideNote => 'Como você ouve agora. A música original continua como está.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, alterado';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count efeitos',
      one: '$count efeito',
    );
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'velocidade $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'afinação $pitch';
  }

  @override
  String get songFileEqualizer => 'Incluir também seu equalizador';

  @override
  String get songFileEqualizerNote =>
      'Grava os ajustes do equalizador no som do novo arquivo. Sua música original continua igual.';

  @override
  String get songFileEqualizerOff => 'Seu equalizador está desativado, então não há o que incluir.';

  @override
  String songFileFolderLabel(String folder) {
    return 'Pasta: $folder. Escolher outra pasta';
  }

  @override
  String get songFileFolderInLibrary => 'Aparece na biblioteca com suas outras músicas';

  @override
  String get songFileFolderOutside =>
      'O Suzu não procura nesta pasta, então o arquivo não vai aparecer na biblioteca';

  @override
  String songFileSize(String size) {
    return 'Cerca de $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · $free livres';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, sem perdas';
  }

  @override
  String get songFileCancel => 'Cancelar';

  @override
  String get songFileSave => 'Salvar';

  @override
  String get songFileSavingTitle => 'Salvando o arquivo de música';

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
      'Você pode fechar isto ou sair do Suzu. O processo continua, e as notificações mostram o andamento.';

  @override
  String get songFileSavingNoteQuiet =>
      'Você pode fechar isto ou sair do Suzu. O processo continua.';

  @override
  String get songFileGoesOn => 'O salvamento continua. As notificações mostram o andamento.';

  @override
  String get songFileGoesOnQuiet => 'O salvamento continua.';

  @override
  String songFileStopped(String file) {
    return 'Salvamento de “$file” interrompido. Nada ficou para trás.';
  }

  @override
  String get songFileSavedTitle => 'Salvo';

  @override
  String songFileSavedName(String file) {
    return '“$file” foi salvo';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return 'Em $folder · $size. Já está na sua biblioteca, com suas outras músicas.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return 'Em $folder · $size. O Suzu não procura nessa pasta, então não está na sua biblioteca. Abra com o app Arquivos.';
  }

  @override
  String get songFileSavedEffectsNote =>
      'Seus efeitos continuam ativos. Ao tocar, eles são desativados, para você ouvir o arquivo como foi salvo.';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'Seus efeitos e o equalizador continuam ativos. Ao tocar, eles são desativados, para você ouvir o arquivo como foi salvo.';

  @override
  String get songFileSavedEqualizerNote =>
      'Seu equalizador continua ativo. Ao tocar, ele é desativado, para você ouvir o arquivo como foi salvo.';

  @override
  String get songFileDone => 'Concluir';

  @override
  String songFileSavedMessage(String file) {
    return '“$file” salvo';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '“$file” salvo em “$folder”';
  }

  @override
  String get songFileEffectsOff => 'Efeitos desativados, para você ouvir o arquivo como foi salvo';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'Efeitos e equalizador desativados, para você ouvir o arquivo como foi salvo';

  @override
  String get songFilePlayEqualizerOff =>
      'Equalizador desativado, para você ouvir o arquivo como foi salvo';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'Velocidade e afinação normais, para você ouvir o arquivo como foi salvo';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'Equalizador desativado, velocidade e afinação normais, para você ouvir o arquivo como foi salvo';

  @override
  String get songFileNoRoomTitle => 'Espaço insuficiente';

  @override
  String songFileNoRoom(String size, String free) {
    return 'O arquivo precisa de cerca de $size, e seu celular tem $free livres. Libere espaço e tente de novo.';
  }

  @override
  String get songFileFailedTitle => 'Não foi possível salvar o arquivo';

  @override
  String songFileFailed(String file, String title) {
    return 'Algo deu errado ao salvar “$file”. Nada ficou para trás, e “$title” está como antes.';
  }

  @override
  String songFileFailedMessage(String file) {
    return 'Não foi possível salvar “$file”';
  }

  @override
  String get songFileTryAgain => 'Tentar de novo';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => 'Escolher uma pasta';

  @override
  String get songFileChooseFolderNote => 'Neste celular, escolha uma pasta antes de salvar.';

  @override
  String get songFileOtherSave =>
      'Outra música está sendo salva. Você pode salvar esta quando terminar.';

  @override
  String songFileKindNotSupported(String type) {
    return 'Músicas $type não podem ser salvas como um novo arquivo.';
  }

  @override
  String get songFileSongNotSupported => 'Esta música não pode ser salva como um novo arquivo.';

  @override
  String get songFileNameHidden => 'Nomes de arquivo não podem começar com ponto.';

  @override
  String get songFileNameTooManyBytes => 'Este nome é longo demais para um arquivo. Encurte-o.';

  @override
  String get songFileNoRoomLeft =>
      'Não há espaço livre suficiente para o arquivo. Libere espaço e tente de novo.';

  @override
  String songFileFolderGone(String folder) {
    return 'O Suzu não consegue mais usar essa pasta, então nada foi salvo. Toque em Tentar de novo e salve em “$folder” ou escolha outra pasta.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return 'Não foi possível ler “$title”. Confira se o arquivo ainda está no celular.';
  }

  @override
  String songFileInterrupted(String file) {
    return 'O app fechou antes de salvar “$file”. Salve de novo.';
  }

  @override
  String get songFileTooLarge =>
      'O novo arquivo seria grande demais para este armazenamento. Escolha uma pasta em outro armazenamento.';

  @override
  String get songFileTooLongForM4a => 'Esta música é longa demais para salvar em M4A.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'Tem $size. Você o encontra na pasta que escolheu.';
  }

  @override
  String get songFileRowNote => 'Um novo arquivo com este som. A música continua como está.';

  @override
  String get songFileRowNothingSet => 'Defina primeiro um efeito, uma velocidade ou uma afinação.';

  @override
  String get songFileRowEffectsOff => 'Os efeitos estão desativados. Ative-os primeiro.';

  @override
  String songFileJobTitle(String file) {
    return 'Salvando “$file”';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · continua se você fechar isto';
  }

  @override
  String get songFileJobNote => 'Continua se você fechar isto';

  @override
  String get backupHoldsNotes => 'Anotações em músicas';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anotações',
      one: '$count anotação',
      zero: 'Nenhuma',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'Isto substitui suas playlists, favoritas, avaliações, anotações, correções de tags, configurações, sons próprios no EQ & FX e progressões de acordes próprias atuais.';

  @override
  String get backupResultsConfirmTitle => 'Adicionar os resultados do seu computador?';

  @override
  String get backupResultsPromiseTitle => 'Nada mais muda';

  @override
  String get backupResultsPromiseBody =>
      'O Suzu os adiciona às músicas que ainda não os têm. Suas playlists, favoritas, avaliações, anotações, correções de tags, configurações e arquivos de música ficam como estão.';

  @override
  String get backupResultsAddAction => 'Adicionar';

  @override
  String get backupResultsAdding => 'Adicionando…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount músicas',
      one: '$analysisCount música',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount músicas',
      one: '$chordsCount música',
    );
    return 'Análise adicionada a $_temp0 e acordes a $_temp1';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Análise adicionada a $_temp0';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Acordes adicionados a $_temp0';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'Nada a adicionar. Nenhuma música neste celular precisa desses resultados.';

  @override
  String get memoriesTitle => 'Lembranças';

  @override
  String get memoriesMonths =>
      'Meses, dos mais recentes aos mais antigos. Deslize para ver os anteriores';

  @override
  String get memoriesWeeks =>
      'Semanas, das mais recentes às mais antigas. Deslize para ver as anteriores';

  @override
  String get memoriesThisWeek => 'Esta semana';

  @override
  String get memoriesLastWeek => 'Semana passada';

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
      one: '$hours hora',
    );
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'Até agora · $time';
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
      other: 'Mais tocada · $count vezes',
      two: 'Mais tocada · duas vezes',
      one: 'Mais tocada · uma vez',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day: você ouviu $title $count vezes.',
      two: '$day: você ouviu $title duas vezes.',
      one: '$day: você ouviu $title uma vez.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas ouvidas pela primeira vez',
      one: '$count música ouvida pela primeira vez',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sua primeira semana com o Suzu: $count músicas ouvidas pela primeira vez',
      one: 'Sua primeira semana com o Suzu: $count música ouvida pela primeira vez',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seu primeiro mês com o Suzu: $count músicas ouvidas pela primeira vez',
      one: 'Seu primeiro mês com o Suzu: $count música ouvida pela primeira vez',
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
      'As músicas que você ouvia na época não estão mais neste celular.';

  @override
  String get memoriesYearAgo => 'Há um ano, neste dia';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você a tocou $count vezes nesse dia.',
      two: 'Você a tocou duas vezes nesse dia.',
      one: 'Você a tocou uma vez nesse dia.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'Suas lembranças começam aqui';

  @override
  String get memoriesEmptyText =>
      'Enquanto você ouve, o Suzu guarda cada mês para você: a música que você mais tocou, a que você repetiu sem parar e as músicas que ouviu pela primeira vez.';

  @override
  String get memoriesWeeksNote => 'Cada mês ganha sua própria página quando termina.';

  @override
  String get songNoteAdd => 'Adicionar anotação';

  @override
  String get songNoteChange => 'Alterar anotação';

  @override
  String get songNoteField => 'Sua anotação';

  @override
  String get songNoteHint => 'Onde você estava, com quem estava…';

  @override
  String get songNoteHelp =>
      'Só você vê. Ela aparece discretamente quando esta música tocar de novo.';

  @override
  String songNoteHelpWritten(String date) {
    return 'Escrita em $date. Alterar o texto mantém essa data.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'Escreva algumas palavras primeiro.';

  @override
  String get songNoteCancel => 'Cancelar';

  @override
  String get songNoteSave => 'Salvar';

  @override
  String get songNoteDelete => 'Excluir';

  @override
  String get songNoteSaved => 'Anotação salva';

  @override
  String get songNoteChanged => 'Anotação alterada';

  @override
  String get songNoteDeleted => 'Anotação excluída';

  @override
  String get songNoteAddHint => 'Algumas palavras sobre esta música. Só você vê.';

  @override
  String songNoteWithDate(String date) {
    return 'Sua anotação · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '“$words”';
  }

  @override
  String get songNoteCardChange => 'Alterar';

  @override
  String get songNoteDeleteLabel => 'Excluir anotação';

  @override
  String get yourNotesTitle => 'Suas anotações';

  @override
  String yourNotesPlay(String title, String words) {
    return 'Tocar $title. Sua anotação: $words';
  }

  @override
  String yourNotesChange(String title) {
    return 'Alterar a anotação de $title';
  }

  @override
  String get yourNotesAdd => 'Adicionar anotação à música tocando';

  @override
  String get yourNotesHint => 'Algumas palavras sobre onde você estava ou com quem. Só você vê.';

  @override
  String songNotePlaying(String words, String date) {
    return 'Sua anotação: $words. Escrita em $date. Alterar';
  }

  @override
  String get deskTitle => 'Suzu na sua mesa';

  @override
  String get deskClose => 'Fechar “Suzu na sua mesa”';

  @override
  String get deskNight => 'Noite: escuro e com pouca luz';

  @override
  String get deskChooseScene => 'Escolher uma cena';

  @override
  String deskSceneOf(int n, int count) {
    return 'Cena $n de $count';
  }

  @override
  String get deskSwipeHint => 'Deslize para o lado para ver outra cena';

  @override
  String get deskScenes => 'Cenas';

  @override
  String get deskDimAtNight => 'Escurecer à noite';

  @override
  String deskDimAtNightHint(String from, String to) {
    return 'Das $from às $to, a cena fica escura e com pouca luz.';
  }

  @override
  String get deskStaysOnNote =>
      'A tela fica ligada enquanto isto está aberto, então é melhor deixar no carregador.';

  @override
  String get deskSceneRecord => 'Toca-discos';

  @override
  String get deskSceneCassette => 'Toca-fitas';

  @override
  String get deskSceneRadio => 'Rádio antigo';

  @override
  String get deskSceneComputer => 'Computador, anos 90';

  @override
  String get deskSceneNeon => 'Noite neon';

  @override
  String get deskSceneCalm => 'Calma';

  @override
  String get deskPlaying => 'Tocando';

  @override
  String get deskPaused => 'Pausada';

  @override
  String get deskRadioOffOn => 'DESL. · LIG.';

  @override
  String get deskRadioTune => 'SINTONIA';

  @override
  String get deskStartStop => 'Iniciar · Parar';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes GB';
  }

  @override
  String get fullBackupSwitch => 'Incluir suas músicas';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '“Fazer backup agora” também salva todas as músicas da sua biblioteca, nas pastas delas. Cerca de $size. Os backups automáticos nunca incluem músicas.';
  }

  @override
  String get fullBackupMusicCopied =>
      'Suas músicas e os arquivos de letra delas (.lrc) são copiados para o backup. Os arquivos no seu celular continuam como estão. Ao restaurar, os arquivos de letra só voltam para Music e Download.';

  @override
  String get fullBackupRunningTitle => 'Fazendo backup das suas músicas';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$done de $total músicas · $percent%. Você pode fechar o app.';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return 'Backup com $_temp0 salvo em $folder/$fileName';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'faltam $count músicas',
      one: 'falta $count música',
    );
    return 'Backup salvo, mas $_temp0 nele';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'O Suzu não conseguiu ler estas músicas. Não as exclua do celular.',
      one: 'O Suzu não conseguiu ler esta música. Não a exclua do celular.',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'Espaço insuficiente';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'O backup precisa de $needed. $folder tem $free livres. Nada foi salvo.';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'O backup precisa de $needed. $folder tem menos espaço livre. Nada foi salvo.';
  }

  @override
  String get fullBackupCardLimitTitle => 'Este cartão SD não comporta um arquivo tão grande';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'O formato dele permite arquivos de até 4 GB; este backup precisa de $needed. Escolha uma pasta no celular.';
  }

  @override
  String get fullBackupFailedTitle => 'O backup com suas músicas falhou';

  @override
  String get fullBackupFailedBody => 'Seus backups anteriores e suas músicas estão bem.';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'O Suzu não consegue salvar em “$folder”. A pasta pode ter sido excluída, ou o cartão SD retirado. Suas músicas estão bem.';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'O Suzu não conseguiu ler nenhuma das suas músicas, então nada foi salvo. Se elas estão em um cartão SD, confira se ele está no celular.';

  @override
  String get fullBackupCutOffTitle => 'O backup com suas músicas foi interrompido';

  @override
  String get fullBackupCutOffBody => 'Faça-o de novo.';

  @override
  String get fullBackupCutOffSnack => 'O backup com suas músicas foi interrompido. Faça-o de novo.';

  @override
  String get fullBackupStoppedSnack => 'Backup parado. Nada foi salvo.';

  @override
  String get fullBackupNoSongsSnack =>
      'Ainda não há músicas para o backup. Sua biblioteca está vazia.';

  @override
  String get fullBackupShow => 'Mostrar';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · Com músicas';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '$count música',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count são adicionadas ao seu celular ($size).',
      one: '$count é adicionada ao seu celular ($size).',
      zero: 'Nenhuma música é adicionada ao seu celular.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count já estão aqui.',
      one: '$count já está aqui.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count têm outro arquivo no lugar. Esse arquivo fica, e a música fica de fora.',
      one: '$count tem outro arquivo no lugar. Esse arquivo fica, e a música fica de fora.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count vão para a pasta Music, porque o Android não deixa apps gravarem na pasta antiga delas.',
      one:
          '$count vai para a pasta Music, porque o Android não deixa apps gravarem na pasta antiga dela.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não podem ser restauradas: estão danificadas ou não são músicas.',
      one: '$count não pode ser restaurada: está danificada ou não é uma música.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Faltam mais $count músicas no backup: o Suzu não conseguiu lê-las quando o backup foi feito.',
      one:
          'Falta mais $count música no backup: o Suzu não conseguiu lê-la quando o backup foi feito.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'Uma parte deste backup está danificada, então a análise de músicas ou os acordes dele podem não voltar.';

  @override
  String get songRestoreWarningRest =>
      'Nenhum dos seus arquivos de música é alterado ou excluído. O app antes faz um backup de como tudo está agora, para você poder voltar.';

  @override
  String get songRestoreOldAndroidBody =>
      'Esta versão do Android não deixa o Suzu adicionar músicas. Primeiro descompacte o arquivo na sua pasta Music e depois restaure aqui.';

  @override
  String get songRestoreCloudTitle => 'Primeiro salve este arquivo no celular';

  @override
  String get songRestoreCloudBody =>
      'O Suzu não consegue ler um backup com músicas direto de um app de nuvem.';

  @override
  String get songRestoreAccessTitle => 'Primeiro o Suzu precisa de acesso às músicas';

  @override
  String get songRestoreAccessBody =>
      'Assim ele vê quais músicas deste backup já estão no seu celular.';

  @override
  String get songRestoreNoRoomTitle => 'Espaço insuficiente para as músicas';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'Elas precisam de $needed; seu celular tem $free livres.';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'Elas precisam de $needed; seu celular tem menos espaço livre.';
  }

  @override
  String get songRestoreWithoutSongs => 'Restaurar sem as músicas';

  @override
  String get songRestoreBusySnack =>
      'Um backup ou uma restauração ainda está em andamento. Tente de novo quando terminar.';

  @override
  String get songRestoreRunningTitle => 'Trazendo suas músicas de volta';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$done de $total';
  }

  @override
  String get songRestoreCheckingBody => 'O Suzu verifica quais músicas estão aqui.';

  @override
  String get songRestoreRunningNote => 'Você pode fechar isto ou sair do app. O Suzu continua.';

  @override
  String get songRestoreFinishingTitle => 'Restaurando suas playlists…';

  @override
  String get songRestoreFinishingNote => 'Pode levar um minuto. Deixe o Suzu aberto.';

  @override
  String get songRestoreStoppedSnack =>
      'Restauração parada. As músicas adicionadas até agora continuam no seu celular.';

  @override
  String get songRestoreStoppedNothingSnack => 'Restauração parada. Nada foi alterado.';

  @override
  String get songRestoreFileGoneTitle => 'O Suzu não consegue mais ler o backup';

  @override
  String get songRestoreFileGoneBody =>
      'Ele pode ter sido movido ou excluído, ou o cartão SD retirado.';

  @override
  String get songRestoreCutOffTitle => 'A restauração foi interrompida';

  @override
  String get songRestoreCutOffBody => 'O Android fechou o Suzu antes de todas as músicas voltarem.';

  @override
  String get songRestoreFailedTitle => 'O Suzu não conseguiu trazer de volta todas as músicas';

  @override
  String get songRestoreFailedBody => 'Algo deu errado durante a cópia das músicas.';

  @override
  String get songRestoreFilledUpBody => 'Seu celular agora está cheio. Primeiro libere espaço.';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas foram adicionadas e continuam no seu celular.',
      one: '$count música foi adicionada e continua no seu celular.',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'Suas playlists não foram alteradas';

  @override
  String get songRestoreAgainBody =>
      'Restaure este backup de novo para continuar. As músicas que já estão aqui são puladas.';

  @override
  String get songRestoreWaitTitle => 'Suas músicas voltaram. Restaurar as playlists também?';

  @override
  String songRestoreWaitFrom(String when) {
    return 'Do backup de $when';
  }

  @override
  String get songRestoreNotNow => 'Agora não';

  @override
  String get songRestoreNotNowNote =>
      'Com “Agora não”, você ainda pode abrir o backup de novo mais tarde.';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'O Suzu ainda não encontra $count das músicas restauradas',
      one: 'O Suzu ainda não encontra $count das músicas restauradas',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'Suas playlists não foram alteradas.';

  @override
  String get songRestoreMissingNote =>
      'O Android pode precisar de um pouco mais de tempo para listar músicas novas. Se você as excluiu, toque em “Restaurar mesmo assim”.';

  @override
  String get songRestoreAnyway => 'Restaurar mesmo assim';

  @override
  String get songRestoreNotFinishedTitle =>
      'Suas músicas voltaram. Suas playlists não foram alteradas';

  @override
  String get songRestoreNoAccessReason =>
      'O Suzu não tem permissão para ver suas músicas. Permita o acesso às músicas para continuar.';

  @override
  String get songRestoreScanReason => 'O Suzu não conseguiu verificar as músicas no celular.';

  @override
  String get songRestoreUnreadableReason =>
      'O Suzu não conseguiu ler as playlists que guardou. Se tentar de novo não resolver, abra o backup outra vez. As músicas que já estão aqui são puladas.';

  @override
  String get songRestoreNotSavedReason =>
      'O Suzu não conseguiu salvá-las. Seu celular pode estar cheio.';

  @override
  String get songRestoreStillThereNote =>
      'As playlists continuam prontas. O Suzu pergunta de novo quando você abrir Restaurar do backup.';

  @override
  String get songRestoreLater => 'Depois';

  @override
  String songRestoreDoneFrom(String when) {
    return 'De $when';
  }

  @override
  String get songRestoreSongsRow => 'Músicas';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return '$count adicionadas, $here já estavam aqui';
  }

  @override
  String get songRestoreFilesNotChanged => 'Nenhum dos seus arquivos de música foi alterado.';

  @override
  String get songRestoreLeftOutHeader => 'Ficaram de fora';

  @override
  String get songRestoreReasonDamaged => 'Está danificada no backup';

  @override
  String get songRestoreReasonNeverInBackup =>
      'O Suzu não conseguiu lê-la quando o backup foi feito';

  @override
  String get songRestoreReasonNoSong => 'Não é uma música';

  @override
  String get songRestoreReasonNotSupported => 'Esta versão do Suzu não consegue restaurá-la';

  @override
  String get songRestoreReasonInTheWay => 'Há outro arquivo no lugar dela';

  @override
  String get songRestoreReasonWriteFailed => 'O Android não a salvou';

  @override
  String get songRestoreReasonNotFound => 'O Suzu não conseguiu encontrá-la no celular';

  @override
  String get songRestoreFoldersHeader => 'Pastas ativadas';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Há músicas restauradas nestas pastas, então o Suzu agora mostra as músicas delas.',
      one: 'Há músicas restauradas nesta pasta, então o Suzu agora mostra as músicas dela.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff =>
      'Você tinha desativado esta pasta. Ela está ativada de novo.';

  @override
  String get songRestoreMovedHeader => 'Agora na pasta Music';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'O Android não deixa apps gravarem na pasta antiga destas músicas.',
      one: 'O Android não deixa apps gravarem na pasta antiga desta música.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count músicas estão no seu celular, mas não na sua biblioteca: o Android não considera a pasta delas como música (por exemplo, Ringtones).',
      one:
          '$count música está no seu celular, mas não na sua biblioteca: o Android não considera a pasta dela como música (por exemplo, Ringtones).',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count músicas estão em pastas que você desativou, então não estão na sua biblioteca. Você pode mudar isso em Configurações › Pastas de música.',
      one:
          '$count música está em uma pasta que você desativou, então não está na sua biblioteca. Você pode mudar isso em Configurações › Pastas de música.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack =>
      'Tudo voltou a como estava. As músicas adicionadas continuam no seu celular.';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'Os mesmos acordes se repetem, mas nem todos cabem no tom da música, $key. O tom pode estar errado, então os números podem não estar certos.';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return 'Também $numbers';
  }

  @override
  String get playbackKeepQueue => 'Manter a fila';

  @override
  String get playbackKeepQueueSubtitle =>
      'Ao fechar o Suzu ou reiniciar o celular, sua música e a fila continuam lá na próxima vez, pausadas.';

  @override
  String get speedPitchPitchDown => 'Baixar a afinação';

  @override
  String get speedPitchPitchUp => 'Subir a afinação';

  @override
  String get chordProgressionOnlyThisSongs =>
      'O loop próprio desta música. Não está na lista de progressões de acordes.';

  @override
  String get progressionsPageAllGenres => 'Todos';

  @override
  String get progressionsPageGenres => 'Gêneros';
}
