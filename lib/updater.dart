import 'dart:convert';
import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Repositório onde o GitHub Actions publica cada versão nova.
const updateRepo = 'pscamargo/remember';

/// Uma versão publicada no GitHub mais nova do que a instalada.
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.build,
    required this.apkUrl,
    required this.notes,
  });

  final String version;
  final int build;
  final String apkUrl;
  final String notes;

  /// Abre o APK no navegador: ele descarrega e o Android pede para instalar.
  Future<bool> download() =>
      launchUrl(Uri.parse(apkUrl), mode: LaunchMode.externalApplication);
}

/// Extrai o número da build de uma tag como "v2.0.0-b1005".
int? buildFromTag(String tag) {
  final m = RegExp(r'-b(\d+)$').firstMatch(tag);
  return m == null ? null : int.parse(m.group(1)!);
}

/// Lê a resposta de "releases/latest" e devolve a atualização se for mais
/// nova do que [installedBuild].
AppUpdate? parseLatestRelease(Map<String, dynamic> j, int installedBuild) {
  final tag = j['tag_name'] as String? ?? '';
  final build = buildFromTag(tag);
  if (build == null || build <= installedBuild) return null;
  final assets = (j['assets'] as List? ?? const [])
      .cast<Map<String, dynamic>>();
  final apk = assets
      .where((a) => (a['name'] as String? ?? '').endsWith('.apk'))
      .firstOrNull;
  if (apk == null) return null;
  return AppUpdate(
    version: tag
        .replaceFirst(RegExp(r'^v'), '')
        .replaceFirst(RegExp(r'-b\d+$'), ''),
    build: build,
    apkUrl: apk['browser_download_url'] as String,
    notes: (j['body'] as String? ?? '').trim(),
  );
}

/// Pergunta ao GitHub qual é a última versão. Devolve null se não há nada
/// mais novo ou se não deu para verificar (sem internet, etc.).
Future<AppUpdate?> checkForUpdate() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final info = await PackageInfo.fromPlatform();
    final installed = int.tryParse(info.buildNumber) ?? 0;
    final req = await client.getUrl(
      Uri.parse('https://api.github.com/repos/$updateRepo/releases/latest'),
    );
    req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    final res = await req.close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    final body = await res.transform(utf8.decoder).join();
    return parseLatestRelease(
      jsonDecode(body) as Map<String, dynamic>,
      installed,
    );
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}
