import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class FirsContentPro extends StatelessWidget {
  const FirsContentPro({
    Key? key,
    required this.text,
    this.icon,
    this.iconData,
    this.press,
  }) : super(key: key);

  final String text;
  final String? icon;
  final IconData? iconData;
  final VoidCallback? press;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Colors.black,
          padding: const EdgeInsets.all(20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          backgroundColor: const Color(0xFFEFF2FF),
        ),
        onPressed: press,
        child: Row(
          children: [
            if (icon != null)
              SvgPicture.asset(
                icon!,
                color: const Color(0xFF0E2A78),
                width: 22,
              )
            else
              Icon(iconData ?? Icons.chevron_right, color: const Color(0xFF0E2A78), size: 22),
            const SizedBox(width: 20),
            Expanded(child: Text(text)),
            const Icon(Icons.arrow_forward_ios, color: Color(0xFFE53935)),
          ],
        ),
      ),
    );
  }
}
