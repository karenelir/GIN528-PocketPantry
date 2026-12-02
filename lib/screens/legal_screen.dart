import 'package:flutter/material.dart';

/// Terms of Use and Privacy Policy, shown as simple scrollable text pages.
class LegalScreen extends StatelessWidget {
  final String title;
  final List<(String, String)> sections; // (heading, body)
  const LegalScreen({super.key, required this.title, required this.sections});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Last updated: 2 December 2026',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          for (final (heading, body) in sections) ...[
            const SizedBox(height: 18),
            Text(
              heading,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(body, style: const TextStyle(height: 1.45)),
          ],
        ],
      ),
    );
  }
}

const termsSections = [
  (
    'About PocketPantry',
    'PocketPantry helps you remember the food you have at home and shows '
        'what expires soon. It was built as a university project for the '
        'course GIN528 Mobile Programming.',
  ),
  (
    'Not food-safety advice',
    'The dates and statuses in the app come only from what you enter. '
        'PocketPantry does not check if food is safe to eat. Always look at, '
        'smell and read the label of a product before eating it.',
  ),
  (
    'Product information',
    'When you scan or look up a barcode, the product name and photo come '
        'from Open Food Facts, a free, community-made database (Open Database '
        'License; photos under Creative Commons BY-SA). Names and photos may '
        'be missing or wrong; you can always edit the name or remove the '
        'photo.',
  ),
  (
    'Your responsibility',
    'You are responsible for the information you enter. Do not enter '
        'personal or sensitive data in the item fields.',
  ),
  (
    'No warranty',
    'The app is provided "as is", without any warranty. The developer is not '
        'liable for food waste, illness or any loss resulting from its use.',
  ),
  (
    'Changes',
    'These terms may change in a new version of the app. The date at the top '
        'shows when they were last updated.',
  ),
];

const privacySections = [
  (
    'Summary',
    'PocketPantry has no account, no ads and no analytics. Your pantry stays '
        'on your phone.',
  ),
  (
    'Data stored on your phone',
    'The items you add (name, expiry date, price, currency, optional barcode '
        'and the web address of the product photo) are '
        'saved only in the app\'s local storage on your device. They are '
        'never uploaded to a server owned by the developer.',
  ),
  (
    'Data sent over the internet',
    'Only when you scan or look up a barcode, that barcode is sent to Open '
        'Food Facts (world.openfoodfacts.org) to get the product name and '
        'photo. Product photos are then loaded from Open Food Facts when they '
        'are shown. When the app starts it also downloads the latest exchange '
        'rates from ExchangeRate-API (open.er-api.com); this request contains '
        'no information about you or your items. No other information is '
        'sent. These services have their own privacy policies.',
  ),
  (
    'Permissions',
    'Internet: for the barcode lookup, product photos and exchange rates. Camera: only '
        'while the Scan barcode screen is open, to read the barcode. The '
        'camera image is analysed on your phone and is never saved or sent. '
        'If you refuse the camera, you can still type barcodes.',
  ),
  (
    'Deleting your data',
    'Delete an item from its detail screen, or uninstall the app to remove '
        'all data at once.',
  ),
  (
    'Children',
    'The app does not knowingly collect any personal data from anyone, '
        'including children.',
  ),
  (
    'Contact',
    'Questions can be sent through the project\'s GitHub repository: '
        'github.com/karenelir/GIN528-PocketPantry',
  ),
];
