/// One saved change in the phone's network connection state.
class ConnectivityLog {
  final String status;
  final DateTime timestamp;

  const ConnectivityLog({required this.status, required this.timestamp});

  Map<String, dynamic> toJson() => {
        'status': status,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ConnectivityLog.fromJson(Map<String, dynamic> json) {
    return ConnectivityLog(
      status: json['status'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
