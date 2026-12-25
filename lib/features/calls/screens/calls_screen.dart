
import 'package:flutter/material.dart';
import 'voice_call_screen.dart';
import 'video_call_screen.dart';

class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key});

  static const List<Map<String, String>> recentCalls = [
    {
      'name': 'Alex Morgan',
      'date': 'Bu gün, 12:45',
      'type': 'voice',
    },
    {
      'name': 'Emma Wilson',
      'date': 'Bu gün, 11:20',
      'type': 'video',
    },
    {
      'name': 'Michael Brown',
      'date': 'Dünən, 18:30',
      'type': 'voice',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zənglər'),
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 10),
            child: Text(
              'Son zənglər',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (final call in recentCalls)
            ListTile(
              leading: CircleAvatar(
                child: Text(call['name']![0]),
              ),
              title: Text(call['name']!),
              subtitle: Text(call['date']!),
              trailing: Icon(
                call['type'] == 'video'
                    ? Icons.videocam_outlined
                    : Icons.call_outlined,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => call['type'] == 'video'
                        ? VideoCallScreen(
                            contactName: call['name']!,
                          )
                        : VoiceCallScreen(
                            contactName: call['name']!,
                          ),
                  ),
                );
              },
            ),
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Bu siyahı nümunə zəng tarixçəsidir. '
              'Real zəng tarixçəsi server qoşulduqdan sonra işləyəcək.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
