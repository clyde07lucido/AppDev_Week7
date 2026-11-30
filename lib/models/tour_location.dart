/// A campus location shown in the Week 7 Smart Campus Tour Guide.
/// Location data is saved locally so it remains available offline.
class TourLocation {
  final String id;
  final String title;
  final String description;
  final bool synced;
  final bool bookmarked;
  final bool visited;
  final String? qrCode;
  final String? imagePath;
  final String operatingHours;

  const TourLocation({
    required this.id,
    required this.title,
    required this.description,
    this.synced = false,
    this.bookmarked = false,
    this.visited = false,
    this.qrCode,
    this.imagePath,
    this.operatingHours = 'Not specified in the laboratory guide.',
  });

  TourLocation copyWith({
    String? id,
    String? title,
    String? description,
    bool? synced,
    bool? bookmarked,
    bool? visited,
    String? qrCode,
    String? imagePath,
    String? operatingHours,
  }) {
    return TourLocation(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      synced: synced ?? this.synced,
      bookmarked: bookmarked ?? this.bookmarked,
      visited: visited ?? this.visited,
      qrCode: qrCode ?? this.qrCode,
      imagePath: imagePath ?? this.imagePath,
      operatingHours: operatingHours ?? this.operatingHours,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'synced': synced,
        'bookmarked': bookmarked,
        'visited': visited,
        'qrCode': qrCode,
        'imagePath': imagePath,
        'operatingHours': operatingHours,
      };

  factory TourLocation.fromJson(Map<String, dynamic> json) {
    return TourLocation(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? 'Campus location.',
      synced: json['synced'] as bool? ?? false,
      bookmarked: json['bookmarked'] as bool? ?? false,
      visited: json['visited'] as bool? ?? false,
      qrCode: json['qrCode'] as String?,
      imagePath: json['imagePath'] as String?,
      operatingHours: json['operatingHours'] as String? ??
          'Not specified in the laboratory guide.',
    );
  }
}
