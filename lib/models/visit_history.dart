/// A locally recorded campus visit. Unsynced visits stay in the offline queue.
class VisitHistory {
  final String id;
  final String location;
  final DateTime visitDate;
  final bool synced;

  const VisitHistory({
    required this.id,
    required this.location,
    required this.visitDate,
    this.synced = false,
  });

  VisitHistory copyWith({
    String? id,
    String? location,
    DateTime? visitDate,
    bool? synced,
  }) {
    return VisitHistory(
      id: id ?? this.id,
      location: location ?? this.location,
      visitDate: visitDate ?? this.visitDate,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'location': location,
        'visitDate': visitDate.toIso8601String(),
        'synced': synced,
      };

  factory VisitHistory.fromJson(Map<String, dynamic> json) {
    return VisitHistory(
      id: json['id'] as String,
      location: json['location'] as String,
      visitDate: DateTime.parse(json['visitDate'] as String),
      synced: json['synced'] as bool? ?? false,
    );
  }
}
