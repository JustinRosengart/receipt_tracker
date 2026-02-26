import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/person.dart';
import '../services/receipt_provider.dart';
import '../services/ai_service.dart';
import 'scan_screen.dart';
import 'person_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Set<String>? _selectedGroups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt Tracker', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'KI-Einstellungen',
            onPressed: () => _showApiKeyDialog(context),
          ),
        ],
      ),
      body: Consumer<ReceiptProvider>(
        builder: (context, provider, child) {
          if (provider.persons.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 80, color: theme.colorScheme.outlineVariant),
                  const SizedBox(height: 16),
                  const Text('Füge zuerst Personen hinzu!'),
                ],
              ),
            );
          }

          // Group persons
          Map<String, List<Person>> groupedPersons = {};
          Set<String> allGroups = {};
          for (var person in provider.persons) {
            String group = person.groupName ?? 'Sonstige';
            allGroups.add(group);
            if (!groupedPersons.containsKey(group)) groupedPersons[group] = [];
            groupedPersons[group]!.add(person);
          }
          
          final sortedAllGroups = allGroups.toList()..sort();
          
          if (_selectedGroups == null) {
            _selectedGroups = Set.from(allGroups);
          }

          final displayedGroups = sortedAllGroups.where((g) => _selectedGroups!.contains(g)).toList();
          
          return Column(
            children: [
              if (sortedAllGroups.length > 1)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: sortedAllGroups.map((group) {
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
                        ),
                      );
                    }).toList(),
                  ),
                ),
              Expanded(
                child: displayedGroups.isEmpty
                  ? const Center(child: Text('Keine Gruppen ausgewählt.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: displayedGroups.length,
                      itemBuilder: (context, groupIndex) {
                        final groupName = displayedGroups[groupIndex];
                        final personsInGroup = groupedPersons[groupName]!;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4),
                              child: Text(
                                groupName.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            ...personsInGroup.map((person) {
                              final debt = provider.debts[person.id] ?? 0.0;
                              final balance = person.balance;
                              final finalDebt = (debt - balance).clamp(0.0, double.infinity);
                              
                              return Card(
                                elevation: 0,
                                color: theme.colorScheme.surfaceContainerLow,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(color: theme.colorScheme.outlineVariant, width: 0.5),
                                ),
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                  leading: CircleAvatar(
                                    backgroundColor: theme.colorScheme.primaryContainer,
                                    child: Text(person.name[0].toUpperCase(), style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                                  ),
                                  title: Text(person.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                  subtitle: balance > 0 
                                    ? Text('Guthaben: ${balance.toStringAsFixed(2)} €', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w500))
                                    : const Text('Klicken für Details'),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${finalDebt.toStringAsFixed(2)} €',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: finalDebt > 0 ? theme.colorScheme.primary : Colors.green,
                                        ),
                                      ),
                                      if (balance > 0 && debt > 0)
                                        Text('(${debt.toStringAsFixed(2)} € offen)', style: const TextStyle(fontSize: 10)),
                                    ],
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => PersonDetailScreen(person: person),
                                      ),
                                    );
                                  },
                                  onLongPress: () => _showAddBalanceDialog(context, person),
                                ),
                              );
                            }),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                    ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FloatingActionButton.small(
                heroTag: 'delete_person_fab',
                onPressed: () => _deletePersonDialog(context),
                tooltip: 'Person löschen',
                backgroundColor: theme.colorScheme.errorContainer,
                child: Icon(Icons.person_remove, color: theme.colorScheme.onErrorContainer),
              ),
              const SizedBox(width: 12),
              FloatingActionButton.small(
                heroTag: 'add_person_fab',
                onPressed: () => _addPersonDialog(context),
                tooltip: 'Person hinzufügen',
                child: const Icon(Icons.person_add),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FloatingActionButton.extended(
            heroTag: 'scan_receipt_fab',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ScanScreen()),
              );
            },
            icon: const Icon(Icons.camera_alt),
            label: const Text('Rechnung scannen'),
          ),
        ],
      ),
    );
  }

  void _showAddBalanceDialog(BuildContext context, Person person) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Guthaben für ${person.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Aktuelles Guthaben: ${person.balance.toStringAsFixed(2)} €'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Betrag hinzufügen (€)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.add),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
          TextButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.replaceFirst(',', '.'));
              if (amount != null && amount > 0) {
                Provider.of<ReceiptProvider>(context, listen: false).addBalance(person.id!, amount);
                Navigator.pop(context);
              }
            }, 
            child: const Text('Hinzufügen')
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.replaceFirst(',', '.'));
              if (amount != null) {
                Provider.of<ReceiptProvider>(context, listen: false).updatePersonBalance(person.id!, amount);
                Navigator.pop(context);
              }
            }, 
            child: const Text('Setzen')
          ),
        ],
      ),
    );
  }

  void _deletePersonDialog(BuildContext context) {
    final provider = Provider.of<ReceiptProvider>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Person löschen'),
        content: SizedBox(
          width: double.maxFinite,
          child: provider.persons.isEmpty 
            ? const Text('Keine Personen vorhanden.')
            : ListView.builder(
                shrinkWrap: true,
                itemCount: provider.persons.length,
                itemBuilder: (context, index) {
                  final person = provider.persons[index];
                  return ListTile(
                    title: Text(person.name),
                    trailing: const Icon(Icons.delete, color: Colors.red),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Wirklich löschen?'),
                          content: Text('Möchtest du ${person.name} wirklich löschen? Alle zugehörigen Schulden gehen verloren.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
                            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Löschen', style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        provider.deletePerson(person.id!);
                        Navigator.pop(context);
                      }
                    },
                  );
                },
              ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Schließen'),
          ),
        ],
      ),
    );
  }

  void _showApiKeyDialog(BuildContext context) {
    final controller = TextEditingController(text: AIService.apiKey);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gemini API-Key einrichten'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Hole dir einen kostenlosen Key auf Google AI Studio (aistudio.google.com).'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'API-Key',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
          ElevatedButton(
            onPressed: () async {
              await AIService.setApiKey(controller.text);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('API-Key gespeichert!')),
                );
              }
            },
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
  }

  void _addPersonDialog(BuildContext context) {
    final nameController = TextEditingController();
    final groupController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Neue Person'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: groupController,
              decoration: const InputDecoration(
                labelText: 'Gruppe (z.B. Arbeit, Familie)',
                border: OutlineInputBorder(),
                hintText: 'Optional',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                Provider.of<ReceiptProvider>(context, listen: false)
                    .addPerson(
                      nameController.text, 
                      groupName: groupController.text.isEmpty ? null : groupController.text
                    );
                Navigator.pop(context);
              }
            },
            child: const Text('Hinzufügen'),
          ),
        ],
      ),
    );
  }
}
