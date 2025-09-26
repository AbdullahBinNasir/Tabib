import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tabib/services/blood_inventory_service.dart';

class BloodInventory {
  final Map<String, BloodGroupStock> bloodGroups;
  final DateTime lastUpdated;
  
  BloodInventory({
    required this.bloodGroups,
    required this.lastUpdated,
  });
  
  factory BloodInventory.fromJson(Map<String, dynamic> json) {
    final bloodGroupsData = json['bloodGroups'] as Map<String, dynamic>? ?? {};
    final bloodGroups = <String, BloodGroupStock>{};
    
    for (String bloodGroup in BloodInventoryService.bloodGroups) {
      final groupData = bloodGroupsData[bloodGroup] as Map<String, dynamic>?;
      if (groupData != null) {
        bloodGroups[bloodGroup] = BloodGroupStock.fromJson(groupData);
      } else {
        bloodGroups[bloodGroup] = BloodGroupStock(
          available: 0.0,
          reserved: 0.0,
          total: 0.0,
          lastUpdated: DateTime.now(),
        );
      }
    }
    
    return BloodInventory(
      bloodGroups: bloodGroups,
      lastUpdated: json['lastUpdated'] != null 
          ? (json['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  
  Map<String, dynamic> toJson() {
    final bloodGroupsData = <String, dynamic>{};
    for (var entry in bloodGroups.entries) {
      bloodGroupsData[entry.key] = entry.value.toJson();
    }
    
    return {
      'bloodGroups': bloodGroupsData,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
  
  double get totalBloodAvailable {
    return bloodGroups.values.fold(0.0, (total, stock) => total + stock.available);
  }
  
  double get totalBloodReserved {
    return bloodGroups.values.fold(0.0, (total, stock) => total + stock.reserved);
  }
  
  double get totalBloodInStock {
    return bloodGroups.values.fold(0.0, (total, stock) => total + stock.total);
  }
}

class BloodGroupStock {
  final double available;
  final double reserved;
  final double total;
  final DateTime lastUpdated;
  
  BloodGroupStock({
    required this.available,
    required this.reserved,
    required this.total,
    required this.lastUpdated,
  });
  
  factory BloodGroupStock.fromJson(Map<String, dynamic> json) {
    return BloodGroupStock(
      available: (json['available'] ?? 0.0).toDouble(),
      reserved: (json['reserved'] ?? 0.0).toDouble(),
      total: (json['total'] ?? 0.0).toDouble(),
      lastUpdated: json['lastUpdated'] != null 
          ? (json['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'available': available,
      'reserved': reserved,
      'total': total,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

class BloodTransaction {
  final String id;
  final String type; // 'donation' or 'request'
  final String bloodGroup;
  final double amount;
  final DateTime timestamp;
  final String? donorId;
  final String? requestId;
  final String? transactionId;
  final double? pricePerLiter;
  final double? totalRevenue;
  
  BloodTransaction({
    required this.id,
    required this.type,
    required this.bloodGroup,
    required this.amount,
    required this.timestamp,
    this.donorId,
    this.requestId,
    this.transactionId,
    this.pricePerLiter,
    this.totalRevenue,
  });
  
  factory BloodTransaction.fromJson(Map<String, dynamic> json, String id) {
    return BloodTransaction(
      id: id,
      type: json['type'] ?? '',
      bloodGroup: json['bloodGroup'] ?? '',
      amount: (json['amount'] ?? 0.0).toDouble(),
      timestamp: (json['timestamp'] as Timestamp).toDate(),
      donorId: json['donorId'],
      requestId: json['requestId'],
      transactionId: json['transactionId'],
      pricePerLiter: json['pricePerLiter']?.toDouble(),
      totalRevenue: json['totalRevenue']?.toDouble(),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'bloodGroup': bloodGroup,
      'amount': amount,
      'timestamp': Timestamp.fromDate(timestamp),
      'donorId': donorId,
      'requestId': requestId,
      'transactionId': transactionId,
      'pricePerLiter': pricePerLiter,
      'totalRevenue': totalRevenue,
    };
  }
}

class BloodRevenueSummary {
  final double totalRevenue;
  final double totalBloodSold;
  final Map<String, double> bloodGroupRevenue;
  final Map<DateTime, double> dailyRevenue;
  final Map<DateTime, double> monthlyRevenue;
  
  BloodRevenueSummary({
    required this.totalRevenue,
    required this.totalBloodSold,
    required this.bloodGroupRevenue,
    required this.dailyRevenue,
    required this.monthlyRevenue,
  });
}
