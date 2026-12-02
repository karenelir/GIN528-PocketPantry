import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/pantry_item.dart';
import '../rules.dart';
import '../services/barcode_service.dart';
import '../theme.dart';
import '../validators.dart';
import '../models/category.dart';
import '../services/photo_service.dart';
import '../widgets/product_image.dart';

import 'package:image_picker/image_picker.dart' show ImageSource;

/// Add / Edit screen (the same screen is reused for both).
/// When [existing] is null we are adding a new item; otherwise the fields are
/// pre-filled and the button says "Save Changes".
/// When the form is valid it closes and returns the saved PantryItem.
class FormScreen extends StatefulWidget {
  final PantryItem? existing;
  final BarcodeService barcodeService;
  final PhotoService photoService;
  FormScreen({
    super.key,
    this.existing,
    BarcodeService? barcodeService,
    PhotoService? photoService,
  }) : barcodeService = barcodeService ?? BarcodeService(),
       photoService = photoService ?? PhotoService();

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
  FoodCategory _category = FoodCategory.other; // optional
  String? _photoPath; // optional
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
    _category = item?.category ?? FoodCategory.other;
    _photoPath = item?.photoPath;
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
      category: _category,
      photoPath: _photoPath,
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              // Required fields first; optional extras at the end.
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
              SoftCard(
                child: TextFormField(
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
                    helperText: 'A number ≥ 0, e.g. 3.50',
                  ),
                ),
              ),
              const SectionLabel('Photo & category (optional)'),
              SoftCard(child: _photoAndCategory()),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Text('* required', style: TextStyle(color: muted)),
              ),
            ],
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

  /// Bottom sheet: take a photo, choose one, or remove the current one.
  Future<void> _choosePhoto() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            if (_photoPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: dangerRed),
                title: const Text(
                  'Remove photo',
                  style: TextStyle(color: dangerRed),
                ),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    if (choice == 'remove') {
      setState(() {
        _photoPath = null;
        _dirty = true;
      });
      return;
    }
    final path = await widget.photoService.pick(
      choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
    );
    if (!mounted) return;
    if (path == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No photo was added')));
      return;
    }
    setState(() {
      _photoPath = path;
      _dirty = true;
    });
  }

  Widget _photoAndCategory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InkWell(
              onTap: _choosePhoto,
              borderRadius: BorderRadius.circular(26),
              child: ProductImage(
                category: _category,
                photoPath: _photoPath,
                size: 80,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _category.label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: _choosePhoto,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      _photoPath == null ? 'Add photo' : 'Change photo',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      foregroundColor: brandGreen,
                      side: const BorderSide(color: line),
                      textStyle: const TextStyle(
                        fontFamily: appFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Categories as tappable chips with icons: recognise, don't type.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in FoodCategory.values)
              ChoiceChip(
                avatar: Icon(c.icon, size: 18, color: c.color),
                label: Text(c.label),
                selected: _category == c,
                showCheckmark: false,
                selectedColor: brandGreenLight,
                side: BorderSide(color: _category == c ? brandGreen : line),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onSelected: (_) => setState(() {
                  _category = c;
                  _dirty = true;
                }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _barcodeSection() {
    final msgColor = _lookupOk ? statusColor(ItemStatus.ok) : dangerRed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
