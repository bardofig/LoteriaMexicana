import 'dart:io';
import 'dart:convert';

void main() async {
  final client = HttpClient();
  client.userAgent = 'DartLoteriaApp';

  final repos = [
    'https://api.github.com/repos/AvastrOficial/Loteria-Mexicana-oline/contents',
    'https://api.github.com/repos/javmarr/loteria/contents/assets',
    'https://api.github.com/repos/javmarr/loteria/contents/public',
    'https://api.github.com/repos/javmarr/loteria/contents',
  ];

  for (final repo in repos) {
    try {
      print('Probando $repo ...');
      final req = await client.getUrl(Uri.parse(repo));
      final res = await req.close();
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final list = jsonDecode(body) as List;
        print('Exito en $repo:');
        for (final item in list) {
          print(' - ${item['name']} (${item['type']})');
        }
      } else {
        print('$repo -> Status: ${res.statusCode}');
      }
    } catch (e) {
      print('Error: $e');
    }
  }
}
