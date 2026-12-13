import 'package:flutter/material.dart';

bool _consentGiven = false;

Future<bool> askCameraConsent(BuildContext context) async {
  if (_consentGiven) return true;
  final agreed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Camera consent'),
      content: const Text(
        'The camera is used to detect facial expressions on this phone. '
        'No camera images are saved. Only expression changes and a '
        'session summary are kept. This is a screening aid, not a medical diagnosis.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Decline'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('I agree'),
        ),
      ],
    ),
  );
  _consentGiven = agreed == true;
  return _consentGiven;
}