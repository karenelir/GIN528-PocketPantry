import 'package:flutter/material.dart';

import '../theme.dart';
import 'legal_screen.dart';

/// Shown on the first launch only. The user must accept the Terms of Use and
/// Privacy Policy before using the app.
class WelcomeScreen extends StatelessWidget {
  final VoidCallback onAccept;
  const WelcomeScreen({super.key, required this.onAccept});

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              CircleAvatar(
                radius: 40,
                backgroundColor: brandGreen.withValues(alpha: 0.12),
                child: const Icon(Icons.kitchen, size: 44, color: brandGreen),
              ),
              const SizedBox(height: 24),
              const Text(
                'Welcome to PocketPantry',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                'Keep track of the food you have at home and use it before it '
                'expires.',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 24),
              for (final s in const [
                (Icons.check_circle_outline, 'OK: more than 4 days left'),
                (Icons.schedule, 'Soon: 4 days or less'),
                (Icons.error_outline, 'Expired: past its date'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(s.$1, color: brandGreen),
                      const SizedBox(width: 12),
                      Text(s.$2, style: const TextStyle(fontSize: 15)),
                    ],
                  ),
                ),
              const Spacer(),
              Text(
                'Your items are stored only on this phone.',
                style: TextStyle(color: Colors.grey.shade700),
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('By continuing you agree to the '),
                  _link(
                    context,
                    'Terms of Use',
                    const LegalScreen(
                      title: 'Terms of Use',
                      sections: termsSections,
                    ),
                  ),
                  const Text(' and '),
                  _link(
                    context,
                    'Privacy Policy',
                    const LegalScreen(
                      title: 'Privacy Policy',
                      sections: privacySections,
                    ),
                  ),
                  const Text('.'),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAccept,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text('Agree and continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _link(BuildContext context, String text, Widget page) => InkWell(
    onTap: () => _open(context, page),
    child: Text(
      text,
      style: const TextStyle(
        color: brandGreen,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
      ),
    ),
  );
}
