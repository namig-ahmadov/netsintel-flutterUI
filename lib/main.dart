import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'features/alerts/providers/alert_provider.dart';
import 'features/dashboard/views/dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NetSentinelApp());
}

class NetSentinelApp extends StatelessWidget {
  const NetSentinelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AlertProvider()..init()),
      ],
      child: MaterialApp(
        title: 'NetSentinel AI',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: AppTheme.darkTheme,
        home: const DashboardScreen(),
      ),
    );
  }
}
