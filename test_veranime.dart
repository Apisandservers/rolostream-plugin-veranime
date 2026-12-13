import 'lib/veranime_plugin.dart';

void main() async {
  print('--- PROBANDO VERANIME ---');
  final plugin = VeranimePlugin();

  // 1. Búsqueda
  print('\n[1] Buscando "naruto"...');
  final results = await plugin.search('naruto');
  print('✅ Resultados: ${results.length}');
  if (results.isNotEmpty) {
    print(' - Primer resultado: ${results.first.nombre}');
    print(' - Imagen: ${results.first.imagen}');
  }

  // 2. Detalle
  print('\n[2] Detalle de "marvel-zombis"...');
  try {
    final anime = await plugin.getAnime('marvel-zombis');
    print('✅ Título: ${anime.titulo}');
    print('✅ Episodios: ${anime.episodios.length}');
    for (final ep in anime.episodios) {
      print(' - [${ep.numero}] ${ep.titulo} -> ${ep.url}');
    }
  } catch (e) {
    print('❌ Error en detalle: $e');
  }

  // 3. Servidores
  print('\n[3] Servidores del episodio 1...');
  try {
    final servers = await plugin.getServers('marvel-zombis', 1);
    print('✅ Servidores: ${servers.length}');
    for (final s in servers) {
      print(' - ${s.nombre}: ${s.url}');
    }
  } catch (e) {
    print('❌ Error en servidores: $e');
  }

  // 4. Emisión
  print('\n[4] Animes en emisión...');
  try {
    final airing = await plugin.getAiringAnimes();
    print('✅ En emisión: ${airing.length}');
    if (airing.isNotEmpty) {
      print(' - Primer anime: ${airing.first.titulo}');
      print(' - Imagen: ${airing.first.imagen}');
    }
  } catch (e) {
    print('❌ Error en emisión: $e');
  }

  // 5. Episodios recientes
  print('\n[5] Episodios recientes...');
  try {
    final recent = await plugin.getLatestEpisodes();
    print('✅ Episodios recientes: ${recent.length}');
    if (recent.isNotEmpty) {
      print(' - Primer episodio: ${recent.first.titulo}');
      print(' - Imagen: ${recent.first.imagen}');
    }
  } catch (e) {
    print('❌ Error en recientes: $e');
  }

  // 6. Series recientes
  print('\n[6] Series recientes...');
  try {
    final series = await plugin.getRecentSeries();
    print('✅ Series recientes: ${series.length}');
    if (series.isNotEmpty) {
      print(' - Primera serie: ${series.first.titulo}');
    }
  } catch (e) {
    print('❌ Error en series: $e');
  }

  // 7. Filtros (Acción)
  print('\n[7] Filtro por género "accion"...');
  try {
    final filtered = await plugin.getAnimesByFilter(genero: 'accion');
    print('✅ Animes de Acción: ${filtered.length}');
    if (filtered.isNotEmpty) {
      print(' - Primer anime: ${filtered.first.titulo}');
      print(' - Imagen: ${filtered.first.imagen}');
    }
  } catch (e) {
    print('❌ Error en filtros: $e');
  }

  print('\n--- PRUEBAS TERMINADAS ---');
}