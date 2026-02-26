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

  Future<void> deletePerson(int id) async {
    await _dbService.deletePerson(id);
    await loadAll();
  }

  Future<int> addReceipt(Receipt receipt, List<ReceiptItem> items, Map<int, List<Assignment>> assignments) async {
    final receiptId = await _dbService.createReceipt(receipt);
    
    for (var item in items) {
      final itemId = await _dbService.createReceiptItem(ReceiptItem(
        receiptId: receiptId,
        name: item.name,
        price: item.price,
        quantity: item.quantity,
      ));
      
      if (assignments.containsKey(item.id)) { // Note: itemId might need careful handling since item.id is null initially
        // This logic needs to be refined for the UI flow
      }
    }
    
    await loadAll();
    return receiptId;
  }

  // Simplified version for now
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
      
      // Find assignments where itemId matches the original index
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
