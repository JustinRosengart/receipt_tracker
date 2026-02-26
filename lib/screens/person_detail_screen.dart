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
    final provider = Provider.of<ReceiptProvider>(context);
    final currentPerson = provider.persons.firstWhere((p) => p.id == widget.person.id, orElse: () => widget.person);

    return Scaffold(
      appBar: AppBar(
        title: Text(currentPerson.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'Guthaben verwalten',
            onPressed: () => _showBalanceManagementDialog(context, currentPerson),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final details = snapshot.data ?? [];
          Map<int, List<Map<String, dynamic>>> grouped = {};
          for (var row in details) {
            int rid = row['receiptId'];
            if (!grouped.containsKey(rid)) grouped[rid] = [];
            grouped[rid]!.add(row);
          }

          final receiptIds = grouped.keys.toList();
          final totalDebt = provider.debts[currentPerson.id] ?? 0.0;
          final balance = currentPerson.balance;
          final effectiveDebt = (totalDebt - balance).clamp(0.0, double.infinity);

          return Column(
            children: [
              Container(
                width: double.infinity,
                color: theme.colorScheme.primaryContainer.withOpacity(0.3),
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat(theme, 'Offen', '${totalDebt.toStringAsFixed(2)} €'),
                    _buildStat(theme, 'Guthaben', '${balance.toStringAsFixed(2)} €', color: Colors.green),
                    _buildStat(theme, 'Zu zahlen', '${effectiveDebt.toStringAsFixed(2)} €', isBold: true),
                  ],
                ),
              ),
              Expanded(
                child: details.isEmpty 
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long_outlined, size: 60, color: theme.colorScheme.outlineVariant),
                          const SizedBox(height: 16),
                          const Text('Noch keine Artikel zugeordnet.'),
                        ],
                      ),
                    )
                  : Stack(
                      children: [
                        ListView.builder(
                          padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: _selectedReceiptIds.isNotEmpty ? 240 : 16),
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

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    if (isSelected) {
                                      _selectedReceiptIds.remove(rid);
                                    } else {
                                      _selectedReceiptIds.add(rid);
                                    }
                                  });
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Card(
                                  elevation: 0,
                                  margin: EdgeInsets.zero,
                                  color: isAllPaid 
                                      ? theme.colorScheme.surfaceVariant.withOpacity(0.3) 
                                      : isSelected ? theme.colorScheme.primaryContainer.withOpacity(0.4) : theme.colorScheme.surfaceContainerLow,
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
                            );
                          },
                        ),
                        if (_selectedReceiptIds.isNotEmpty)
                          Positioned(
                            bottom: 16,
                            left: 16,
                            right: 16,
                            child: _buildBottomActions(theme, provider, currentPerson, grouped),
                          ),
                      ],
                    ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBottomActions(ThemeData theme, ReceiptProvider provider, Person person, Map<int, List<Map<String, dynamic>>> groupedData) {
    bool hasUnpaid = false;
    bool hasPaid = false;
    double selectedTotal = 0;

    for (var rid in _selectedReceiptIds) {
      final items = groupedData[rid]!;
      if (items.any((item) => item['isPaid'] == 0)) hasUnpaid = true;
      if (items.any((item) => item['isPaid'] == 1)) hasPaid = true;
      selectedTotal += items.fold(0, (sum, item) => sum + item['sharePrice']);
    }

    return Card(
      elevation: 8,
      shadowColor: Colors.black45,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_selectedReceiptIds.length} ausgewählt (${selectedTotal.toStringAsFixed(2)} €)', 
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (hasUnpaid)
                  ElevatedButton.icon(
                    onPressed: () => _updatePaymentStatus(provider, person.id!, true),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Bezahlt'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                if (hasPaid)
                  ElevatedButton.icon(
                    onPressed: () => _updatePaymentStatus(provider, person.id!, false),
                    icon: const Icon(Icons.replay),
                    label: const Text('Wieder öffnen'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primaryContainer,
                    ),
                  ),
                if (hasUnpaid)
                  ElevatedButton.icon(
                    onPressed: () => _paySelectedWithBalance(context, person, groupedData),
                    icon: const Icon(Icons.account_balance_wallet),
                    label: const Text('Von Guthaben'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondary,
                      foregroundColor: theme.colorScheme.onSecondary,
                    ),
                  ),
                ElevatedButton.icon(
                  onPressed: () => _shareMultipleReceipts(groupedData),
                  icon: const Icon(Icons.send),
                  label: const Text('Senden'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _deleteSelectedReceipts(provider),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Löschen'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.errorContainer,
                    foregroundColor: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _updatePaymentStatus(ReceiptProvider provider, int personId, bool paid) async {
    for (var rid in _selectedReceiptIds) {
      await provider.togglePaymentStatus(rid, personId, paid);
    }
    _refresh();
  }

  void _deleteSelectedReceipts(ReceiptProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_selectedReceiptIds.length} Belege löschen?'),
        content: const Text('Möchtest du die ausgewählten Belege komplett löschen? Dies betrifft alle zugeordneten Personen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Löschen', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      for (var rid in _selectedReceiptIds) {
        await provider.deleteReceipt(rid);
      }
      _refresh();
    }
  }

  void _paySelectedWithBalance(BuildContext context, Person person, Map<int, List<Map<String, dynamic>>> groupedData) async {
    double selectedTotal = 0;
    for (var rid in _selectedReceiptIds) {
      final items = groupedData[rid]!;
      selectedTotal += items.fold(0, (sum, item) => sum + item['sharePrice']);
    }

    if (person.balance < selectedTotal) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Guthaben nicht ausreichend'),
          content: Text('Das Guthaben (${person.balance.toStringAsFixed(2)} €) reicht nicht aus, um den vollen Betrag (${selectedTotal.toStringAsFixed(2)} €) zu decken. Möchtest du es trotzdem verrechnen? Das Guthaben wird auf 0 gesetzt.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Verrechnen')),
          ],
        ),
      );
      if (confirm != true) return;
    }

    final provider = Provider.of<ReceiptProvider>(context, listen: false);
    await provider.payReceiptsWithBalance(person.id!, _selectedReceiptIds.toList(), selectedTotal);
    
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${selectedTotal.toStringAsFixed(2)} € wurden vom Guthaben abgezogen.')),
      );
    }
    _refresh();
  }

  Widget _buildStat(ThemeData theme, String label, String value, {Color? color, bool isBold = false}) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
        Text(value, style: TextStyle(
          fontSize: 16, 
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          color: color ?? (isBold ? theme.colorScheme.primary : null),
        )),
      ],
    );
  }

  void _showBalanceManagementDialog(BuildContext context, Person person) {
    final controller = TextEditingController(text: person.balance.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Guthaben von ${person.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Hier kannst du das Guthaben direkt bearbeiten oder einen Betrag hinzufügen.'),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Aktuelles Guthaben (€)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _quickAmountButton(context, controller, 5),
                _quickAmountButton(context, controller, 10),
                _quickAmountButton(context, controller, 20),
                _quickAmountButton(context, controller, 50),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
          ElevatedButton(
            onPressed: () {
              final newBalance = double.tryParse(controller.text.replaceFirst(',', '.'));
              if (newBalance != null) {
                Provider.of<ReceiptProvider>(context, listen: false).updatePersonBalance(person.id!, newBalance);
                Navigator.pop(context);
              }
            }, 
            child: const Text('Speichern')
          ),
        ],
      ),
    );
  }

  Widget _quickAmountButton(BuildContext context, TextEditingController controller, double amount) {
    return InkWell(
      onTap: () {
        double current = double.tryParse(controller.text.replaceFirst(',', '.')) ?? 0;
        controller.text = (current + amount).toStringAsFixed(2);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('+$amount€', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSecondaryContainer, fontWeight: FontWeight.bold)),
      ),
    );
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
