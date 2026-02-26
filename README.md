# Receipt Tracker 🧾

Receipt Tracker is a smart Flutter application designed to simplify the way you manage shopping receipts and split expenses. By combining **Local OCR** and **Generative AI**, the app automatically extracts items and prices from your receipts, allowing you to assign them to friends or housemates in seconds.

## ✨ Features

- **Smart Scanning:** Capture receipts using your camera or upload from your gallery.
- **AI-Powered Parsing:** Uses **Google ML Kit** for initial text recognition and **Gemini 1.5 Flash** to intelligently structure items, prices, and quantities.
- **Expense Splitting:** Easily assign specific items (or portions of items) to different people.
- **Debt Overview:** Track exactly who owes what at a glance on the dashboard.
- **Payment Tracking:** Mark receipts as paid for individual participants.
- **Local-First:** All your data, including receipt images and transaction history, is stored securely on your device using SQLite.
- **Dark Mode Support:** Beautifully adapts to your system's light or dark theme.

## 🚀 Tech Stack

- **Framework:** [Flutter](https://flutter.dev/) (Dart)
- **State Management:** [Provider](https://pub.dev/packages/provider)
- **Database:** [sqflite](https://pub.dev/packages/sqflite) (SQLite for Flutter)
- **OCR:** [Google ML Kit Text Recognition](https://pub.dev/packages/google_mlkit_text_recognition)
- **AI Engine:** [Google Generative AI (Gemini)](https://pub.dev/packages/google_generative_ai)
- **Image Handling:** [image_picker](https://pub.dev/packages/image_picker)
- **Utilities:** `path_provider`, `intl`, `share_plus`

## 📦 Installation

### Prerequisites
- Flutter SDK (>= 3.11.0)
- Android Studio / Xcode
- A **Gemini API Key** (Get one at [Google AI Studio](https://aistudio.google.com/))

### Setup
1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/receipt_tracker.git
   cd receipt_tracker
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure API Key:**
   The app currently requires you to enter your Gemini API Key within the app settings (or via the `AIService` configuration) to enable AI parsing.

4. **Run the app:**
   ```bash
   flutter run
   ```

5. **Build the app:**
   ```bash
   flutter clean && flutter pub get && flutter build apk --release
   ```

## 🏗️ Architecture

The project follows a clean, service-oriented architecture:

- **`/lib/models`**: Data entities (Person, Receipt, ReceiptItem, Assignment).
- **`/lib/services`**:
    - `DatabaseService`: Handles all SQLite CRUD operations and migrations.
    - `OCRService`: Processes images locally to extract raw text blocks.
    - `AIService`: Sends raw text to Gemini to return a structured JSON of items.
    - `ReceiptProvider`: The central state hub coordinating UI and services.
- **`/lib/screens`**: UI layers for the Dashboard, Scanning, and Details.
- **`/lib/widgets`**: Reusable UI components (buttons, cards, list items).

## 🛠️ Development

### Linting
The project uses `flutter_lints` to ensure code quality. Run analysis using:
```bash
flutter analyze
```

### Database Migrations
Database versioning is managed in `DatabaseService`. If you modify the schema, ensure you update the version number and implement the logic in `_onUpgrade`.

## 📝 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgements

- Google for the Flutter framework and Gemini AI.
- The open-source community for the excellent packages used in this project.
