import 'dart:io';

void main() async {
  final client = HttpClient();
  client.userAgent = 'Mozilla/5.0';

  // Probar varios repositorios conocidos de lotería en GitHub
  final urlsToTest = [
    'https://raw.githubusercontent.com/Bwaim/Loteria-Mexicana/master/app/src/main/res/drawable/carta_1.png',
    'https://raw.githubusercontent.com/Bwaim/Loteria-Mexicana/main/app/src/main/res/drawable/carta_1.png',
    'https://raw.githubusercontent.com/fernandops98/loteria-mexicana/master/src/assets/cards/1.png',
    'https://raw.githubusercontent.com/fernandops98/loteria-mexicana/main/src/assets/cards/1.png',
    'https://raw.githubusercontent.com/jorgechavez7/loteria-mexicana/master/assets/images/1.jpg',
    'https://raw.githubusercontent.com/jorgechavez7/loteria-mexicana/main/assets/images/1.jpg',
    'https://raw.githubusercontent.com/mario-cruz/loteria/master/images/1.png',
    'https://raw.githubusercontent.com/mario-cruz/loteria/main/images/1.png',
    'https://raw.githubusercontent.com/felixicaza/loteria-mexicana/master/img/1.png',
    'https://raw.githubusercontent.com/felixicaza/loteria-mexicana/main/img/1.png',
    'https://raw.githubusercontent.com/charlie-daniels/loteria/master/src/assets/img/1.jpg',
    'https://raw.githubusercontent.com/charlie-daniels/loteria/main/src/assets/img/1.jpg',
  ];

  for (final url in urlsToTest) {
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      print('$url -> Status: ${res.statusCode}');
      if (res.statusCode == 200) {
        print('¡ENCONTRADO REPOSITORIO ACTIVO! $url');
        break;
      }
    } catch (e) {
      print('$url -> Error: $e');
    }
  }
}
