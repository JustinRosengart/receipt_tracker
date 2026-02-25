import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/receipt_item.dart';

class OCRService {
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<List<ReceiptItem>> processImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
    
    // 1. Alle Lines extrahieren und flach klopfen
    List<TextLine> allLines = [];
    for (TextBlock block in recognizedText.blocks) {
      allLines.addAll(block.lines);
    }

    // 2. Lines nach ihrer vertikalen Position (Y-Mitte) gruppieren
    // Wir nutzen eine Map: Y-Koordinate (gerundet) -> Liste von Textbausteinen
    Map<int, List<TextLine>> rows = {};
    const int yTolerance = 15; // Pixel-Toleranz für "gleiche Zeile"

    for (var line in allLines) {
      int yCenter = line.boundingBox.center.dy.toInt();
      
      // Prüfen, ob wir bereits eine Zeile in der Nähe haben
      int? foundKey;
      for (var key in rows.keys) {
        if ((key - yCenter).abs() < yTolerance) {
          foundKey = key;
          break;
        }
      }

      if (foundKey != null) {
        rows[foundKey]!.add(line);
      } else {
        rows[yCenter] = [line];
      }
    }

    List<ReceiptItem> items = [];
    final ignoreKeywords = ['SUMME', 'TOTAL', 'ZAHLEN', 'GEGEBEN', 'RÜCKGELD', 'STEUER', 'MWST', 'DATUM', 'BELEG', 'AMEX', 'VISA', 'TERMINAL', 'NETTO', 'BRUTTO'];

    // Buffer für Mengen-Informationen (z.B. "2 x 1,69")
    int pendingQuantity = 1;

    // 3. Jede Zeile analysieren
    var sortedY = rows.keys.toList()..sort();
    bool stopScanning = false;

    for (var y in sortedY) {
      if (stopScanning) break;

      List<TextLine> rowLines = rows[y]!;
      rowLines.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
      
      String fullRowText = rowLines.map((l) => l.text).join(' ').trim();
      String upperRowText = fullRowText.toUpperCase();
      
      if (upperRowText.contains('KUNDENBELEG') || 
          upperRowText.contains('ZU ZAHLEN') || 
          upperRowText.contains('SUMME')) {
        stopScanning = true;
        continue;
      }

      // Suche nach Mengen-Muster (z.B. "2 x 1,69" oder "2 x")
      final qtyRegex = RegExp(r'^(\d+)\s*x\s*');
      final qtyMatch = qtyRegex.firstMatch(fullRowText);
      if (qtyMatch != null) {
        pendingQuantity = int.tryParse(qtyMatch.group(1)!) ?? 1;
        continue; // Diese Zeile ist nur Info, der Artikelname kommt erst in der nächsten Zeile
      }

      final priceRegex = RegExp(r'(\d+[,.]\d{2})\s*(€|$)');
      final matches = priceRegex.allMatches(fullRowText).toList();
      
      if (matches.isNotEmpty) {
        var lastMatch = matches.last;
        String priceStr = lastMatch.group(1)!.replaceAll(',', '.');
        double price = double.tryParse(priceStr) ?? 0.0;
        
        String namePart = fullRowText.substring(0, lastMatch.start).trim();
        
        if (namePart.toLowerCase().contains('kg x') || namePart.toLowerCase().contains('stk x')) {
           continue;
        }

        bool shouldIgnore = false;
        for (var kw in ignoreKeywords) {
          if (namePart.toUpperCase().contains(kw)) {
            shouldIgnore = true;
            break;
          }
        }
        if (shouldIgnore) continue;

        namePart = namePart.replaceAll(RegExp(r'[*AB12]$'), '').trim();

        if (namePart.length > 2 && price > 0) {
          items.add(ReceiptItem(
            receiptId: -1, 
            name: _capitalize(namePart), 
            price: price, 
            quantity: pendingQuantity
          ));
          pendingQuantity = 1; // Reset für den nächsten Artikel
        }
      }
    }
    
    return items;
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0] + s.substring(1).toLowerCase();
  }

  void dispose() => _textRecognizer.close();
}
