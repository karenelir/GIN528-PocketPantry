import 'package:flutter/material.dart';

import '../theme.dart';
import 'legal_screen.dart';

/// First-launch onboarding: three short pages the user can swipe or skip,
/// like most food-tracking apps. The last page asks the user to accept the
/// Terms of Use and Privacy Policy before using the app.
class WelcomeScreen extends StatefulWidget {
  final VoidCallback onAccept;
  const WelcomeScreen({super.key, required this.onAccept});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _Page {
  final IconData icon;
  final List<(IconData, Color)> around; // small food icons in the picture
  final String title;
  final String body;
  const _Page(this.icon, this.around, this.title, this.body);
}

const _pages = [
  _Page(
    Icons.shopping_basket_rounded,
    [
      (Icons.apple, Color(0xFFE57373)),
      (Icons.local_drink_outlined, Color(0xFF64B5F6)),
      (Icons.bakery_dining_outlined, Color(0xFFC9A26B)),
    ],
    'Your whole kitchen,\nin your pocket',
    'Add the food you buy in seconds. Type it, or look it up by barcode.',
  ),
  _Page(
    Icons.timer_outlined,
    [
      (Icons.eco, Color(0xFF66BB6A)),
      (Icons.set_meal_outlined, Color(0xFFEF8A62)),
      (Icons.local_cafe_outlined, Color(0xFF4DB6AC)),
    ],
    'Eat it before\nit expires',
    'What expires first is always at the top, so nothing is forgotten at '
        'the back of the fridge.',
  ),
  _Page(
    Icons.lock_outline_rounded,
    [
      (Icons.rice_bowl_outlined, Color(0xFFD4A84F)),
      (Icons.ac_unit, Color(0xFF7FA7D9)),
      (Icons.cookie_outlined, Color(0xFFB07A5A)),
    ],
    'Private by design',
    'No account and no ads. Your pantry is saved only on this phone.',
  ),
];

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _controller = PageController();
  int _page = 0;

  bool get _isLast => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) => _controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOut,
  );

  void _openLegal(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: logo + Skip.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  const PantryLogo(size: 36, showName: true),
                  const Spacer(),
                  if (!_isLast)
                    TextButton(
                      onPressed: () => _goTo(_pages.length - 1),
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [for (final p in _pages) _PageView(page: p)],
              ),
            ),
            // Page dots.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? brandGreen : line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: Column(
                children: [
                  if (_isLast) ...[
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'By continuing you agree to the ',
                          style: TextStyle(color: muted),
                        ),
                        _link(
                          'Terms of Use',
                          const LegalScreen(
                            title: 'Terms of Use',
                            sections: termsSections,
                          ),
                        ),
                        const Text(' and ', style: TextStyle(color: muted)),
                        _link(
                          'Privacy Policy',
                          const LegalScreen(
                            title: 'Privacy Policy',
                            sections: privacySections,
                          ),
                        ),
                        const Text('.', style: TextStyle(color: muted)),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  FilledButton(
                    onPressed: _isLast
                        ? widget.onAccept
                        : () => _goTo(_page + 1),
                    child: Text(_isLast ? 'Agree and continue' : 'Next'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _link(String text, Widget page) => InkWell(
    onTap: () => _openLegal(page),
    child: Text(
      text,
      style: const TextStyle(
        color: brandGreen,
        fontWeight: FontWeight.w700,
        decoration: TextDecoration.underline,
        decorationColor: brandGreen,
      ),
    ),
  );
}

/// One onboarding page: illustration, title and text.
class _PageView extends StatelessWidget {
  final _Page page;
  const _PageView({required this.page});

  @override
  Widget build(BuildContext context) {
    // Centered, but scrolls on short screens instead of overflowing.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
        child: Column(
          children: [
            _Illustration(page: page),
            const SizedBox(height: 40),
            Text(
              page.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              page.body,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.5, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// A big soft-green circle with the page icon in the middle and three
/// small food icons around it.
class _Illustration extends StatelessWidget {
  final _Page page;
  const _Illustration({required this.page});

  @override
  Widget build(BuildContext context) {
    const size = 250.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: brandGreenLight,
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(36),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Icon(page.icon, size: 64, color: brandGreen),
          ),
          for (final (i, align) in const [
            (0, Alignment(-0.95, -0.75)),
            (1, Alignment(0.98, -0.2)),
            (2, Alignment(-0.6, 0.98)),
          ])
            Align(
              alignment: align,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: IconBubble(
                  page.around[i].$1,
                  page.around[i].$2,
                  size: 56,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
