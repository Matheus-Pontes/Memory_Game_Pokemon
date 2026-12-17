import 'package:material_ui/material_ui.dart';

Widget cardBack() {
  return Container(
    key: const ValueKey('back'),
    child: Center(child: Image.asset('assets/images/poke-ball.png')),
    decoration: BoxDecoration(
      color: Colors.red,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}