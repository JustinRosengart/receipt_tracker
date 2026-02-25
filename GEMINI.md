# Receipt Tracker - Project Context

A Flutter-based mobile application designed to track receipts, analyze them using OCR and AI, and manage shared expenses among multiple people.

## Project Overview

- **Purpose:** Automate receipt entry and simplify splitting bills with friends or housemates.
- **Main Technologies:**
  - **Flutter/Dart:** Cross-platform mobile framework.
  - **SQLite (sqflite):** Local data persistence for persons, receipts, items, and assignments.
  - **Google ML Kit (Text Recognition):** Local OCR for extracting text from receipt images.
  - **Google Generative AI (Gemini):** Advanced AI analysis to structure raw OCR text into items, prices, and quantities.
  - **Provider:** State management for real-time UI updates.

## Architecture

The project follows a service-oriented architecture:

- **Models (`lib/models/`):** Plain Old Dart Objects (PODOs) representing the database entities:
  - `Person`: Individuals involved in shared expenses.
  - `Receipt`: Metadata about a shopping trip (date, shop, total).
  - `ReceiptItem`: Individual line items on a receipt.
  - `Assignment`: Mapping of items to persons with specific quantities.
- **Services (`lib/services/`):** Core business logic and external integrations:
  - `DatabaseService`: Singleton managing SQLite operations and schema migrations.
  - `OCRService`: Wrapper for Google ML Kit to process images locally.
  - `AIService`: Integrates Gemini AI for intelligent receipt parsing.
  - `ReceiptProvider`: ChangeNotifier that coordinates between services and provides state to the UI.
- **Screens (`lib/screens/`):** UI components for different app flows:
  - `DashboardScreen`: Overview of all receipts and total debts per person.
  - `ScanScreen`: Camera/Gallery interface for capturing receipts.
  - `ScanResultScreen`: Review and editing of scanned/AI-parsed items.
  - `PersonDetailScreen`: Detailed view of what a specific person owes.

## Building and Running

### Prerequisites
- Flutter SDK (>= 3.11.0)
- Android Studio / Xcode for emulators
- A Gemini API Key (required for AI analysis features)

### Key Commands
- **Install Dependencies:** `flutter pub get`
- **Run the App:** `flutter run`
- **Build APK:** `flutter build apk`
- **Run Tests:** `flutter test`

## Development Conventions

- **State Management:** Always use `Provider` and `ChangeNotifier`. Avoid direct state manipulation in screens.
- **Database:** All database interactions should go through `DatabaseService`. Use `instance` for access.
- **AI Integration:** The `AIService` expects a Gemini API key. Ensure error handling for missing keys or model failures.
- **Clean Code:** 
  - Follow the [official Dart style guide](https://dart.dev/guides/language/effective-dart/style).
  - Keep UI and logic separated. Screens should mainly call methods on `ReceiptProvider`.
  - Use `async/await` for all I/O and service calls.

## TODO / Known Limitations
- The `AIService` currently uses a hardcoded model string `gemini-2.5-flash` (likely a placeholder or typo for `gemini-1.5-flash`).
- Localization is currently mixed or partially in German (e.g., error messages in `AIService`).
- `lib/widgets/` is currently empty; reusable UI components should be moved there as the project grows.
