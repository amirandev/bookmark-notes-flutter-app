import 'dart:convert';
import 'package:http/http.dart' as http;

class WebsiteMetadata {
  final String title;
  final String? imageUrl;
  final String? faviconUrl;

  WebsiteMetadata({
    required this.title,
    this.imageUrl,
    this.faviconUrl,
  });
}

class MetadataService {
  Future<WebsiteMetadata?> fetchMetadata(String url) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null || !uri.hasScheme) {
        return WebsiteMetadata(title: '');
      }

      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
      );

      if (response.statusCode != 200) {
        return WebsiteMetadata(
          title: _extractDomain(url),
          faviconUrl: _buildFaviconUrl(uri),
        );
      }

      final body = utf8.decode(response.bodyBytes);
      final title = _extractTitle(body) ?? _extractDomain(url);
      final imageUrl = _extractOgImage(body);
      final faviconUrl = _extractFavicon(body, uri) ?? _buildFaviconUrl(uri);

      return WebsiteMetadata(
        title: title,
        imageUrl: imageUrl,
        faviconUrl: faviconUrl,
      );
    } catch (e) {
      return WebsiteMetadata(
        title: _extractDomain(url),
        faviconUrl: null,
      );
    }
  }

  String? _extractTitle(String html) {
    final ogMatch = RegExp(
      r'''<meta\s+property="og:title"\s+content="([^"]+)"''',
      caseSensitive: false,
    ).firstMatch(html);
    if (ogMatch != null) return _decodeHtml(ogMatch.group(1)!);

    final ogMatch2 = RegExp(
      r"<meta\s+property='og:title'\s+content='([^']+)'",
      caseSensitive: false,
    ).firstMatch(html);
    if (ogMatch2 != null) return _decodeHtml(ogMatch2.group(1)!);

    final titleMatch = RegExp(
      r'<title>([^<]+)</title>',
      caseSensitive: false,
    ).firstMatch(html);
    if (titleMatch != null) return _decodeHtml(titleMatch.group(1)!.trim());

    return null;
  }

  String? _extractOgImage(String html) {
    final match = RegExp(
      r'''<meta\s+property="og:image"\s+content="([^"]+)"''',
      caseSensitive: false,
    ).firstMatch(html);
    if (match != null) return match.group(1);

    final match2 = RegExp(
      r"<meta\s+property='og:image'\s+content='([^']+)'",
      caseSensitive: false,
    ).firstMatch(html);
    if (match2 != null) return match2.group(1);

    final match3 = RegExp(
      r'''<meta\s+content="([^"]+)"\s+property="og:image"''',
      caseSensitive: false,
    ).firstMatch(html);
    return match3?.group(1);
  }

  String? _extractFavicon(String html, Uri pageUri) {
    final match = RegExp(
      r'''<link\s+rel="(?:shortcut )?icon"\s+href="([^"]+)"''',
      caseSensitive: false,
    ).firstMatch(html);
    if (match != null) {
      return _resolveUrl(match.group(1)!, pageUri);
    }

    final match2 = RegExp(
      r"<link\s+rel='(?:shortcut )?icon'\s+href='([^']+)'",
      caseSensitive: false,
    ).firstMatch(html);
    if (match2 != null) {
      return _resolveUrl(match2.group(1)!, pageUri);
    }

    return null;
  }

  String _resolveUrl(String href, Uri pageUri) {
    final uri = Uri.tryParse(href);
    if (uri == null) return href;
    if (uri.hasScheme) return href;
    final prefix = pageUri.host;
    return '${pageUri.scheme}://$prefix${href.startsWith('/') ? '' : '/'}$href';
  }

  String _buildFaviconUrl(Uri uri) {
    return '${uri.scheme}://${uri.host}/favicon.ico';
  }

  String _extractDomain(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.host.replaceFirst('www.', '');
    }
    return url;
  }

  String _decodeHtml(String text) {
    return text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ');
  }
}
