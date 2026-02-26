import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/person.dart';
import '../services/receipt_provider.dart';
import '../services/ai_service.dart';
import 'scan_screen.dart';
import 'person_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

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
          for (var person in provider.persons) {
            String group = person.groupName ?? 'Sonstige';
            if (!groupedPersons.containsKey(group)) groupedPersons[group] = [];
            groupedPersons[group]!.add(person);
          }
          
          final sortedGroups = groupedPersons.keys.toList()..sort();
          
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedGroups.length,
            itemBuilder: (context, groupIndex) {
              final groupName = sortedGroups[groupIndex];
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
                        subtitle: const Text('Klicken für Details'),
                        trailing: Text(
                          '${debt.toStringAsFixed(2)} €',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: debt > 0 ? theme.colorScheme.primary : Colors.green,
                          ),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PersonDetailScreen(person: person),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                ],
              );
            },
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
