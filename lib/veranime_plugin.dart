import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html_parser;

// ============================================================
// MODELOS
// ============================================================
class AnimeResult {
  final String nombre, url, imagen;
  AnimeResult({required this.nombre, required this.url, required this.imagen});
}

class Episode {
  final int numero;
  final String url, titulo;
  Episode({required this.numero, required this.url, required this.titulo});
}

class AnimeDetail {
  final String titulo, sinopsis, imagen, estado;
  final List<String> generos;
  final List<Episode> episodios;
  AnimeDetail({
    required this.titulo, required this.sinopsis, required this.imagen,
    required this.estado, required this.generos, required this.episodios,
  });
}

class VideoServer {
  final String nombre, url;
  VideoServer({required this.nombre, required this.url});
}

class RecentEpisode {
  final String titulo, url, imagen, fecha;
  RecentEpisode({required this.titulo, required this.url, required this.imagen, required this.fecha});
}

class RecentSerie {
  final String titulo, url, imagen;
  RecentSerie({required this.titulo, required this.url, required this.imagen});
}

class AiringAnime {
  final String titulo, url, imagen, tipo, anio;
  AiringAnime({required this.titulo, required this.url, required this.imagen, required this.tipo, required this.anio});
}

class FilterAnime {
  final String titulo, url, imagen, tipo, anio;
  FilterAnime({required this.titulo, required this.url, required this.imagen, required this.tipo, required this.anio});
}

// ============================================================
// PLUGIN
// ============================================================
class VeranimePlugin {
  static const String _baseUrl = 'https://verani.me';
  static const String _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  late final Dio _dio;

  VeranimePlugin() {
    _dio = Dio(BaseOptions(
      headers: {
        'User-Agent': _userAgent,
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      },
      followRedirects: true,
      validateStatus: (s) => s != null && s < 500,
    ));
  }

  // 1. BÚSQUEDA
  Future<List<AnimeResult>> search(String query) async {
    if (query.trim().isEmpty) return [];
    try {
      final uri = Uri.parse('$_baseUrl/wp-json/wp/v2/search')
          .replace(queryParameters: {'search': query, 'per_page': '20'});
      final res = await _dio.get<String>(uri.toString(), options: Options(responseType: ResponseType.plain));
      final List<dynamic> data = jsonDecode(res.data ?? '[]');
      
      final futures = data.map((item) async {
        final title = item['title'] ?? '';
        final url = item['url'] ?? '';
        final id = item['id'];
        final subtype = item['subtype'] ?? 'posts';
        String img = '';
        try {
          final detailRes = await _dio.get<String>('$_baseUrl/wp-json/wp/v2/$subtype/$id', options: Options(responseType: ResponseType.plain));
          final detail = jsonDecode(detailRes.data ?? '{}');
          
          final ogImage = detail['yoast_head_json']?['og_image'];
          if (ogImage != null && ogImage is List && ogImage.isNotEmpty) {
            img = ogImage[0]['url'] ?? '';
          }
          if (img.isEmpty) {
            final mediaId = detail['featured_media'] ?? 0;
            if (mediaId > 0) {
              final mediaRes = await _dio.get<String>('$_baseUrl/wp-json/wp/v2/media/$mediaId', options: Options(responseType: ResponseType.plain));
              final media = jsonDecode(mediaRes.data ?? '{}');
              img = media['source_url'] ?? '';
            }
          }
          if (img.isEmpty && url.isNotEmpty) {
            final htmlRes = await _dio.get<String>(url, options: Options(responseType: ResponseType.plain));
            final doc = html_parser.parse(htmlRes.data ?? '');
            img = doc.querySelector('meta[property="og:image"]')?.attributes['content'] ?? '';
          }
        } catch (_) {}
        return AnimeResult(nombre: title, url: url, imagen: img);
      }).toList();
      final results = await Future.wait(futures);
      return results.where((r) => r.nombre.isNotEmpty && r.url.isNotEmpty).toList();
    } catch (_) {
      return [];
    }
  }

  // 2. DETALLE
  Future<AnimeDetail> getAnime(String slug) async {
    final url = slug.startsWith('http') ? slug : '$_baseUrl/$slug';
    final res = await _dio.get<String>(url, options: Options(responseType: ResponseType.plain));
    final doc = html_parser.parse(res.data ?? '');
    final title = doc.querySelector('meta[property="og:title"]')?.attributes['content']?.replaceAll(' - VerAnime', '') ?? '';
    final synopsis = doc.querySelector('meta[property="og:description"]')?.attributes['content'] ?? '';
    final image = doc.querySelector('meta[property="og:image"]')?.attributes['content'] ?? '';

    final episodes = <Episode>[];
    final seenUrls = <String>{};
    final epLinks = doc.querySelectorAll('#capitulos a, .episode-list a, .capitulos a, a[href*="capitulo"]');
    int counter = 1;
    for (final ep in epLinks) {
      final epUrl = ep.attributes['href'] ?? '';
      final epTitle = ep.text.trim();
      
      if (epUrl.isNotEmpty && 
          epUrl.contains('capitulo-') && 
          !epUrl.contains('proximos-capitulos') &&
          !seenUrls.contains(epUrl)) {
        
        seenUrls.add(epUrl);
        
        final numMatch = RegExp(r'(\d+)').firstMatch(epTitle);
        final num = numMatch != null ? int.tryParse(numMatch.group(1)!) ?? counter : counter;
        
        String tituloLimpio = epTitle;
        if (tituloLimpio == 'Ver Ahora' || tituloLimpio.contains('LAT')) {
          tituloLimpio = 'Episodio $num';
        }
        
        episodes.add(Episode(numero: num, url: epUrl, titulo: tituloLimpio));
        counter++;
      }
    }
    episodes.sort((a, b) => a.numero.compareTo(b.numero));

    return AnimeDetail(
      titulo: title, sinopsis: synopsis, imagen: image, estado: 'En emisión', generos: [], episodios: episodes,
    );
  }

  // 3. SERVIDORES (Con nombres de host para que el proxy los reconozca)
  Future<List<VideoServer>> getServers(String slug, int numero) async {
    String epUrl = slug;
    if (!slug.startsWith('http')) {
      final animeRes = await _dio.get<String>('$_baseUrl/$slug', options: Options(responseType: ResponseType.plain));
      final animeDoc = html_parser.parse(animeRes.data ?? '');
      final links = animeDoc.querySelectorAll('#capitulos a, .episode-list a, .capitulos a, a[href*="capitulo"]');
      for (final link in links) {
        final href = link.attributes['href'] ?? '';
        final text = link.text.toLowerCase();
        if (href.contains('capitulo-$numero') || text.contains('capítulo $numero') || text.contains('capitulo $numero')) {
          epUrl = href;
          break;
        }
      }
      if (!epUrl.startsWith('http')) epUrl = '$_baseUrl/$slug/episodio-$numero';
    }

    final res = await _dio.get<String>(epUrl, options: Options(responseType: ResponseType.plain));
    final doc = html_parser.parse(res.data ?? '');
    final servers = <VideoServer>[];
    int index = 1;
    final iframes = doc.querySelectorAll('iframe');
    
    for (final iframe in iframes) {
      final src = iframe.attributes['data-src'] ?? iframe.attributes['src'] ?? '';
      if (src.isNotEmpty) {
        String hostName = 'Servidor $index';
        try {
          final uri = Uri.parse(src);
          final domain = uri.host.replaceAll('www.', '');
          
          if (domain.contains('doodstream')) hostName = 'doodstream';
          else if (domain.contains('voe')) hostName = 'voe';
          else if (domain.contains('mxdrop')) hostName = 'mixdrop';
          else if (domain.contains('bysekoze')) hostName = 'byse';
          else if (domain.contains('vidara')) hostName = 'vidara';
          else hostName = domain;
        } catch (_) {}
        
        servers.add(VideoServer(nombre: hostName, url: src));
        index++;
      }
    }
    return servers;
  }

  // 4. RECIENTES
  Future<List<RecentEpisode>> getLatestEpisodes() async {
    final res = await _dio.get<String>('$_baseUrl', options: Options(responseType: ResponseType.plain));
    final doc = html_parser.parse(res.data ?? '');
    final out = <RecentEpisode>[];
    for (final card in doc.querySelectorAll('div.content-card.anime-card')) {
      final link = card.querySelector('a.card-link');
      if (link == null) continue;
      final url = link.attributes['href'] ?? '';
      final title = card.querySelector('span.card-title')?.text.trim() ?? '';
      final img = card.querySelector('img.card-img')?.attributes['src'] ?? '';
      if (title.isNotEmpty && url.isNotEmpty) {
        out.add(RecentEpisode(titulo: title, url: url, imagen: img, fecha: 'Reciente'));
      }
    }
    return out;
  }

  Future<List<RecentSerie>> getRecentSeries() async {
    final res = await getLatestEpisodes();
    return res.map((e) => RecentSerie(titulo: e.titulo, url: e.url, imagen: e.imagen)).toList();
  }

  // 5. EMISIÓN
  Future<List<AiringAnime>> getAiringAnimes({int page = 1}) async {
    try {
      final uri = Uri.parse('$_baseUrl/animes/').replace(queryParameters: {'estado': 'en-emision', if (page > 1) 'page': page.toString()});
      final res = await _dio.get<String>(uri.toString(), options: Options(responseType: ResponseType.plain));
      final doc = html_parser.parse(res.data ?? '');
      final out = <AiringAnime>[];
      for (final card in doc.querySelectorAll('div.content-card.anime-card')) {
        final link = card.querySelector('a.card-link');
        if (link == null) continue;
        final url = link.attributes['href'] ?? '';
        final title = card.querySelector('h3.card-title')?.text.trim() ?? '';
        final img = card.querySelector('img.card-img')?.attributes['src'] ?? '';
        if (title.isNotEmpty && url.isNotEmpty) {
          out.add(AiringAnime(titulo: title, url: url, imagen: img, tipo: 'En emisión', anio: ''));
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  // 6. FILTROS
  Future<List<FilterAnime>> getAnimesByFilter({
    String genero = 'false', String fecha = 'false', String letra = 'false', String categoria = 'false', int page = 1,
  }) async {
    try {
      String base = '$_baseUrl/animes/';
      if (genero != 'false') base += '$genero/';
      
      final uri = Uri.parse(base).replace(queryParameters: {
        if (fecha != 'false') 'ano': fecha,
        if (letra != 'false') 'letra': letra,
        if (categoria != 'false') 'categoria': categoria,
        if (page > 1) 'page': page.toString(),
      });
      
      final res = await _dio.get<String>(uri.toString(), options: Options(responseType: ResponseType.plain));
      final doc = html_parser.parse(res.data ?? '');
      final out = <FilterAnime>[];
      for (final card in doc.querySelectorAll('div.content-card.anime-card')) {
        final link = card.querySelector('a.card-link');
        if (link == null) continue;
        final url = link.attributes['href'] ?? '';
        final title = card.querySelector('h3.card-title')?.text.trim() ?? '';
        final img = card.querySelector('img.card-img')?.attributes['src'] ?? '';
        if (title.isNotEmpty && url.isNotEmpty) {
          out.add(FilterAnime(titulo: title, url: url, imagen: img, tipo: '', anio: ''));
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }
}