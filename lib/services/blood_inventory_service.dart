import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tabib/models/blood_inventory_model.dart';

class BloodInventoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Blood groups
  static const List<String> bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
  
  // Initialize blood inventory with default stock levels
  Future<void> initializeBloodInventory() async {
    try {
      final inventoryRef = _firestore.collection('blood_inventory').doc('stock');
      final doc = await inventoryRef.get();
      
      if (!doc.exists) {
        // Create initial inventory
        final initialStock = <String, Map<String, dynamic>>{};
        
        for (String bloodGroup in bloodGroups) {
          initialStock[bloodGroup] = {
            'available': 0.0,
            'reserved': 0.0,
            'total': 0.0,
            'lastUpdated': FieldValue.serverTimestamp(),
          };
        }
        
        await inventoryRef.set({
          'bloodGroups': initialStock,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        
        print('✅ Blood inventory initialized');
      }
    } catch (e) {
      print('❌ Error initializing blood inventory: $e');
      throw Exception('Failed to initialize blood inventory: $e');
    }
  }
  
  // Get current blood inventory
  Future<BloodInventory> getBloodInventory() async {
    try {
      final doc = await _firestore.collection('blood_inventory').doc('stock').get();
      
      if (!doc.exists) {
        await initializeBloodInventory();
        return BloodInventory.fromJson({});
      }
      
      return BloodInventory.fromJson(doc.data()!);
    } catch (e) {
      print('❌ Error getting blood inventory: $e');
      throw Exception('Failed to get blood inventory: $e');
    }
  }
  
  // Add blood to inventory (when blood receipt is confirmed by manager)
  Future<void> addBloodToInventory({
    required String bloodGroup,
    required double amount,
    required String donorId,
    required String transactionId,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final inventoryRef = _firestore.collection('blood_inventory').doc('stock');
        final inventoryDoc = await transaction.get(inventoryRef);
        
        if (!inventoryDoc.exists) {
          await initializeBloodInventory();
          return;
        }
        
        final data = inventoryDoc.data()!;
        final bloodGroups = data['bloodGroups'] as Map<String, dynamic>;
        
        if (bloodGroups.containsKey(bloodGroup)) {
          final currentStock = bloodGroups[bloodGroup] as Map<String, dynamic>;
          final newAvailable = (currentStock['available'] ?? 0.0) + amount;
          final newTotal = (currentStock['total'] ?? 0.0) + amount;
          
          bloodGroups[bloodGroup] = {
            'available': newAvailable,
            'reserved': currentStock['reserved'] ?? 0.0,
            'total': newTotal,
            'lastUpdated': FieldValue.serverTimestamp(),
          };
          
          transaction.update(inventoryRef, {
            'bloodGroups': bloodGroups,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
          
          // Record the transaction
          await _recordBloodTransaction(
            type: 'donation',
            bloodGroup: bloodGroup,
            amount: amount,
            donorId: donorId,
            transactionId: transactionId,
          );
        }
      });
      
      print('✅ Blood added to inventory: $amount L of $bloodGroup');
    } catch (e) {
      print('❌ Error adding blood to inventory: $e');
      throw Exception('Failed to add blood to inventory: $e');
    }
  }
  
  // Remove blood from inventory (when request is approved)
  Future<void> removeBloodFromInventory({
    required String bloodGroup,
    required double amount,
    required String requestId,
    required double pricePerLiter,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final inventoryRef = _firestore.collection('blood_inventory').doc('stock');
        final inventoryDoc = await transaction.get(inventoryRef);
        
        if (!inventoryDoc.exists) {
          throw Exception('Blood inventory not found');
        }
        
        final data = inventoryDoc.data()!;
        final bloodGroups = data['bloodGroups'] as Map<String, dynamic>;
        
        if (bloodGroups.containsKey(bloodGroup)) {
          final currentStock = bloodGroups[bloodGroup] as Map<String, dynamic>;
          final available = (currentStock['available'] ?? 0.0).toDouble();
          
          if (available < amount) {
            throw Exception('Insufficient blood stock for $bloodGroup');
          }
          
          final newAvailable = available - amount;
          final newTotal = (currentStock['total'] ?? 0.0) - amount;
          
          bloodGroups[bloodGroup] = {
            'available': newAvailable,
            'reserved': currentStock['reserved'] ?? 0.0,
            'total': newTotal,
            'lastUpdated': FieldValue.serverTimestamp(),
          };
          
          transaction.update(inventoryRef, {
            'bloodGroups': bloodGroups,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
          
          // Record the transaction and generate revenue
          await _recordBloodTransaction(
            type: 'request',
            bloodGroup: bloodGroup,
            amount: amount,
            requestId: requestId,
            pricePerLiter: pricePerLiter,
          );
        }
      });
      
      print('✅ Blood removed from inventory: $amount L of $bloodGroup');
    } catch (e) {
      print('❌ Error removing blood from inventory: $e');
      throw Exception('Failed to remove blood from inventory: $e');
    }
  }
  
  // Record blood transaction
  Future<void> _recordBloodTransaction({
    required String type,
    required String bloodGroup,
    required double amount,
    String? donorId,
    String? requestId,
    String? transactionId,
    double? pricePerLiter,
  }) async {
    try {
      final transactionData = {
        'type': type, // 'donation' or 'request'
        'bloodGroup': bloodGroup,
        'amount': amount,
        'timestamp': FieldValue.serverTimestamp(),
        'donorId': donorId,
        'requestId': requestId,
        'transactionId': transactionId ?? _firestore.collection('blood_transactions').doc().id,
      };
      
      if (type == 'request' && pricePerLiter != null) {
        transactionData['pricePerLiter'] = pricePerLiter;
        transactionData['totalRevenue'] = amount * pricePerLiter;
        
        // Update blood revenue
        await _updateBloodRevenue(amount * pricePerLiter);
      }
      
      await _firestore.collection('blood_transactions').add(transactionData);
      
      print('✅ Blood transaction recorded: $type - $amount L of $bloodGroup');
    } catch (e) {
      print('❌ Error recording blood transaction: $e');
      throw Exception('Failed to record blood transaction: $e');
    }
  }
  
  // Update blood revenue
  Future<void> _updateBloodRevenue(double revenue) async {
    try {
      final revenueRef = _firestore.collection('blood_revenue').doc('total');
      
      await revenueRef.set({
        'totalRevenue': FieldValue.increment(revenue),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      print('✅ Blood revenue updated: +\$${revenue.toStringAsFixed(2)}');
    } catch (e) {
      print('❌ Error updating blood revenue: $e');
      throw Exception('Failed to update blood revenue: $e');
    }
  }
  
  // Get blood transactions
  Future<List<BloodTransaction>> getBloodTransactions({
    String? type,
    String? bloodGroup,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      // Query only by timestamp to avoid composite index requirement
      Query query = _firestore.collection('blood_transactions')
          .orderBy('timestamp', descending: true);
      
      final snapshot = await query.get();
      
      List<BloodTransaction> transactions = [];
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        
        // Client-side filtering for all parameters to avoid index requirements
        if (type != null && data['type'] != type) continue;
        if (bloodGroup != null && data['bloodGroup'] != bloodGroup) continue;
        if (startDate != null && timestamp.isBefore(startDate)) continue;
        if (endDate != null && timestamp.isAfter(endDate)) continue;
        
        transactions.add(BloodTransaction.fromJson(data, doc.id));
      }
      
      return transactions;
    } catch (e) {
      print('❌ Error getting blood transactions: $e');
      throw Exception('Failed to get blood transactions: $e');
    }
  }
  
  // Get blood revenue summary
  Future<BloodRevenueSummary> getBloodRevenueSummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final transactions = await getBloodTransactions(
        startDate: startDate,
        endDate: endDate,
      );
      
      double totalRevenue = 0;
      double totalBloodSold = 0;
      final bloodGroupRevenue = <String, double>{};
      final dailyRevenue = <DateTime, double>{};
      final monthlyRevenue = <DateTime, double>{};
      
      // Filter for request transactions only (client-side)
      final requestTransactions = transactions.where((t) => t.type == 'request').toList();
      
      for (var transaction in requestTransactions) {
        totalRevenue += transaction.totalRevenue ?? 0;
        totalBloodSold += transaction.amount;
        
        // Group by blood type
        bloodGroupRevenue[transaction.bloodGroup] = 
            (bloodGroupRevenue[transaction.bloodGroup] ?? 0) + (transaction.totalRevenue ?? 0);
        
        // Group by day
        final day = DateTime(
          transaction.timestamp.year,
          transaction.timestamp.month,
          transaction.timestamp.day,
        );
        dailyRevenue[day] = (dailyRevenue[day] ?? 0) + (transaction.totalRevenue ?? 0);
        
        // Group by month
        final month = DateTime(
          transaction.timestamp.year,
          transaction.timestamp.month,
        );
        monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + (transaction.totalRevenue ?? 0);
      }
      
      return BloodRevenueSummary(
        totalRevenue: totalRevenue,
        totalBloodSold: totalBloodSold,
        bloodGroupRevenue: bloodGroupRevenue,
        dailyRevenue: dailyRevenue,
        monthlyRevenue: monthlyRevenue,
      );
    } catch (e) {
      print('❌ Error getting blood revenue summary: $e');
      throw Exception('Failed to get blood revenue summary: $e');
    }
  }
  
  // Check blood availability
  Future<bool> checkBloodAvailability(String bloodGroup, double amount) async {
    try {
      final inventory = await getBloodInventory();
      final bloodGroupData = inventory.bloodGroups[bloodGroup];
      
      if (bloodGroupData == null) return false;
      
      return bloodGroupData.available >= amount;
    } catch (e) {
      print('❌ Error checking blood availability: $e');
      return false;
    }
  }
  
  // Get low stock alerts
  Future<List<String>> getLowStockAlerts({double threshold = 5.0}) async {
    try {
      final inventory = await getBloodInventory();
      List<String> lowStockGroups = [];
      
      for (String bloodGroup in bloodGroups) {
        final bloodGroupData = inventory.bloodGroups[bloodGroup];
        if (bloodGroupData != null && bloodGroupData.available < threshold) {
          lowStockGroups.add(bloodGroup);
        }
      }
      
      return lowStockGroups;
    } catch (e) {
      print('❌ Error getting low stock alerts: $e');
      return [];
    }
  }
}
