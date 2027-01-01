# Receipt Tracker 🧾

Receipt Tracker is a smart Flutter application designed to simplify the way you manage shopping receipts and split expenses. Using **Gemini** or **on-device OCR**, the app automatically extracts items and prices from your receipts, allowing you to assign them to friends or housemates in seconds.

> [!NOTE]  
> This application was created and evolved with the help of [Gemini CLI](https://github.com/google/gemini-cli), an interactive AI-powered development tool.

## ✨ Features

- **Smart Scanning:** Capture receipts using your camera, upload from your gallery, or pick PDF files.
- **Receipt Parsing:** With your own API key, **Gemini 2.5 Flash** reads the receipt image and returns items, prices, and quantities. Without a key, **Google ML Kit** recognizes the text on your device and simple rules extract items and prices.
- **Expense Splitting:** Easily assign specific items (or portions of items) to different people.
- **Debt Overview:** Track exactly who owes what at a glance on the dashboard.
- **Payment Tracking:** Mark receipts as paid for individual participants.
- **Local Storage:** Receipts, splits, and payment status are stored on your device in SQLite, receipt images in the app folder. There is no account and no backend server.
- **Dark Mode Support:** Beautifully adapts to your system's light or dark theme.

## 🔒 What Leaves Your Device

- **With a Gemini API key:** the full receipt image (for PDFs, the first page as an image) is sent to Google for parsing.
- **Without a key:** receipts are parsed on your device and are not sent to Gemini.

## 🚀 Tech Stack

- **Framework:** [Flutter](https://flutter.dev/) (Dart)
- **State Management:** [Provider](https://pub.dev/packages/provider)
- **Database:** [sqflite](https://pub.dev/packages/sqflite) (SQLite for Flutter)
- **OCR:** [Google ML Kit Text Recognition](https://pub.dev/packages/google_mlkit_text_recognition)
- **AI Engine:** [Google Generative AI (Gemini)](https://pub.dev/packages/google_generative_ai)
- **File Handling:** `image_picker`, `file_picker`, `pdfx`
- **Utilities:** `path_provider`, `intl`, `share_plus`, `shared_preferences`

## 📦 Installation

### Prerequisites
- Flutter SDK (>= 3.11.0)
- Android Studio / Xcode
- Optional: a **Gemini API Key** for AI parsing (Get one at [Google AI Studio](https://aistudio.google.com/))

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

3. **Configure API Key (optional):**
   Enter your Gemini API Key in the settings screen to enable AI parsing. Without it, the app uses on-device OCR.

4. **Run the app:**
   ```bash
   flutter run
   ```

5. **Build the app:**
   ```bash
   flutter build apk --release
   ```

## 🏗️ Architecture

The project follows a clean, service-oriented architecture:

- **`/lib/models`**: Data entities (Person, Receipt, ReceiptItem, Assignment).
- **`/lib/services`**:
    - `DatabaseService`: Handles all SQLite CRUD operations and migrations.
    - `OCRService`: Reads items and prices from images on the device. Used when no API key is set.
    - `AIService`: Sends the receipt image to Gemini and returns structured JSON. Used when an API key is set.
    - `ReceiptProvider`: The central state hub coordinating UI and services.
- **`/lib/screens`**: UI layers for the Dashboard, Scanning, and Details.

## 🛠️ Development

### Created with Gemini CLI
This project serves as an example of how **Gemini CLI** can assist in building a full-featured Flutter application from scratch, including complex integrations like OCR, AI, and local databases.

### Linting
The project uses `flutter_lints` to ensure code quality. Run analysis using:
```bash
flutter analyze
```

### Database Migrations
Database versioning is managed in `DatabaseService`. If you modify the schema, ensure you update the version number and implement the logic in `_onUpgrade`.

## 📝 License

This project is licensed under the PolyForm Noncommercial License 1.0.0 - see the LICENSE file for details.
