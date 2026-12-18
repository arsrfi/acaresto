import 'package:material_ui/material_ui.dart';

class AcarestoLogo extends StatelessWidget {
  const AcarestoLogo({
    super.key,
    this.height = 36,
  });

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/acaresto_logo.png',
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storefront_rounded, size: height * 0.8),
            const SizedBox(width: 8),
            const Text(
              'Acaresto',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ],
        );
      },
    );
  }
}

