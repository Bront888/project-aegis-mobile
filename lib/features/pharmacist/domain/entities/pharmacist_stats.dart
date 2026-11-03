/// One Lagos calendar day (`YYYY-MM-DD`) of orders.
class PharmacistDayStat {
  const PharmacistDayStat({
    required this.date,
    required this.orders,
    required this.delivered,
  });

  final String date;
  final int orders;
  final int delivered;
}

class PharmacistRevenueDay {
  const PharmacistRevenueDay({required this.date, required this.amountKobo});

  final String date;
  final int amountKobo;
}

class PharmacistStatusCount {
  const PharmacistStatusCount({required this.status, required this.count});

  final String status;
  final int count;
}

class PharmacistTopMedicine {
  const PharmacistTopMedicine({
    required this.medicineName,
    required this.orders,
    required this.quantity,
  });

  final String medicineName;
  final int orders;
  final int quantity;
}

/// Live work waiting on the pharmacist. Does not depend on the day range.
class PharmacistQueue {
  const PharmacistQueue({
    required this.pending,
    required this.processing,
    required this.readyForDelivery,
    required this.prescriptionsAwaitingReview,
  });

  final int pending;
  final int processing;
  final int readyForDelivery;
  final int prescriptionsAwaitingReview;

  int get total => pending + processing + readyForDelivery;
}

/// Result of `GET /pharmacist/stats`, scoped by the server to this
/// pharmacist's own pharmacy. Money is whole kobo.
class PharmacistStats {
  const PharmacistStats({
    required this.rangeDays,
    required this.totalOrders,
    required this.prescriptionOrders,
    required this.revenueKobo,
    required this.queue,
    required this.statusBreakdown,
    required this.ordersPerDay,
    required this.revenuePerDay,
    required this.topMedicines,
  });

  final int rangeDays;
  final int totalOrders;
  final int prescriptionOrders;
  final int revenueKobo;
  final PharmacistQueue queue;
  final List<PharmacistStatusCount> statusBreakdown;
  final List<PharmacistDayStat> ordersPerDay;
  final List<PharmacistRevenueDay> revenuePerDay;
  final List<PharmacistTopMedicine> topMedicines;
}
