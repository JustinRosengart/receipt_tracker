import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/receipt_item.dart';

class AIService {
  static const String _apiKeyPrefsKey = 'gemini_api_key';
  static String? _apiKey;

  static String? get apiKey => _apiKey;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString(_apiKeyPrefsKey);
  }

  static Future<void> setApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyPrefsKey, key);
    _apiKey = key;
  }

  Future<Map<String, dynamic>> analyzeReceipt(String imagePath) async {
    if (_apiKey == null || _apiKey!.isEmpty) {
      throw Exception(
        'Bitte gib zuerst deinen Gemini API-Key in den Einstellungen ein.',
      );
    }

    // Wir nutzen "gemini-1.5-flash", da dies das aktuellste stabile Modell für diesen Zweck ist.
    final model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey!,
      generationConfig: GenerationConfig(responseMimeType: 'application/json'),
    );

    final imageBytes = await File(imagePath).readAsBytes();
    final prompt = TextPart('''
      Analysiere diesen Kassenbon. Extrahiere alle einzelnen Artikel in einer JSON-Liste.
      Gib NUR das rohe JSON-Objekt zurück, ohne Markierungen wie ```json.
      Das Format muss exakt so sein:
      {
        "shopName": "Name des Ladens",
        "totalAmount": 12.34,
        "items": [
          { "name": "Artikelname", "price": 1.99, "quantity": 1 }
        ]
      }
      
      Regeln:
      - Ignoriere Rabatte (zieh sie vom Artikel ab) und Steuern als eigene Positionen.
      - Wenn Pfand bei einem bspw Getränk mit aufgelistet ist, sollte das auf den Preis des Getränks aufgerechnet werden.
      - Wenn mehrere gleiche Artikel gekauft wurden (z.B. "2 x 1.50"), fasse sie zusammen und setze quantity auf 2.
      - Der Preis (price) soll der Gesamtpreis für diese Position sein (z.B. 3.00 bei 2 Stück à 1.50).
      - Gib NUR das rohe JSON zurück.
    ''');

    final content = [
      Content.multi([prompt, DataPart('image/jpeg', imageBytes)]),
    ];

    try {
      final response = await model.generateContent(content);
      String? jsonText = response.text;

      if (jsonText == null)
        throw Exception('Keine Antwort von der KI erhalten.');

      // Falls die KI doch Markdown-Blöcke nutzt, diese entfernen
      jsonText = jsonText
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return jsonDecode(jsonText);
    } catch (e) {
      // Detailliertere Fehlermeldung für den User
      if (e.toString().contains('not found')) {
        throw Exception(
          'Das KI-Modell wurde nicht gefunden. Bitte prüfe, ob dein API-Key für Gemini 1.5 Flash freigeschaltet ist (Google AI Studio).',
        );
      }
      throw Exception('KI-Fehler: $e');
    }
  }

  List<ReceiptItem> mapToReceiptItems(List<dynamic> itemsJson) {
    return itemsJson
        .map(
          (item) => ReceiptItem(
            receiptId: -1,
            name: item['name'] as String,
            price: (item['price'] as num).toDouble(),
            quantity: (item['quantity'] as num).toInt(),
          ),
        )
        .toList();
  }
}
