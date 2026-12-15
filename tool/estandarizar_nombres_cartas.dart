import 'dart:io';

void main() {
  final dir = Directory('assets/images');
  final files = dir.listSync().whereType<File>();

  for (final file in files) {
    final filename = file.uri.pathSegments.last;
    if (filename == 'app_logo.png' || filename == '.gitkeep') continue;

    // Buscar el número al inicio del nombre (ej. "1 el gallo-min.jpg", "6-la-sirena-min.jpg")
    final match = RegExp(r'^(\d+)').firstMatch(filename);
    if (match != null) {
      final numero = match.group(1);
      final nuevoNombre = 'carta_$numero.jpg';
      final nuevoPath = '${dir.path}/$nuevoNombre';
      if (file.path != nuevoPath) {
        file.renameSync(nuevoPath);
        print('Renombrado: $filename -> $nuevoNombre');
      }
    }
  }
  print('Renombrado completo y estandarizado.');
}
