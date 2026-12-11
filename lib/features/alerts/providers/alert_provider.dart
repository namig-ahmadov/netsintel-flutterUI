import 'dart:async';
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alert_model.dart';

class AlertProvider extends ChangeNotifier {
  final List<AlertModel> _alerts = [];
  final List<FlSpot> _trafficSpots = [];
  final List<FlSpot> _anomalySpots = [];
  double _timeCounter = 0;

  AlertModel? _selectedAlert;
  String _selectedFilter = 'ALL';
  String _nodeEndpoint = 'http://10.68.238.196:8000';
  String _llamaChatReply = '';
  bool _isLlamaThinking = false;

  double _cpuPercent = 0.0;
  double _cpuFreqGhz = 2.4;
  String _cpuStatus = 'CONNECTING...';
  bool _isNodeOnline = false;
  int _failedPolls = 0;

  bool _isFetching = false;

  Timer? _telemetryTimer;

  List<AlertModel> get alerts {
    if (_selectedFilter == 'ALL') return _alerts;
    return _alerts.where((a) => a.severity == _selectedFilter).toList();
  }

  List<AlertModel> get allAlerts => _alerts;
  AlertModel? get selectedAlert => _selectedAlert;
  String get selectedFilter => _selectedFilter;
  String get nodeEndpoint => _nodeEndpoint;
  List<FlSpot> get trafficSpots => _trafficSpots;
  List<FlSpot> get anomalySpots => _anomalySpots;
  String get llamaChatReply => _llamaChatReply;
  bool get isLlamaThinking => _isLlamaThinking;

  double get cpuPercent => _cpuPercent;
  double get cpuFreqGhz => _cpuFreqGhz;
  String get cpuStatus => _cpuStatus;
  bool get isNodeOnline => _isNodeOnline;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _nodeEndpoint =
        prefs.getString('node_endpoint') ?? 'http://10.68.238.196:8000';
    await _fetchAllRealData();
    _startTelemetryStream();
    notifyListeners();
  }

  Future<void> updateEndpoint(String newUrl) async {
    _nodeEndpoint = newUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('node_endpoint', newUrl);
    _failedPolls = 0;
    await _fetchAllRealData();
    notifyListeners();
  }

  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void selectAlert(AlertModel? alert) {
    _selectedAlert = alert;
    _llamaChatReply = '';
    notifyListeners();
  }

  Future<void> clearAllAlerts() async {
    try {
      final res = await http
          .delete(Uri.parse('$_nodeEndpoint/alerts'))
          .timeout(const Duration(seconds: 5));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        _alerts.clear();
        _selectedAlert = null;
        _llamaChatReply = '';
        notifyListeners();
      }
    } catch (_) {
      _alerts.clear();
      _selectedAlert = null;
      _llamaChatReply = '';
      notifyListeners();
    }
  }

  double _readDouble(Map<String, dynamic> json, List<String> keys,
      {double fallback = 0.0}) {
    for (final k in keys) {
      final v = json[k];
      if (v is num) return v.toDouble();
      if (v is String) {
        final parsed = double.tryParse(v);
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }

  String _readString(Map<String, dynamic> json, List<String> keys,
      {String fallback = ''}) {
    for (final k in keys) {
      final v = json[k];
      if (v != null) return v.toString();
    }
    return fallback;
  }

  void _appendSpot(double pps, double anomaly) {
    _timeCounter += 1;
    _trafficSpots.add(FlSpot(_timeCounter, pps));
    _anomalySpots.add(FlSpot(_timeCounter, anomaly));
    if (_trafficSpots.length > 30) {
      _trafficSpots.removeAt(0);
      _anomalySpots.removeAt(0);
    }
  }

  Future<void> _fetchAllRealData() async {
    if (_isFetching) return;
    _isFetching = true;

    bool telemetryOk = false;

    try {
      try {
        final alertsRes = await http
            .get(Uri.parse('$_nodeEndpoint/alerts?limit=50'))
            .timeout(const Duration(seconds: 8));

        if (alertsRes.statusCode == 200) {
          final data = jsonDecode(alertsRes.body);
          final List items = data['alerts'] ?? [];
          _alerts
            ..clear()
            ..addAll(items.map((e) => AlertModel.fromJson(e)));

          if (_selectedAlert != null &&
              !_alerts.any((a) => a.id == _selectedAlert!.id)) {
            _selectedAlert = null;
          }
        }
      } catch (_) {}

      try {
        final telRes = await http
            .get(Uri.parse('$_nodeEndpoint/telemetry'))
            .timeout(const Duration(seconds: 8));

        if (telRes.statusCode == 200) {
          final t = jsonDecode(telRes.body) as Map<String, dynamic>;

          final double pps =
              _readDouble(t, ['packetspersec', 'packets_per_sec', 'pps']);
          final double anomaly =
              _readDouble(t, ['anomalyscore', 'anomaly_score'], fallback: 0.1);

          _cpuPercent = _readDouble(t, ['cpupercent', 'cpu_percent', 'cpu'],
              fallback: 0.0);
          _cpuFreqGhz = _readDouble(t, ['cpufreqghz', 'cpu_freq_ghz', 'freq'],
              fallback: 2.4);
          _cpuStatus =
              _readString(t, ['cpustatus', 'cpu_status'], fallback: 'OPTIMAL');

          telemetryOk = true;
          _appendSpot(pps, anomaly);
        }
      } catch (_) {}
    } finally {
      if (telemetryOk) {
        _isNodeOnline = true;
        _failedPolls = 0;
      } else {
        // Чтобы график не «залипал», добавляем точку с последним известным значением
        final lastPps = _trafficSpots.isNotEmpty ? _trafficSpots.last.y : 0.0;
        final lastAnomaly =
            _anomalySpots.isNotEmpty ? _anomalySpots.last.y : 0.1;
        _appendSpot(lastPps, lastAnomaly);
        _handlePollFailure();
      }

      _isFetching = false;
      notifyListeners();
    }
  }

  void _handlePollFailure() {
    _failedPolls++;
    if (_failedPolls >= 5) {
      _isNodeOnline = false;
      _cpuStatus = 'OFFLINE';
    }
  }

  Future<void> askLlamaFollowUp(String question) async {
    if (question.trim().isEmpty || _selectedAlert == null) return;
    _isLlamaThinking = true;
    _llamaChatReply = '';
    notifyListeners();

    try {
      final res = await http
          .post(
            Uri.parse('$_nodeEndpoint/ask'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'alert_id': _selectedAlert!.id,
              'signature': _selectedAlert!.title,
              'description': _selectedAlert!.description,
              'question': question,
            }),
          )
          .timeout(const Duration(seconds: 180));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _llamaChatReply = data['reply'] ?? 'No reply from Llama.';
      } else {
        _llamaChatReply = 'Server error: ${res.statusCode}';
      }
    } catch (e) {
      _llamaChatReply = 'Failed to reach Llama: $e';
    }

    _isLlamaThinking = false;
    notifyListeners();
  }

  void _startTelemetryStream() {
    _telemetryTimer?.cancel();
    _telemetryTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      await _fetchAllRealData();
    });
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    super.dispose();
  }
}
