import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/receipt_item.dart';
import '../models/assignment.dart';
import '../models/receipt.dart';
import '../models/person.dart';
import '../services/receipt_provider.dart';

class ScanResultScreen extends StatefulWidget {
  final List<ReceiptItem> initialItems;
  final String shopName;
  final String? imagePath;

  const ScanResultScreen({
    super.key, 
    required this.initialItems, 
    this.shopName = 'Kassenbon',
    this.imagePath,
  });

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  late List<ReceiptItem> items;
  // Map: ItemIndex -> Map: PersonId -> Quantity
  Map<int, Map<int, int>> assignments = {};
  Set<String>? _selectedGroups;

  @override
  void initState() {
    super.initState();
    items = List.from(widget.initialItems);
    for (int i = 0; i < items.length; i++) {
      assignments[i] = {};
    }
  }

  void _addItem() {
    setState(() {
      items.add(ReceiptItem(receiptId: -1, name: 'Neuer Artikel', price: 0.0, quantity: 1));
      assignments[items.length - 1] = {};
    });
  }

  int _getTotalAssigned(int itemIndex) {
    int total = 0;
    assignments[itemIndex]?.values.forEach((qty) => total += qty);
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<ReceiptProvider>(context);
    final allPersons = provider.persons;
    
    // Group management
    Set<String> allGroups = allPersons.map((p) => p.groupName ?? 'Sonstige').toSet();
    final sortedGroups = allGroups.toList()..sort();
    
    if (_selectedGroups == null) {
      _selectedGroups = Set.from(allGroups);
    }

    final filteredPersons = allPersons.where((p) => _selectedGroups!.contains(p.groupName ?? 'Sonstige')).toList();

    double totalSum = items.fold(0, (sum, item) => sum + item.price);
    
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Artikel zuordnen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Gesamt: ${totalSum.toStringAsFixed(2)} €', 
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilledButton.icon(
              onPressed: () => _saveReceipt(context),
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Speichern'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (allGroups.length > 1)
            Container(
              color: theme.colorScheme.surface,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: sortedGroups.map((group) {
                    final isSelected = _selectedGroups!.contains(group);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: FilterChip(
                        label: Text(group),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedGroups!.add(group);
                            } else {
                              _selectedGroups!.remove(group);
                            }
                          });
                        },
                        selectedColor: theme.colorScheme.primaryContainer,
                        checkmarkColor: theme.colorScheme.primary,
                        visualDensity: VisualDensity.compact,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final totalAssigned = _getTotalAssigned(index);
                final hasMultiQuantity = item.quantity > 1;
                final unitPrice = item.price / item.quantity;
                
                return Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerLow,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: theme.colorScheme.outlineVariant, width: 0.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name, 
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                                  if (hasMultiQuantity)
                                    Text('${item.quantity} x ${unitPrice.toStringAsFixed(2)} € (Einzelpreis)',
                                      style: TextStyle(fontSize: 13, color: theme.colorScheme.secondary)),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('${item.price.toStringAsFixed(2)} €', 
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: theme.colorScheme.primary)),
                                if (hasMultiQuantity && totalAssigned < item.quantity)
                                  Text('Noch ${item.quantity - totalAssigned} offen',
                                    style: TextStyle(fontSize: 11, color: theme.colorScheme.error, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(width: 4),
                            PopupMenuButton(
                              icon: const Icon(Icons.more_vert, size: 20),
                              itemBuilder: (context) => [
                                const PopupMenuItem(value: 'edit', child: Text('Bearbeiten')),
                                const PopupMenuItem(value: 'delete', child: Text('Löschen', style: TextStyle(color: Colors.red))),
                              ],
                              onSelected: (val) {
                                if (val == 'edit') _editItemDialog(context, index);
                                if (val == 'delete') {
                                  setState(() {
                                    items.removeAt(index);
                                    assignments.remove(index);
                                    var newAssignments = <int, Map<int, int>>{};
                                    for (int i = 0; i < items.length; i++) {
                                      newAssignments[i] = assignments[i] ?? {};
                                    }
                                    assignments = newAssignments;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12.0),
                          child: Divider(height: 1),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 10,
                          children: filteredPersons.map((person) {
                            int assignedQty = assignments[index]?[person.id] ?? 0;
                            bool isAssigned = assignedQty > 0;
                            
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  if (!hasMultiQuantity) {
                                    // Einzige Auswahl-Logik: Nur eine Person möglich
                                    if (isAssigned) {
                                      assignments[index]![person.id!] = 0;
                                    } else {
                                      // Andere abwählen
                                      assignments[index] = {person.id!: 1};
                                    }
                                  } else {
                                    // Mengen-Logik: Mehrere Einheiten pro Person möglich
                                    if (totalAssigned < item.quantity) {
                                      // Wenn noch was frei ist: Immer um 1 erhöhen
                                      assignments[index]![person.id!] = assignedQty + 1;
                                    } else if (isAssigned) {
                                      // Wenn voll, aber Person hat was: Reset auf 0
                                      assignments[index]![person.id!] = 0;
                                    }
                                  }
                                });
                              },
                              onLongPress: () {
                                setState(() {
                                  assignments[index]![person.id!] = 0;
                                });
                              },
                              borderRadius: BorderRadius.circular(24),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isAssigned 
                                      ? theme.colorScheme.primaryContainer 
                                      : theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: isAssigned 
                                        ? theme.colorScheme.primary 
                                        : theme.colorScheme.outlineVariant,
                                    width: isAssigned ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(person.name, 
                                      style: TextStyle(
                                        color: isAssigned ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface,
                                        fontWeight: isAssigned ? FontWeight.bold : FontWeight.normal,
                                        fontSize: 14,
                                      )),
                                    if (isAssigned && hasMultiQuantity) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.primary,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text('$assignedQty', 
                                          style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_item_fab',
        onPressed: _addItem,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Artikel hinzufügen'),
      ),
    );
  }

  void _editItemDialog(BuildContext context, int index) {
    final nameController = TextEditingController(text: items[index].name);
    final priceController = TextEditingController(text: items[index].price.toString());
    final qtyController = TextEditingController(text: items[index].quantity.toString());
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Artikel bearbeiten'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: priceController, decoration: const InputDecoration(labelText: 'Gesamtpreis (€)'), keyboardType: TextInputType.number),
            TextField(controller: qtyController, decoration: const InputDecoration(labelText: 'Anzahl'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                items[index] = ReceiptItem(
                  receiptId: -1,
                  name: nameController.text,
                  price: double.tryParse(priceController.text) ?? items[index].price,
                  quantity: int.tryParse(qtyController.text) ?? items[index].quantity,
                );
              });
              Navigator.pop(context);
            },
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
  }

  void _saveReceipt(BuildContext context) async {
    final provider = Provider.of<ReceiptProvider>(context, listen: false);
    double total = items.fold(0, (sum, item) => sum + item.price);
    final receipt = Receipt(
      date: DateTime.now(),
      shopName: widget.shopName,
      totalAmount: total,
      imagePath: widget.imagePath,
    );

    List<Assignment> finalAssignments = [];
    for (int i = 0; i < items.length; i++) {
      assignments[i]?.forEach((personId, qty) {
        if (qty > 0) {
          finalAssignments.add(Assignment(
            itemId: i,
            personId: personId,
            assignedQuantity: qty,
          ));
        }
      });
    }
    
    await provider.addFullReceipt(receipt, items, finalAssignments);
    Navigator.popUntil(context, (route) => route.isFirst);
  }
}
