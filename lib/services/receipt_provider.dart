import 'package:flutter/material.dart';
import '../models/person.dart';
import '../models/receipt.dart';
import '../models/receipt_item.dart';
import '../models/assignment.dart';
import 'database_service.dart';

class ReceiptProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService.instance;

  List<Person> _persons = [];
  List<Receipt> _receipts = [];
  Map<int, double> _debts = {};

  List<Person> get persons => _persons;
  List<Receipt> get receipts => _receipts;
  Map<int, double> get debts => _debts;

  ReceiptProvider() {
    loadAll();
  }

  Future<void> loadAll() async {
    _persons = await _dbService.getAllPersons();
    _receipts = await _dbService.getAllReceipts();
    await updateDebts();
    notifyListeners();
  }

  Future<void> updateDebts() async {
    for (var person in _persons) {
      if (person.id != null) {
        _debts[person.id!] = await _dbService.getDebtForPerson(person.id!);
      }
    }
  }

  Future<void> addPerson(String name, {String? groupName}) async {
    await _dbService.createPerson(Person(name: name, groupName: groupName));
    await loadAll();
  }

  Future<void> updatePerson(Person person) async {
    await _dbService.updatePerson(person);
    await loadAll();
  }

  Future<void> updatePersonBalance(int personId, double newBalance) async {
    final personIndex = _persons.indexWhere((p) => p.id == personId);
    if (personIndex != -1) {
      final updatedPerson = _persons[personIndex].copyWith(balance: newBalance);
      await _dbService.updatePerson(updatedPerson);
      await loadAll();
    }
  }

  Future<void> addBalance(int personId, double amount) async {
    final person = _persons.firstWhere((p) => p.id == personId);
    await updatePersonBalance(personId, person.balance + amount);
  }

  Future<void> payReceiptsWithBalance(int personId, List<int> receiptIds, double totalAmount) async {
    final person = _persons.firstWhere((p) => p.id == personId);
    
    // Update balance
    await updatePersonBalance(personId, person.balance - totalAmount);
    
    // Mark receipts as paid
    for (var rid in receiptIds) {
      await _dbService.markReceiptAsPaidForPerson(rid, personId, true);
    }
    await loadAll();
  }

  Future<void> deletePerson(int id) async {
    await _dbService.deletePerson(id);
    await loadAll();
  }

  Future<int> addReceipt(Receipt receipt, List<ReceiptItem> items, Map<int, List<Assignment>> assignments) async {
    final receiptId = await _dbService.createReceipt(receipt);
    
    for (var item in items) {
      await _dbService.createReceiptItem(ReceiptItem(
        receiptId: receiptId,
        name: item.name,
        price: item.price,
        quantity: item.quantity,
      ));
    }
    
    await loadAll();
    return receiptId;
  }

  Future<void> deleteReceipt(int receiptId) async {
    await _dbService.deleteReceipt(receiptId);
    await loadAll();
  }

  Future<void> togglePaymentStatus(int receiptId, int personId, bool paid) async {
    await _dbService.markReceiptAsPaidForPerson(receiptId, personId, paid);
    await loadAll();
  }

  Future<void> addFullReceipt(Receipt receipt, List<ReceiptItem> items, List<Assignment> assignments) async {
    final receiptId = await _dbService.createReceipt(receipt);
    
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final newItem = ReceiptItem(
        receiptId: receiptId,
        name: item.name,
        price: item.price,
        quantity: item.quantity,
      );
      final itemId = await _dbService.createReceiptItem(newItem);
      
      final itemAssignments = assignments.where((a) => a.itemId == i).toList();
      for (var assignment in itemAssignments) {
        await _dbService.createAssignment(Assignment(
          itemId: itemId,
          personId: assignment.personId,
          assignedQuantity: assignment.assignedQuantity,
        ));
      }
    }
    await loadAll();
  }
}
