import 'package:rolostream_core/rolostream_core.dart' as core;
import 'veranime_plugin.dart' as raw;

class VeranimeSource implements core.SourcePlugin {
  VeranimeSource([raw.VeranimePlugin? plugin]) : _plugin = plugin ?? raw.VeranimePlugin();

  final raw.VeranimePlugin _plugin;

  @override
  String get id => 'veranime';
  @override
  String get name => 'VerAnime';
  @override
  String? get iconAsset => null;

  @override
  core.FilterOptions get filterOptions => const core.FilterOptions(
    generos: [
      core.FilterOption('accion', 'Acción'),
      core.FilterOption('artes-marciales', 'Artes Marciales'),
      core.FilterOption('aventura', 'Aventura'),
      core.FilterOption('comedia', 'Comedia'),
      core.FilterOption('drama', 'Drama'),
      core.FilterOption('escolares', 'Escolares'),
      core.FilterOption('fantasia', 'Fantasía'),
      core.FilterOption('isekai', 'Isekai'),
      core.FilterOption('mecha', 'Mecha'),
      core.FilterOption('misterio', 'Misterio'),
      core.FilterOption('romance', 'Romance'),
      core.FilterOption('seinen', 'Seinen'),
      core.FilterOption('shounen', 'Shounen'),
      core.FilterOption('sobrenatural', 'Sobrenatural'),
      core.FilterOption('terror', 'Terror'),
    ],
  );

  @override
  String slugFromUrl(String url) => Uri.tryParse(url)?.pathSegments.where((s) => s.isNotEmpty).first ?? url;

  @override
  ({String slug, int numero})? parseEpisodeUrl(String url) {
    final match = RegExp(r'/([^/]+)/capitulo-(\d+)').firstMatch(url);
    if (match != null) {
      return (slug: match.group(1)!, numero: int.parse(match.group(2)!));
    }
    return null;
  }

  @override
  Future<List<core.AnimeResult>> search(String query) async => [
        for (final a in await _plugin.search(query))
          core.AnimeResult(nombre: a.nombre, url: a.url, imagen: a.imagen),
      ];

  @override
  Future<core.AnimeDetail> getAnime(String slug) async {
    final d = await _plugin.getAnime(slug);
    return core.AnimeDetail(
      titulo: d.titulo, sinopsis: d.sinopsis, imagen: d.imagen, estado: d.estado, generos: d.generos,
      episodios: [for (final e in d.episodios) core.Episode(numero: e.numero, url: e.url, titulo: e.titulo)],
    );
  }

  @override
  Future<List<core.VideoServer>> getServers(String slug, int numero) async => [
        for (final s in await _plugin.getServers(slug, numero))
          core.VideoServer(nombre: s.nombre, url: s.url),
      ];

  @override
  Future<List<core.RecentEpisode>> getLatestEpisodes() async => [
        for (final e in await _plugin.getLatestEpisodes())
          core.RecentEpisode(titulo: e.titulo, url: e.url, imagen: e.imagen, fecha: e.fecha),
      ];

  @override
  Future<List<core.RecentSerie>> getRecentSeries() async => [
        for (final s in await _plugin.getRecentSeries())
          core.RecentSerie(titulo: s.titulo, url: s.url, imagen: s.imagen),
      ];

  @override
  Future<List<core.AiringAnime>> getAiringAnimes({int page = 1}) async => [
        for (final a in await _plugin.getAiringAnimes(page: page))
          core.AiringAnime(titulo: a.titulo, url: a.url, imagen: a.imagen, tipo: a.tipo, anio: a.anio),
      ];

  @override
  Future<List<core.FilterAnime>> getAnimesByFilter({
    String genero = 'false', String fecha = 'false', String letra = 'false', String categoria = 'false', int page = 1,
  }) async =>
      [
        for (final a in await _plugin.getAnimesByFilter(genero: genero, fecha: fecha, letra: letra, categoria: categoria, page: page))
          core.FilterAnime(titulo: a.titulo, url: a.url, imagen: a.imagen, tipo: a.tipo, anio: a.anio),
      ];
}