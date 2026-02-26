import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:file_picker/file_picker.dart';
import 'package:pdfx/pdfx.dart';
import '../services/ocr_service.dart';
import '../services/ai_service.dart';
import '../models/receipt_item.dart';
import 'scan_result_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _ocrService = OCRService();
  final _aiService = AIService();
  bool _isLoading = false;

  Future<void> _processFile(String filePath, {bool isPdf = false}) async {
    setState(() => _isLoading = true);
    
    try {
      final appDir = await getApplicationDocumentsDirectory();
      String pathToAnalyze = filePath;

      if (isPdf) {
        // Convert first page of PDF to image
        final document = await PdfDocument.openFile(filePath);
        final page = await document.getPage(1);
        final pageImage = await page.render(
          width: page.width * 2,
          height: page.height * 2,
          format: PdfPageImageFormat.jpeg,
          quality: 100,
        );
        
        final fileName = 'pdf_page_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final pdfImageFile = File(path.join(appDir.path, fileName));
        await pdfImageFile.writeAsBytes(pageImage!.bytes);
        pathToAnalyze = pdfImageFile.path;
        
        await page.close();
        await document.close();
      } else {
        // Save image to app dir if it's not already there
        if (!filePath.contains(appDir.path)) {
          final fileName = 'receipt_${DateTime.now().millisecondsSinceEpoch}${path.extension(filePath)}';
          final savedImage = await File(filePath).copy(path.join(appDir.path, fileName));
          pathToAnalyze = savedImage.path;
        }
      }

      List<ReceiptItem> items = [];
      String shopName = 'Rechnung';

      if (AIService.apiKey != null && AIService.apiKey!.isNotEmpty) {
        // AI Approach
        final aiResult = await _aiService.analyzeReceipt(pathToAnalyze);
        shopName = aiResult['shopName'] ?? 'Rechnung';
        items = _aiService.mapToReceiptItems(aiResult['items'] ?? []);
      } else {
        // Legacy OCR Approach
        items = await _ocrService.processImage(pathToAnalyze);
      }
      
      if (!mounted) return;
      
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ScanResultScreen(
            initialItems: items,
            shopName: shopName,
            imagePath: pathToAnalyze,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Fehler beim Verarbeiten: $e'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(label: 'OK', onPressed: () {}),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source);
    if (image == null) return;
    await _processFile(image.path);
  }

  Future<void> _pickPDF() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.single.path != null) {
      await _processFile(result.files.single.path!, isPdf: true);
    }
  }

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rechnung scannen')),
      body: Center(
        child: _isLoading 
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(AIService.apiKey != null ? 'KI analysiert Kassenbon...' : 'Scanne Text...'),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.receipt_long, size: 100, color: Colors.blueAccent),
                const SizedBox(height: 32),
                if (AIService.apiKey == null || AIService.apiKey!.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      'Tipp: Nutze einen Gemini API-Key in den Einstellungen für perfekte Ergebnisse!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
                    ),
                  ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Kamera öffnen'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Aus Galerie wählen'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _pickPDF,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF Datei hochladen'),
                ),
              ],
            ),
      ),
    );
  }
}
