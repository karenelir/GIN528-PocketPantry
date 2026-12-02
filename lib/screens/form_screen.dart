import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../currency.dart';
import '../models/pantry_item.dart';
import '../rules.dart';
import '../services/barcode_service.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets/product_image.dart';
import 'scan_screen.dart';

/// Add / Edit screen (the same screen is reused for both).
/// When [existing] is null we are adding a new item; otherwise the fields are
/// pre-filled and the button says "Save Changes".
/// When the form is valid it closes and returns the saved PantryItem.
class FormScreen extends StatefulWidget {
  final PantryItem? existing;
  final BarcodeService barcodeService;

  /// Opens the camera and returns the scanned barcode (null = cancelled).
  /// Tests pass a fake one, because there is no camera in a test.
  final Future<String?> Function(BuildContext context) scanner;

  FormScreen({
    super.key,
    this.existing,
    BarcodeService? barcodeService,
    Future<String?> Function(BuildContext context)? scanner,
  }) : barcodeService = barcodeService ?? BarcodeService(),
       scanner = scanner ?? _openCamera;

  static Future<String?> _openCamera(BuildContext context) =>
      Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => const ScanScreen()),
      );

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _barcode;
  DateTime? _expiry;
  String _currency = defaultCurrency; // chosen in the drop-down
  String? _imageUrl; // product photo, filled by a successful lookup
  bool _dirty = false; // true after the user changes something
  bool _lookingUp = false; // true while waiting for Open Food Facts
  String? _lookupMessage; // result text shown under the barcode field
  bool _lookupOk = false; // green message when true, red when false

  bool get _isAdding => widget.existing == null;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _name = TextEditingController(text: item?.name ?? '');
    _price = TextEditingController(
      text: item == null ? '' : amountText(item.price, item.currency),
    );
    _currency = item?.currency ?? defaultCurrency;
    // Redraw the "≈ USD" line while the user types a price.
    _price.addListener(() => setState(() {}));
    _barcode = TextEditingController(text: item?.barcode ?? '');
    _expiry = item?.expiry;
    _imageUrl = item?.imageUrl;
    // Redraw the barcode preview while the user types.
    _barcode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _barcode.dispose();
    super.dispose();
  }

  /// Opens the date picker. On Add, days before today cannot be chosen.
  Future<void> _pickDate(FormFieldState<DateTime> field) async {
    final today = dateOnlyLocal(DateTime.now());
    DateTime first = today;
    if (!_isAdding && _expiry != null && _expiry!.isBefore(today)) {
      first = _expiry!; // editing an already-expired item
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? today,
      firstDate: first,
      lastDate: DateTime(today.year + 10),
      helpText: 'Select expiry date',
    );
    if (picked != null) {
      setState(() {
        _expiry = picked;
        _dirty = true;
      });
      field.didChange(picked);
    }
  }

  /// Scans with the camera, then looks the product up straight away.
  Future<void> _scan() async {
    FocusScope.of(context).unfocus();
    final code = await widget.scanner(context);
    if (code == null || !mounted) return;
    _barcode.text = code;
    _dirty = true;
    await _lookup();
  }

  /// Barcode lookup: shows a spinner, then fills the name or shows an error.
  Future<void> _lookup() async {
    FocusScope.of(context).unfocus(); // hide the keyboard
    final barcode = _barcode.text.trim();
    final error = barcode.isEmpty
        ? 'Enter a barcode first'
        : validateBarcode(barcode);
    if (error != null) {
      setState(() {
        _lookupMessage = error;
        _lookupOk = false;
      });
      return;
    }

    setState(() {
      _lookingUp = true;
      _lookupMessage = null;
    });
    final result = await widget.barcodeService.lookup(barcode);
    if (!mounted) return; // the user left the screen while waiting

    setState(() {
      _lookingUp = false;
      switch (result.status) {
        case LookupStatus.found:
          _name.text = result.productName!.length > maxNameLength
              ? result.productName!.substring(0, maxNameLength)
              : result.productName!;
          _lookupMessage = 'Found: ${_name.text}';
          // Keep the old photo if Open Food Facts has none for this product.
          _imageUrl = result.imageUrl ?? _imageUrl;
          _lookupOk = true;
          _dirty = true;
        case LookupStatus.notFound:
          _lookupMessage = 'Product not found';
          _lookupOk = false;
        case LookupStatus.noConnection:
          _lookupMessage = 'No connection, try again';
          _lookupOk = false;
      }
    });
  }

  /// New currency picked: the typed amount is converted automatically,
  /// e.g. 1 USD -> 89500 LBP. An empty or invalid amount is left as it is.
  void _changeCurrency(String? code) {
    if (code == null || code == _currency) return;
    final amount = parsePrice(_price.text, _currency);
    setState(() {
      if (amount != null && amount >= 0 && _price.text.trim().isNotEmpty) {
        _price.text = amountText(convert(amount, _currency, code), code);
      }
      _currency = code;
      _dirty = true;
    });
  }

  void _save() {
    // validate() runs every validator and shows each error next to its field.
    // Nothing is saved while one of them fails.
    if (!_formKey.currentState!.validate()) return;
    final barcode = _barcode.text.trim();
    final item = PantryItem(
      id:
          widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: _name.text.trim(),
      expiry: _expiry!,
      price: parsePrice(_price.text, _currency)!,
      currency: _currency,
      barcode: barcode.isEmpty ? null : barcode,
      imageUrl: _imageUrl,
    );
    Navigator.pop(context, item);
  }

  /// Asks before throwing away typed data (prevents an accidental Back).
  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('What you typed will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: dangerRed),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 96,
          // maybePop goes through PopScope, so unsaved changes are confirmed.
          leading: TextButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Cancel', style: TextStyle(fontSize: 16)),
          ),
          title: Text(_isAdding ? 'Add product' : 'Edit product'),
        ),
        body: Form(
          key: _formKey,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          // The form is short, so every field is built at once (a lazy
          // ListView would skip the fields below the screen when saving).
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionLabel('Photo (optional)'),
                SoftCard(child: _photoSection()),
                const SectionLabel('Barcode (optional)'),
                SoftCard(child: _barcodeSection()),
                const SectionLabel('Product'),
                SoftCard(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _name,
                        maxLength: maxNameLength,
                        textCapitalization: TextCapitalization.sentences,
                        validator: validateName,
                        decoration: const InputDecoration(
                          labelText: 'Name *',
                          prefixIcon: Icon(Icons.fastfood_outlined),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _dateField(),
                    ],
                  ),
                ),
                // Rule C: my extra field is Price.
                const SectionLabel('Price'),
                SoftCard(child: _priceSection()),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 12, 4, 0),
                  child: Text('* required', style: TextStyle(color: muted)),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              onPressed: _save,
              child: Text(_isAdding ? 'Save product' : 'Save Changes'),
            ),
          ),
        ),
      ),
    );
  }

  /// Price field with a currency drop-down next to it. Changing the
  /// currency converts the amount; for other currencies the USD value is
  /// shown under the field.
  Widget _priceSection() {
    final amount = parsePrice(_price.text, _currency);
    final showUsd =
        _currency != defaultCurrency &&
        amount != null &&
        validatePrice(_price.text, _currency) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                validator: (v) => validatePrice(v, _currency),
                decoration: InputDecoration(
                  labelText: 'Price *',
                  hintText: currencyOf(_currency).decimals == 0 ? '0' : '0.00',
                  prefixIcon: const Icon(Icons.payments_outlined),
                  helperText: currencyOf(_currency).decimals == 0
                      ? 'e.g. 89500'
                      : 'e.g. 3.50',
                  helperStyle: const TextStyle(fontSize: 12, color: muted),
                  errorMaxLines: 3,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 112,
              child: DropdownButtonFormField<String>(
                initialValue: _currency,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Currency'),
                items: [
                  for (final c in currencies)
                    DropdownMenuItem(value: c.code, child: Text(c.code)),
                ],
                onChanged: _changeCurrency,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, left: 4),
          child: Row(
            children: [
              const Icon(
                Icons.currency_exchange_rounded,
                size: 14,
                color: muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  showUsd
                      ? '≈ ${formatPrice(convert(amount, _currency, defaultCurrency), defaultCurrency)}'
                      : _ratesText(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: showUsd ? brandGreen : muted,
                    fontWeight: showUsd ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The product photo comes from Open Food Facts when a barcode is found.
  Widget _photoSection() {
    final url = _imageUrl;
    if (url == null) {
      // Empty photo area; it fills in when a barcode is found.
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: brandGreenLight.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.image_outlined, color: brandGreen, size: 40),
      );
    }
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 180,
            width: double.infinity,
            color: Colors.white,
            child: Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Center(
                child: Text(
                  'Photo not available offline',
                  style: TextStyle(color: muted),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Photo: Open Food Facts',
                style: TextStyle(color: muted, fontSize: 13),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _imageUrl = null;
                _dirty = true;
              }),
              style: TextButton.styleFrom(foregroundColor: dangerRed),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Remove photo'),
            ),
          ],
        ),
      ],
    );
  }

  /// "1 USD = 89,500 LBP = 0.92 EUR · 2 Dec" (date of the live rates).
  String _ratesText() {
    final others = [
      for (final c in currencies)
        if (c.code != defaultCurrency)
          formatPrice(exchangeRates.perUsd(c.code), c.code),
    ].join(' = ');
    final updated = exchangeRates.updated;
    final when = updated == null
        ? 'offline rates'
        : DateFormat('d MMM').format(updated.toLocal());
    return '1 USD = $others · $when';
  }

  Widget _barcodeSection() {
    final msgColor = _lookupOk ? statusColor(ItemStatus.ok) : dangerRed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Scanning is the main way: no typing, no typing mistakes.
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _lookingUp ? null : _scan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: const Text('Scan barcode'),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(child: Divider(color: line)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text('or type it', style: TextStyle(color: muted)),
              ),
              Expanded(child: Divider(color: line)),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _barcode,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: validateBarcode,
                decoration: const InputDecoration(
                  labelText: 'Barcode',
                  hintText: 'e.g. 3017624010701',
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 56,
              child: FilledButton.tonal(
                // null disables the button while waiting, so the user
                // cannot send the same request twice.
                onPressed: _lookingUp ? null : _lookup,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(96, 56),
                  backgroundColor: brandGreenLight,
                  foregroundColor: brandGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _lookingUp
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Look up'),
              ),
            ),
          ],
        ),
        if (_lookingUp)
          const Padding(
            padding: EdgeInsets.only(top: 10, left: 4),
            child: Text(
              'Searching Open Food Facts…',
              style: TextStyle(color: muted),
            ),
          ),
        if (_lookupMessage != null)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: msgColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  _lookupOk
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  size: 18,
                  color: msgColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _lookupMessage!,
                    style: TextStyle(
                      color: msgColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Preview of the barcode image once the number looks valid.
        if (validateBarcode(_barcode.text) == null &&
            _barcode.text.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Center(child: BarcodeView(_barcode.text.trim(), height: 60)),
          ),
      ],
    );
  }

  /// A FormField so the date gets the same error style as the text fields.
  /// The user never types a date: recognition over recall, and no invalid
  /// date format is possible. Below it, a live preview of the status.
  Widget _dateField() {
    return FormField<DateTime>(
      initialValue: _expiry,
      validator: (v) => validateExpiry(v, DateTime.now(), isAdding: _isAdding),
      builder: (field) {
        final days = _expiry == null
            ? null
            : daysLeft(_expiry!, DateTime.now());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _pickDate(field),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Expiry date *',
                  prefixIcon: const Icon(Icons.event_rounded),
                  suffixIcon: const Icon(Icons.expand_more_rounded),
                  errorText: field.errorText,
                ),
                child: Text(
                  _expiry == null
                      ? 'Tap to choose'
                      : DateFormat('EEE d MMM yyyy').format(_expiry!),
                  style: TextStyle(color: _expiry == null ? muted : ink),
                ),
              ),
            ),
            if (days != null)
              Padding(
                padding: const EdgeInsets.only(top: 10, left: 4),
                child: Row(
                  children: [
                    StatusBadge(statusFor(days)),
                    const SizedBox(width: 8),
                    Text(
                      days < 0
                          ? 'Expired ${daysText(days)}'
                          : 'Expires ${daysText(days)}',
                      style: const TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Today at midnight in local time (what the date picker works with).
DateTime dateOnlyLocal(DateTime d) => DateTime(d.year, d.month, d.day);
