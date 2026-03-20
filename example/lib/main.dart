import 'package:flutter/material.dart';
import 'package:smart_pull_to_refresh/smart_pull_to_refresh.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: .dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: .fromSeed(seedColor: Colors.blue, brightness: .dark),
      ),
      home: const DemoPage(),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  List<String> _items = List.generate(15, (i) => 'Item ${i + 1}');

  Future<void> _handleRefresh() async {
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _items = List.generate(
          15,
          (i) => 'Refreshed Item ${i + 1} (${DateTime.now().second}s)',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom Refresh'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SmartPullToRefresh(
        onRefresh: _handleRefresh,
        child: ListView.builder(
          itemCount: _items.length,
          padding: const .all(16),
          itemBuilder: (context, index) {
            return Card(
              margin: const .only(bottom: 12),
              color: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(borderRadius: .circular(12)),
              child: ListTile(
                title: Text(
                  _items[index],
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Activity details go here...',
                  style: TextStyle(color: Colors.white60),
                ),
                leading: CircleAvatar(
                  backgroundColor: Colors.blueAccent.withValues(alpha: 0.2),
                  child: const Icon(Icons.bolt, color: Colors.blueAccent),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
