# PocketPantry

**Student:** Karen El Irani &nbsp;·&nbsp; **Student ID:** 202301022
**Course:** GIN528 Mobile Programming, Final Exam Part 1 (Fall 2026/2027)

PocketPantry helps students who live alone keep track of the food they have at home. It shows at a glance what expires soon, so the food gets eaten instead of thrown away.

---

## My personal rules (from student ID 202301022)

| Rule | How I got it | Result |
|---|---|---|
| **A. Soon threshold** | The last digit of my ID is **2**. In the table, "2 or 7" gives 4 days. | **4 days** |
| **B. Sort order** | The second-to-last digit is **2**, which is **even**. | **By expiry date**: fewest days left first; items with the same days left go A–Z by name. |
| **C. Extra field** | The digits add up to 2+0+2+3+0+1+0+2+2 = **12**. 12 ÷ 3 = 4, remainder **0**. | **Price**: a number ≥ 0, shown with two decimals and the currency, e.g. `3.50 USD`. |

Resulting status rule (`daysLeft` = expiry date − today, in calendar days):

| daysLeft | Status | Colour |
|---|---|---|
| < 0 | **Expired** | red |
| 0 – 4 | **Soon** | orange |
| ≥ 5 | **OK** | green |

All three rules live in one file, [`lib/rules.dart`](lib/rules.dart). The app and the tests both use it.

---

## Framework and why I chose it

**Flutter 3.47 (Dart 3.13)**

- One code base runs on both Android and iOS, and it builds an APK directly.
- `flutter_test` is included, so unit tests and widget tests need no extra setup.
- Material 3 widgets (forms with validators, date picker, dialogs, snack bars) cover every screen the exam asks for.
- It is the framework we used in the course labs.

Packages: `shared_preferences` (saving on the phone), `http` (Open Food Facts), `intl` (date formatting), `image_picker` + `path_provider` (optional product photo, kept in the app's folder), `barcode_widget` (draws the barcode image).

---

## Features

| Feature | Where |
|---|---|
| Status rule (Expired / Soon / OK) | `lib/rules.dart` |
| List with count in the title, sort by expiry date, empty state, summary counters | `lib/screens/list_screen.dart` |
| Add / Edit form with validation next to each field | `lib/screens/form_screen.dart`, `lib/validators.dart` |
| Barcode lookup with progress indicator, *Product not found* and *No connection, try again* | `lib/services/barcode_service.dart` |
| Detail screen with Edit, and Delete behind a *Delete <name>?* dialog | `lib/screens/detail_screen.dart` |
| Persistence after closing the app (`shared_preferences`, JSON) | `lib/services/storage.dart` |
| Terms of Use and Privacy Policy (accepted on first launch, always available in the ⋮ menu) | `lib/screens/legal_screen.dart`, `lib/screens/welcome_screen.dart` |
| *Extra:* search, filters (status + category), category chips | `lib/screens/list_screen.dart` |
| *Extra:* optional category with icons, optional photo, barcode image | `lib/models/category.dart`, `lib/services/photo_service.dart`, `lib/widgets/product_image.dart` |

### Design choices

**Course design rules (Lecture 2: Design of Everyday Things, preventing errors)**
- **Status is not shown by colour alone.** Each status has a colour, an icon and a word, so it is clear to colour-blind users and avoids perceptual errors.
- **Recognition over recall, less typing.** The expiry date comes from a date picker, so no date can be mistyped. On Add, past days are disabled. The barcode lookup fills in the name. The price field only accepts digits and a decimal separator.
- **Errors next to the field, with a clear message.** For example *Name is required*, *Expiry date cannot be in the past* or *Price cannot be negative*. Nothing is saved until every field is valid.
- **Reasonableness check.** A price above 10,000 USD is rejected, the course's "Did you really mean to order 5000?" example.
- **Destructive actions need confirmation and can be undone.** Delete asks *Delete <name>?*. After deleting, a snack bar offers **Undo**. Delete (red, outlined) sits apart from Edit (filled), so a slip is less likely to hit the wrong one.
- **Cancel and feedback.** Leaving a form with unsaved changes asks *Discard changes?*. A lookup shows a spinner and disables its button, and each result is shown under the barcode field.

**Lecture 3: product discovery**
- Primary user: a student living alone. Core journey: *add food → see what expires soon → use it → remove it*. Every screen serves this journey. Notifications and recipes are "Won't now".

**Similar apps (Pantry Check, Pantry by TFaces, PantrySmart, Pantry Inventory, Expirely)**
- **Search bar with filters.** Pantry Check and Pantry (TFaces) combine search with category filters. PocketPantry has a search bar with a filter button (status + category) and a row of category chips.
- **Category icons and photo thumbnails.** Pantry (TFaces) uses product photos as list icons, and PantrySmart groups food into Produce, Dairy, Meat & Seafood… Each product here has an optional category with its own icon and colour, plus an optional photo. When there is no photo, the category icon is shown.
- **Barcode + Open Food Facts.** Pantry Inventory and PantrySmart fill in products from Open Food Facts. The barcode is also drawn as a scannable image on the detail screen.
- **Colour-coded status** with the most urgent item first, and a summary of Expired / Soon / OK counts.
- **No-login, swipeable onboarding** (as in Expirely): three short pages with *Skip*, and the Terms of Use and Privacy Policy accepted on the last one.
- **Privacy first:** no account, and items and photos stay on the phone.

---

## How to run the app

Requirements: Flutter SDK 3.47 or newer, plus an Android emulator or phone (or an iOS simulator on macOS).

```bash
git clone https://github.com/karenelir/GIN528-PocketPantry.git
cd GIN528-PocketPantry
flutter pub get
flutter run
```

To build the Android APK:

```bash
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk
```

---

## How to run the tests

```bash
flutter test
```

| File | What it checks |
|---|---|
| `test/rules_test.dart` | Status at **−1, 0, 4 (threshold) and 5 (threshold + 1)**, calendar-day counting, **sort by days left with the A–Z tie-break**, days text, price format |
| `test/validators_test.dart` | Name required and ≤ 40 characters, no past date when adding, price ≥ 0 with at most 2 decimals, barcode format |
| `test/barcode_service_test.dart` | Correct URL, found, not found (status 0 / no name), no connection. Uses a mock HTTP client, so no internet is needed |
| `test/model_test.dart` | Save/load (JSON) round trip, including category, barcode and photo; older items without a category load as *Other* |
| `test/widget_test.dart` | Empty state, onboarding and terms acceptance, form errors and nothing saved, items still there after a restart, Edit opens the pre-filled form with *Save Changes*, Delete dialog (Cancel keeps the item, Delete removes it) |

27 tests in total, all passing.

---

## Screenshots

| Welcome 1 | Welcome 2 | Welcome 3 (terms) |
|---|---|---|
| ![Welcome 1](docs/screenshots/01_welcome_1.png) | ![Welcome 2](docs/screenshots/01_welcome_2.png) | ![Welcome 3](docs/screenshots/01_welcome_3.png) |

| Empty list | List (3 statuses, sorted) | Filters |
|---|---|---|
| ![Empty](docs/screenshots/02_empty.png) | ![List](docs/screenshots/03_list.png) | ![Filters](docs/screenshots/03b_filters.png) |

| Add form with errors | Barcode found | Barcode not found |
|---|---|---|
| ![Form errors](docs/screenshots/04_form_errors.png) | ![Found](docs/screenshots/05_lookup_found.png) | ![Not found](docs/screenshots/05b_lookup_not_found.png) |

| Detail (with barcode image) | Delete dialog | Edit |
|---|---|---|
| ![Detail](docs/screenshots/06_detail.png) | ![Delete](docs/screenshots/07_delete_dialog.png) | ![Edit](docs/screenshots/08_edit.png) |

| Privacy Policy |
|---|
| ![Privacy](docs/screenshots/09_privacy.png) |

The screenshots are the real app screens rendered at phone size (1080×2340) by `tool/screenshots_test.dart`:

```bash
flutter test tool/screenshots_test.dart --update-goldens
```

---

## One thing I would improve

**Expiry reminders.** A local notification each morning listing the items that become *Soon* that day (using `flutter_local_notifications`). Right now the user has to open the app to see what is about to expire. A reminder would bring the information to them, which is the real goal of reducing food waste.
