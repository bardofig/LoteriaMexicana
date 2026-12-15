import 'dart:io';
import 'dart:convert';

void main() async {
  final client = HttpClient();
  client.userAgent = 'DartLoteriaApp';

  final targetDir = Directory('assets/images');
  if (!targetDir.existsSync()) {
    targetDir.createSync(recursive: true);
  }

  print('Consultando lista de imagenes...');
  final req = await client.getUrl(Uri.parse('https://api.github.com/repos/AvastrOficial/Loteria-Mexicana-oline/contents/Imagenes'));
  final res = await req.close();
  if (res.statusCode == 200) {
    final body = await res.transform(utf8.decoder).join();
    final list = jsonDecode(body) as List;
    print('Encontradas ${list.length} imagenes. Descargando a assets/images/ ...');

    for (final item in list) {
      final name = item['name'] as String;
      final downloadUrl = item['download_url'] as String?;
      if (downloadUrl != null && (name.endsWith('.png') || name.endsWith('.jpg') || name.endsWith('.jpeg'))) {
        final imgReq = await client.getUrl(Uri.parse(downloadUrl));
        final imgRes = await imgReq.close();
        if (imgRes.statusCode == 200) {
          final file = File('assets/images/$name');
          final sink = file.openWrite();
          await imgRes.pipe(sink);
          print('Descargado: $name');
        }
      }
    }
    print('Descarga completa.');
  } else {
    print('Error consultando repo: ${res.statusCode}');
  }
}
