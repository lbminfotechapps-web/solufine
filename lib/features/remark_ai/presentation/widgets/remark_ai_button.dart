import 'package:flutter/material.dart';

class RemarkAiButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const RemarkAiButton({
    super.key,
    required this.onPressed,
  });

  static const Color aiColor = Color(0xFF7042C8);

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,

      icon: const Icon(
        Icons.auto_awesome_rounded,
        size: 18,
      ),

      label: const Text(
        'AI Assist',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),

      style: TextButton.styleFrom(
        foregroundColor: aiColor,

        disabledForegroundColor: Colors.grey,

        backgroundColor:
            aiColor.withValues(alpha: 0.08),

        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 7,
        ),

        minimumSize: const Size(0, 34),

        tapTargetSize:
            MaterialTapTargetSize.shrinkWrap,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),

          side: BorderSide(
            color: aiColor.withValues(alpha: 0.18),
          ),
        ),
      ),
    );
  }
}