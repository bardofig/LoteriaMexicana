import 'dart:io';

void main() {
  final file = File('lib/core/cartas_catalogo.dart');
  var content = file.readAsStringSync();
  content = content.replaceAllMapped(
    RegExp(r'(numero:\s*(\d+),[\s\S]*?assetImagen:\s*)"assets/images/[^"]+"'),
    (m) => '${m.group(1)}"assets/images/carta_${m.group(2)}.jpg"',
  );
  file.writeAsStringSync(content);
  print('Catalogo actualizado exitosamente.');
}
