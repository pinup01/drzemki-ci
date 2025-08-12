import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const SleepApp());

class SleepEvent {
  final DateTime timestamp;
  final String type; // 'sleep' or 'wake'
  SleepEvent({required this.timestamp, required this.type});
  Map<String, dynamic> toJson() => {'timestamp': timestamp.toIso8601String(), 'type': type};
  factory SleepEvent.fromJson(Map<String, dynamic> json) => SleepEvent(
    timestamp: DateTime.parse(json['timestamp'] as String),
    type: json['type'] as String,
  );
}

class SleepApp extends StatefulWidget {
  const SleepApp({super.key});
  @override
  State<SleepApp> createState() => _SleepAppState();
}

class _SleepAppState extends State<SleepApp> with WidgetsBindingObserver {
  final prefsKey = 'sleep_events_v1';
  List<SleepEvent> events = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadEvents();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadEvents();
    }
  }

  Future<void> _loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    if (raw != null) {
      final arr = jsonDecode(raw) as List;
      events = arr.map((e) => SleepEvent.fromJson(Map<String, dynamic>.from(e))).toList();
      setState((){});
    }
  }

  Future<void> _saveEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = events.map((e) => e.toJson()).toList();
    await prefs.setString(prefsKey, jsonEncode(jsonList));
  }

  Future<void> _addEvent(String type) async {
    final ev = SleepEvent(timestamp: DateTime.now(), type: type);
    events.add(ev);
    await _saveEvents();
    setState((){});
  }

  List<Map<String, dynamic>> _buildSessions() {
    List<Map<String, dynamic>> sessions = [];
    SleepEvent? lastSleep;
    for (var e in events) {
      if (e.type == 'sleep') lastSleep = e;
      else if (e.type == 'wake' && lastSleep != null) {
        final dur = e.timestamp.difference(lastSleep.timestamp);
        sessions.add({'start': lastSleep.timestamp, 'end': e.timestamp, 'duration': dur});
        lastSleep = null;
      }
    }
    return sessions;
  }

  String _fmt(DateTime dt) => "${dt.day.toString().padLeft(2,'0')}.${dt.month.toString().padLeft(2,'0')} ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}";

  String _formatDuration(Duration d) {
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    return '${d.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final sessions = _buildSessions();
    Duration total = Duration.zero;
    for (var s in sessions) total += s['duration'] as Duration;
    final avg = sessions.isNotEmpty ? total ~/ sessions.length : Duration.zero;

    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Drzemki dziecka')),
        body: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: ElevatedButton.icon(icon: const Icon(Icons.nights_stay), label: const Text('Zasnął'), onPressed: () => _addEvent('sleep'))),
                  const SizedBox(width: 12),
                  Expanded(child: ElevatedButton.icon(icon: const Icon(Icons.wb_sunny), label: const Text('Obudził się'), onPressed: () => _addEvent('wake'))),
                ],
              ),
              const SizedBox(height: 12),
              Card(child: ListTile(title: const Text('Statystyki (sesje)'), subtitle: Text('Sesji: ${sessions.length} • Średnio: ${_formatDuration(avg)} • Suma: ${_formatDuration(total)}'))),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: sessions.length,
                  itemBuilder: (context, i) {
                    final s = sessions[sessions.length - 1 - i];
                    return ListTile(leading: const Icon(Icons.hotel), title: Text('${_fmt(s['start'])} — ${_fmt(s['end'])}'), subtitle: Text('Długość: ${_formatDuration(s['duration'])}'));
                  },
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, i) {
                    final e = events[events.length - 1 - i];
                    return ListTile(title: Text(e.type == 'sleep' ? 'Zasnął' : 'Obudził się'), subtitle: Text(_fmt(e.timestamp)));
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
