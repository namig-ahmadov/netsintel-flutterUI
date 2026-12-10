class AlertModel {
  final String id;
  final String title;
  final String severity;
  final String description;
  final String aiSuggestion;
  final double anomalyScore;
  final String timestamp;

  AlertModel({
    required this.id,
    required this.title,
    required this.severity,
    required this.description,
    required this.aiSuggestion,
    required this.anomalyScore,
    required this.timestamp,
  });

  static String _severityFromSnort(dynamic raw) {
    if (raw is String) {
      final s = raw.toUpperCase();
      if (s == 'CRITICAL' || s == 'WARNING' || s == 'INFO') return s;
      final n = int.tryParse(raw);
      if (n != null) return _severityFromSnort(n);
      return 'INFO';
    }
    if (raw is num) {
      switch (raw.toInt()) {
        case 1:
          return 'CRITICAL';
        case 2:
          return 'WARNING';
        default:
          return 'INFO';
      }
    }
    return 'INFO';
  }

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId?.toString() ?? 'ALRT-000';

    final title =
        (json['title'] ?? json['signature'] ?? 'Unknown Event').toString();

    String description;
    if (json['description'] != null) {
      description = json['description'].toString();
    } else {
      final src = json['src_ip'] ?? '-';
      final dst = json['dst_ip'] ?? '-';
      final proto = json['proto'] ?? '-';
      final iface = json['iface'] ?? '-';
      description = '[$proto] $src -> $dst on $iface';
    }

    return AlertModel(
      id: id,
      title: title,
      severity: _severityFromSnort(json['severity']),
      description: description,
      aiSuggestion: (json['ai_suggestion'] ?? 'Local Qwen analysis pending...')
          .toString(),
      anomalyScore: (json['anomaly_score'] is num)
          ? (json['anomaly_score'] as num).toDouble()
          : 0.5,
      timestamp: (json['timestamp'] ?? '').toString(),
    );
  }
}
