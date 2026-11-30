import 'package:flutter/material.dart';

class VideoSubmitButton extends StatelessWidget {
  final VoidCallback? onPressed;

  final bool uploading;

  final bool submitted;

  const VideoSubmitButton({
    super.key,
    required this.onPressed,
    required this.uploading,
    required this.submitted,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: uploading || submitted
          ? null
          : onPressed,

      icon: uploading
          ? const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            )
          : Icon(
              submitted
                  ? Icons.check_circle_outline
                  : Icons.cloud_upload_outlined,
              size: 16,
            ),

      label: Text(
        uploading
            ? 'Uploading...'
            : submitted
                ? 'Submitted'
                : 'Submit Video',

        maxLines: 1,

        style: const TextStyle(
          fontSize: 12,
        ),
      ),
    );
  }
}