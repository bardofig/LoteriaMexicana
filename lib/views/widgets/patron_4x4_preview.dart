import 'package:flutter/material.dart';

/// Miniatura visual reutilizable de un patrón sobre una matriz 4x4.
class Patron4x4Preview extends StatelessWidget {
  final Set<int> celdasActivas;
  final Color colorActivo;
  final double size;
  final double borderRadius;

  const Patron4x4Preview({
    super.key,
    required this.celdasActivas,
    required this.colorActivo,
    this.size = 52,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: colorActivo.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: colorActivo.withValues(alpha: 0.35), width: 1.2),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 16,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemBuilder: (_, index) {
          final activa = celdasActivas.contains(index);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: activa ? colorActivo : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          );
        },
      ),
    );
  }
}
