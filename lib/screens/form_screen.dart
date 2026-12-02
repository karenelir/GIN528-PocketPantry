import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/pantry_item.dart';
import '../rules.dart';
import '../services/barcode_service.dart';
import '../validators.dart';

/// Add / Edit screen. When [existing] is null we are adding a new item.
/// When the form is valid it closes and returns the saved PantryItem.
class FormScreen extends StatefulWidget {
  final PantryItem? existing;
  final BarcodeService barcodeService;
  FormScreen({super.key, this.existing, BarcodeService? barcodeService})
    : barcodeService = barcodeService ?? BarcodeService();

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _barcode;
  DateTime? _expiry;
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
      text: item == null ? '' : item.price.toStringAsFixed(2),
    );
    _barcode = TextEditingController(text: item?.barcode ?? '');
    _expiry = item?.expiry;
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
      price: parsePrice(_price.text)!,
      barcode: barcode.isEmpty ? null : barcode,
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
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _expiry == null
        ? 'Tap to choose'
        : DateFormat('EEE d MMM yyyy').format(_expiry!);

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_isAdding ? 'Add item' : 'Edit item')),
        body: Form(
          key: _formKey,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _sectionTitle('Barcode (optional)'),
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
                        prefixIcon: Icon(Icons.qr_code),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 56,
                    child: FilledButton.tonal(
                      // null disables the button while waiting, so the user
                      // cannot send the same request twice.
                      onPressed: _lookingUp ? null : _lookup,
                      child: _lookingUp
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text('Look up'),
                    ),
                  ),
                ],
              ),
              if (_lookupMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Row(
                    children: [
                      Icon(
                        _lookupOk ? Icons.check_circle : Icons.info_outline,
                        size: 18,
                        color: _lookupOk
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _lookupMessage!,
                          style: TextStyle(
                            color: _lookupOk
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              _sectionTitle('Details'),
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
              const SizedBox(height: 8),
              // A FormField so the date gets the same error style as the
              // text fields. The user never types a date: recognition over
              // recall, and no invalid date format is possible.
              FormField<DateTime>(
                initialValue: _expiry,
                validator: (v) =>
                    validateExpiry(v, DateTime.now(), isAdding: _isAdding),
                builder: (field) => InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _pickDate(field),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Expiry date *',
                      prefixIcon: const Icon(Icons.event),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                      errorText: field.errorText,
                    ),
                    child: Text(dateText),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                validator: validatePrice,
                decoration: const InputDecoration(
                  labelText: 'Price *',
                  hintText: '0.00',
                  prefixIcon: Icon(Icons.payments_outlined),
                  suffixText: currency,
                ),
              ),
              const SizedBox(height: 8),
              Text('* required', style: TextStyle(color: Colors.grey.shade600)),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(_isAdding ? 'Save item' : 'Save changes'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  );
}

/// Today at midnight in local time (what the date picker works with).
DateTime dateOnlyLocal(DateTime d) => DateTime(d.year, d.month, d.day);
