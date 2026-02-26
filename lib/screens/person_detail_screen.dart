import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/person.dart';
import '../services/database_service.dart';
import '../services/receipt_provider.dart';

class PersonDetailScreen extends StatefulWidget {
  final Person person;

  const PersonDetailScreen({super.key, required this.person});

  @override
  State<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends State<PersonDetailScreen> {
  late Future<List<Map<String, dynamic>>> _detailsFuture;
  final Set<int> _selectedReceiptIds = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _selectedReceiptIds.clear();
      _detailsFuture = DatabaseService.instance.getDetailedDebtForPerson(widget.person.id!);
    });
  }

  Future<void> _shareMultipleReceipts(Map<int, List<Map<String, dynamic>>> groupedData) async {
    if (_selectedReceiptIds.isEmpty) return;

    String message = 'Hallo ${widget.person.name},\n\nhier sind die gesammelten Abrechnungen:\n\n';
    List<XFile> filesToShare = [];
    double grandTotal = 0;

    for (var rid in _selectedReceiptIds) {
      final items = groupedData[rid]!;
      final firstItem = items.first;
      final date = DateTime.parse(firstItem['date']);
      final shopName = firstItem['shopName'];
      final imagePath = firstItem['imagePath'];
      double receiptTotal = items.fold(0, (sum, item) => sum + item['sharePrice']);
      grandTotal += receiptTotal;

      message += '--- $shopName (${DateFormat('dd.MM.yyyy').format(date)}) ---\n';
      for (var item in items) {
        message += '• ${item['assignedQuantity']}x ${item['itemName']}: ${(item['sharePrice'] as double).toStringAsFixed(2)} €\n';
      }
      message += '*Summe: ${receiptTotal.toStringAsFixed(2)} €*\n\n';

      if (imagePath != null && await File(imagePath).exists()) {
        filesToShare.add(XFile(imagePath));
      }
    }

    message += '---------------------------\n';
    message += '*GESAMTBETRAG: ${grandTotal.toStringAsFixed(2)} €*\n\nTracked with Receipt Tracker 🧾';

    if (filesToShare.isNotEmpty) {
      await Share.shareXFiles(filesToShare, text: message);
    } else {
      await Share.share(message);
    }
  }

  Future<void> _shareToWhatsApp(Map<String, dynamic> firstItem, List<Map<String, dynamic>> items, double total) async {
    final date = DateTime.parse(firstItem['date']);
    final shopName = firstItem['shopName'];
    final imagePath = firstItem['imagePath'];

    String message = 'Hallo ${widget.person.name},\n\nhier ist die Abrechnung für unseren Einkauf bei *$shopName* am ${DateFormat('dd.MM.yyyy').format(date)}:\n\n';
    
    for (var item in items) {
      message += '• ${item['assignedQuantity']}x ${item['itemName']}: ${(item['sharePrice'] as double).toStringAsFixed(2)} €\n';
    }
    
    message += '\n*Gesamtbetrag: ${total.toStringAsFixed(2)} €*\n\nTracked with Receipt Tracker 🧾';

    if (imagePath != null && await File(imagePath).exists()) {
      await Share.shareXFiles(
        [XFile(imagePath)],
        text: message,
      );
    } else {
      await Share.share(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<ReceiptProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('Schulden von ${widget.person.name}'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 60, color: theme.colorScheme.outlineVariant),
                  const SizedBox(height: 16),
                  const Text('Noch keine Artikel zugeordnet.'),
                ],
              ),
            );
          }

          final details = snapshot.data!;
          Map<int, List<Map<String, dynamic>>> grouped = {};
          for (var row in details) {
            int rid = row['receiptId'];
            if (!grouped.containsKey(rid)) grouped[rid] = [];
            grouped[rid]!.add(row);
          }

          final receiptIds = grouped.keys.toList();

          return Stack(
            children: [
              ListView.builder(
                padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: _selectedReceiptIds.isNotEmpty ? 80 : 16),
                itemCount: receiptIds.length,
                itemBuilder: (context, index) {
                  final rid = receiptIds[index];
                  final items = grouped[rid]!;
                  final firstItem = items.first;
                  final date = DateTime.parse(firstItem['date']);
                  final shopName = firstItem['shopName'];
                  final imagePath = firstItem['imagePath'];
                  final isAllPaid = items.every((item) => item['isPaid'] == 1);
                  final isSelected = _selectedReceiptIds.contains(rid);
                  
                  double receiptTotal = items.fold(0, (sum, item) => sum + item['sharePrice']);

                  return Row(
                    children: [
                      if (!isAllPaid)
                        Checkbox(
                          value: isSelected, 
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedReceiptIds.add(rid);
                              } else {
                                _selectedReceiptIds.remove(rid);
                              }
                            });
                          }
                        ),
                      Expanded(
                        child: Card(
                          elevation: 0,
                          color: isAllPaid 
                              ? theme.colorScheme.surfaceVariant.withOpacity(0.3) 
                              : isSelected ? theme.colorScheme.primaryContainer.withOpacity(0.2) : theme.colorScheme.surfaceContainerLow,
                          margin: const EdgeInsets.only(bottom: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isAllPaid ? Colors.green.withOpacity(0.3) : isSelected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant, 
                              width: isSelected ? 2 : 0.5
                            ),
                          ),
                          child: Opacity(
                            opacity: isAllPaid ? 0.7 : 1.0,
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(shopName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                            Text(DateFormat('dd.MM.yyyy HH:mm').format(date), 
                                              style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                      if (!isSelected)
                                        IconButton(
                                          icon: const Icon(Icons.share, color: Colors.green),
                                          tooltip: 'Per WhatsApp teilen',
                                          onPressed: () => _shareToWhatsApp(firstItem, items, receiptTotal),
                                        ),
                                      if (imagePath != null)
                                        IconButton(
                                          icon: const Icon(Icons.image_outlined, color: Colors.blueAccent),
                                          onPressed: () => _showImageDialog(context, imagePath),
                                        ),
                                      PopupMenuButton(
                                        itemBuilder: (context) => [
                                          PopupMenuItem(
                                            value: 'pay',
                                            child: Text(isAllPaid ? 'Als offen markieren' : 'Als bezahlt markieren'),
                                          ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Beleg löschen', style: TextStyle(color: Colors.red)),
                                          ),
                                        ],
                                        onSelected: (val) async {
                                          if (val == 'pay') {
                                            await provider.togglePaymentStatus(rid, widget.person.id!, !isAllPaid);
                                            _refresh();
                                          } else if (val == 'delete') {
                                            final confirm = await _showDeleteConfirm(context);
                                            if (confirm) {
                                              await provider.deleteReceipt(rid);
                                              _refresh();
                                            }
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  ...items.map((item) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8.0),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${item['assignedQuantity']}x ${item['itemName']}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                decoration: item['isPaid'] == 1 ? TextDecoration.lineThrough : null,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${(item['sharePrice'] as double).toStringAsFixed(2)} €',
                                            style: const TextStyle(fontWeight: FontWeight.w500),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                  const Divider(height: 24),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(isAllPaid ? 'Bezahlt' : 'Summe für diesen Bon', 
                                        style: TextStyle(fontWeight: FontWeight.bold, color: isAllPaid ? Colors.green : null)),
                                      Text(
                                        '${receiptTotal.toStringAsFixed(2)} €',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold, 
                                          color: isAllPaid ? Colors.green : theme.colorScheme.primary, 
                                          fontSize: 16
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (_selectedReceiptIds.isNotEmpty)
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: FloatingActionButton.extended(
                    heroTag: 'share_multiple_fab',
                    onPressed: () => _shareMultipleReceipts(grouped),
                    label: Text('${_selectedReceiptIds.length} Belege bündeln & senden'),
                    icon: const Icon(Icons.send),
                    backgroundColor: Colors.green,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<bool> _showDeleteConfirm(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Beleg löschen?'),
        content: const Text('Möchtest du diesen Beleg komplett löschen? Dies betrifft alle zugeordneten Personen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Löschen', style: TextStyle(color: Colors.red))),
        ],
      ),
    ) ?? false;
  }

  void _showImageDialog(BuildContext context, String imagePath) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(10),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: Image.file(File(imagePath), fit: BoxFit.contain),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
