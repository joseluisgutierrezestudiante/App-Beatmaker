class ServerStatus {
  const ServerStatus({required this.status, this.version, this.checkedAt});

  factory ServerStatus.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] ?? json['state'];
    final status = rawStatus is String && rawStatus.isNotEmpty
        ? rawStatus
        : 'desconocido';

    final rawVersion = json['version'];
    final version = rawVersion is String && rawVersion.isNotEmpty
        ? rawVersion
        : null;

    final rawCheckedAt = json['checkedAt'] ?? json['timestamp'] ?? json['date'];
    final checkedAt = rawCheckedAt is String
        ? DateTime.tryParse(rawCheckedAt)?.toUtc()
        : null;

    return ServerStatus(status: status, version: version, checkedAt: checkedAt);
  }

  final String status;
  final String? version;
  final DateTime? checkedAt;

  bool get isOnline {
    final normalized = status.toLowerCase();
    return normalized == 'ok' || normalized == 'up' || normalized == 'online';
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'status': status,
      if (version != null) 'version': version,
      if (checkedAt != null) 'checkedAt': checkedAt!.toIso8601String(),
    };
  }
}
