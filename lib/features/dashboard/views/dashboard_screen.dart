import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../alerts/models/alert_model.dart';
import '../../alerts/providers/alert_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showEndpointDialog(BuildContext context, AlertProvider provider) {
    final controller = TextEditingController(text: provider.nodeEndpoint);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.settings_ethernet, color: Colors.blueAccent),
            SizedBox(width: 8),
            Text('Node API Endpoint'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Configure Raspberry Pi 5 / Edge NIDS IP address:',
                style: TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Base URL',
                hintText: 'http://192.168.1.50:8000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              provider.updateEndpoint(controller.text.trim());
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content:
                        Text('Endpoint updated to ${controller.text.trim()}')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearLogs(
      BuildContext context, AlertProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('Clear Alert Logs?'),
          ],
        ),
        content: const Text(
          'This will permanently delete all recorded Snort alerts from the Raspberry Pi 5 database.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await provider.clearAllAlerts();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All alert logs cleared')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AlertProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Color(0xFF38BDF8)),
              SizedBox(width: 10),
              Text('NetSentinel AI NIDS',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: provider.allAlerts.isEmpty
                  ? null
                  : () => _confirmClearLogs(context, provider),
              icon: Icon(
                Icons.delete_sweep_outlined,
                size: 18,
                color:
                    provider.allAlerts.isEmpty ? Colors.grey : Colors.redAccent,
              ),
              label: Text(
                'Clear Logs',
                style: TextStyle(
                  color: provider.allAlerts.isEmpty
                      ? Colors.grey
                      : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Configure Edge Node IP',
              onPressed: () => _showEndpointDialog(context, provider),
            ),
            const SizedBox(width: 8),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(
                  icon: Icon(Icons.warning_amber_rounded),
                  text: 'Threat Feed & AI'),
              Tab(
                  icon: Icon(Icons.show_chart),
                  text: 'Live Traffic & Anomaly Graphs'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            IncidentsTab(),
            MetricsTab(),
          ],
        ),
      ),
    );
  }
}

class IncidentsTab extends StatelessWidget {
  const IncidentsTab({super.key});

  void _showMobileModal(BuildContext context, AlertModel alert) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.80,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[600],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: IncidentDetailsContent(alert: alert)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alertProvider = context.watch<AlertProvider>();
    final allAlerts = alertProvider.allAlerts;
    final filteredAlerts = alertProvider.alerts;
    final selected = alertProvider.selectedAlert;

    final criticalCount =
        allAlerts.where((a) => a.severity == 'CRITICAL').length;
    final warningCount = allAlerts.where((a) => a.severity == 'WARNING').length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideScreen = constraints.maxWidth >= 850;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: GridView.count(
                crossAxisCount: isWideScreen ? 4 : 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: isWideScreen ? 2.8 : 2.4,
                children: [
                  StatusCard(
                      title: 'Total Events',
                      value: '${allAlerts.length}',
                      color: const Color(0xFF38BDF8),
                      icon: Icons.radar),
                  StatusCard(
                      title: 'Critical Threats',
                      value: '$criticalCount',
                      color: const Color(0xFFEF4444),
                      icon: Icons.gpp_bad),
                  StatusCard(
                      title: 'Warnings',
                      value: '$warningCount',
                      color: const Color(0xFFF59E0B),
                      icon: Icons.warning),
                  StatusCard(
                      title: 'Qwen Inference',
                      value: alertProvider.isNodeOnline ? 'ONLINE' : 'OFFLINE',
                      color: alertProvider.isNodeOnline
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                      icon: Icons.psychology),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  const Text('Filter: ',
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(width: 6),
                  for (final f in ['ALL', 'CRITICAL', 'WARNING', 'INFO'])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(f, style: const TextStyle(fontSize: 11)),
                        selected: alertProvider.selectedFilter == f,
                        onSelected: (_) => alertProvider.setFilter(f),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    flex: isWideScreen ? 1 : 2,
                    child: filteredAlerts.isEmpty
                        ? const Center(
                            child: Text(
                              'No Snort alerts recorded yet. Monitoring live traffic...',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredAlerts.length,
                            itemBuilder: (context, index) {
                              final alert = filteredAlerts[index];
                              final isSelected = selected?.id == alert.id;

                              return Card(
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 5),
                                color: isSelected && isWideScreen
                                    ? const Color(0xFF1E293B)
                                    : null,
                                child: ListTile(
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: (alert.severity == 'CRITICAL'
                                              ? Colors.red
                                              : alert.severity == 'WARNING'
                                                  ? Colors.amber
                                                  : Colors.cyan)
                                          .withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.security,
                                      color: alert.severity == 'CRITICAL'
                                          ? Colors.red
                                          : alert.severity == 'WARNING'
                                              ? Colors.amber
                                              : Colors.cyan,
                                    ),
                                  ),
                                  title: Text(alert.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14)),
                                  subtitle: Text(
                                    'Score: ${alert.anomalyScore.toStringAsFixed(2)} • ${alert.timestamp}',
                                    style: TextStyle(
                                        color: Colors.grey[400], fontSize: 12),
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (val) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Action "$val" executed for ${alert.id}')),
                                      );
                                    },
                                    itemBuilder: (context) => const [
                                      PopupMenuItem(
                                          value: 'Block IP',
                                          child: Text('Block Source IP')),
                                      PopupMenuItem(
                                          value: 'Export PCAP',
                                          child: Text('Export PCAP Slice')),
                                    ],
                                  ),
                                  onTap: () {
                                    alertProvider.selectAlert(alert);
                                    if (!isWideScreen) {
                                      _showMobileModal(context, alert);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                  if (isWideScreen) ...[
                    const VerticalDivider(width: 1),
                    Expanded(
                      flex: 1,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        color: const Color(0xFF090D16),
                        child: selected == null
                            ? const Center(
                                child: Text(
                                  'Select an incident from the feed to inspect raw telemetry & Local Llama AI reasoning',
                                  style: TextStyle(color: Colors.grey),
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : IncidentDetailsContent(alert: selected),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class StatusCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;

  const StatusCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      style: TextStyle(color: Colors.grey[400], fontSize: 11),
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(value,
                      style: TextStyle(
                          color: color,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class IncidentDetailsContent extends StatefulWidget {
  final AlertModel alert;

  const IncidentDetailsContent({super.key, required this.alert});

  @override
  State<IncidentDetailsContent> createState() => _IncidentDetailsContentState();
}

class _IncidentDetailsContentState extends State<IncidentDetailsContent> {
  final TextEditingController _promptController = TextEditingController();

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AlertProvider>();
    final statusColors = Theme.of(context).extension<StatusColors>()!;
    final alert = widget.alert;
    final sevColor = alert.severity == 'CRITICAL'
        ? statusColors.critical
        : alert.severity == 'WARNING'
            ? statusColors.warning
            : statusColors.info;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Incident Forensics',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: sevColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: sevColor),
                ),
                child: Text(alert.severity,
                    style: TextStyle(
                        color: sevColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Event ID: ${alert.id}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('AI Anomaly Score: ${alert.anomalyScore.toStringAsFixed(2)}',
                  style:
                      TextStyle(color: sevColor, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          Text('Signature: ${alert.title}',
              style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 14),
          const Text('Raw Packet & Flow Telemetry:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF1F2937)),
            ),
            child: Text(
              alert.description,
              style: const TextStyle(
                  color: Colors.greenAccent,
                  fontFamily: 'monospace',
                  fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1E1B4B).withOpacity(0.85),
                  const Color(0xFF0F172A),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: const Color(0xFF818CF8).withOpacity(0.7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome,
                        color: Color(0xFF818CF8), size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Local Qwen-2 AI Threat Reasoning',
                      style: TextStyle(
                        color: Color(0xFF818CF8),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  alert.aiSuggestion,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 13, height: 1.4),
                ),
                const Divider(height: 20, color: Color(0xFF334155)),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promptController,
                        style: const TextStyle(fontSize: 12),
                        decoration: InputDecoration(
                          hintText:
                              'Ask Qwen (e.g. "How to block?" or "Explain score")',
                          hintStyle:
                              TextStyle(color: Colors.grey[500], fontSize: 11),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () {
                        provider.askLlamaFollowUp(_promptController.text);
                        _promptController.clear();
                      },
                      icon: const Icon(Icons.send, size: 16),
                    ),
                  ],
                ),
                if (provider.isLlamaThinking) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(minHeight: 2),
                ],
                if (provider.llamaChatReply.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    height: 120,
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        provider.llamaChatReply,
                        style: const TextStyle(
                          color: Color(0xFF38BDF8),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[800],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Automated NIPS Mitigation: Host isolated from network!')),
                );
              },
              icon: const Icon(Icons.block),
              label: const Text('Isolate Compromised Host'),
            ),
          ),
        ],
      ),
    );
  }
}

class MetricsTab extends StatelessWidget {
  const MetricsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AlertProvider>();
    final trafficSpots = provider.trafficSpots;
    final anomalySpots = provider.anomalySpots;

    final double maxTrafficY = trafficSpots.isEmpty
        ? 700
        : (trafficSpots.map((e) => e.y).reduce((a, b) => a > b ? a : b) * 1.25)
            .clamp(100, 100000);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Real-Time Network Throughput (Packets/sec)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Node: ${provider.nodeEndpoint}',
                style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 20, 12),
            child: SizedBox(
              height: 210,
              child: trafficSpots.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (val) => const FlLine(
                              color: Color(0xFF1F2937), strokeWidth: 1),
                        ),
                        titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (val, meta) => Text(
                                  '${val.toInt()}',
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey)),
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        minY: 0,
                        maxY: maxTrafficY,
                        lineBarsData: [
                          LineChartBarData(
                            spots: trafficSpots,
                            isCurved: true,
                            color: const Color(0xFF38BDF8),
                            barWidth: 2.5,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF38BDF8).withOpacity(0.35),
                                  const Color(0xFF38BDF8).withOpacity(0.0),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('AI Autoencoder Anomaly Score (Threshold: 0.75)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 20, 12),
            child: SizedBox(
              height: 190,
              child: anomalySpots.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (val) => const FlLine(
                              color: Color(0xFF1F2937), strokeWidth: 1),
                        ),
                        titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (val, meta) => Text(
                                  val.toStringAsFixed(1),
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey)),
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        minY: 0,
                        maxY: 1.0,
                        lineBarsData: [
                          LineChartBarData(
                            spots: anomalySpots,
                            isCurved: true,
                            color: const Color(0xFFEF4444),
                            barWidth: 2.5,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFEF4444).withOpacity(0.35),
                                  const Color(0xFFEF4444).withOpacity(0.0),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('Hardware Appliance Status',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.memory, color: Colors.blue),
            title: const Text('CPU Utilization (Raspberry Pi 5)'),
            subtitle: Text(
              'Quad-core Cortex-A76 @ ${provider.cpuFreqGhz}GHz • Load: ${provider.cpuPercent.toStringAsFixed(1)}%',
            ),
            trailing: Text(
              provider.cpuStatus,
              style: TextStyle(
                color: provider.isNodeOnline ? Colors.green : Colors.redAccent,
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.psychology, color: Colors.indigoAccent),
            title: const Text('Local LLM Engine (Qwen2.5:0.5b)'),
            subtitle: Text(
              provider.isNodeOnline
                  ? 'Status: Ready • Edge Node Connected'
                  : 'Status: Waiting for Edge Node...',
            ),
            trailing: Text(
              provider.isNodeOnline ? 'ACTIVE' : 'OFFLINE',
              style: TextStyle(
                color: provider.isNodeOnline
                    ? Colors.indigoAccent
                    : Colors.redAccent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
