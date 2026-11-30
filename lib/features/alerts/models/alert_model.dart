class AlertModel {
  final String id;
  final String title;
  final String severity; // CRITICAL, WARNING, INFO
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

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['id'] ?? 'ALRT-000',
      title: json['title'] ?? 'Unknown Event',
      severity: json['severity'] ?? 'INFO',
      description: json['description'] ?? 'No raw log data available.',
      aiSuggestion: json['ai_suggestion'] ?? 'Local Llama analysis pending...',
      anomalyScore: (json['anomaly_score'] ?? 0.5).toDouble(),
      timestamp: json['timestamp'] ?? '',
    );
  }
}
