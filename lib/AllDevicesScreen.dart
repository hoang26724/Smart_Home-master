import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'ControlDevice.dart';
import 'SettingsScreen.dart';
class AllDevicesScreen extends StatelessWidget {
  final Map<String, IconData> iconMap = {
    'lightbulb': Icons.lightbulb,
    'ac_unit': Icons.ac_unit,
    'tv': Icons.tv,
    'router': Icons.router,
    'speaker': Icons.speaker,
    'computer': Icons.computer,
    'other': Icons.device_unknown,
  };

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final themeController = ThemeProvider.of(context);
    final isDark = themeController.isDark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.grey[200],
      appBar: AppBar(
        title: const Text('All Devices'),centerTitle: true,
        backgroundColor: isDark ? Colors.grey[900] : null,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('user')
            .doc(uid)
            .collection('all_devices')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                'No devices found.',
                style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
              ),
            );
          }

          final devices = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final doc = devices[index];
              final data = doc.data() as Map<String, dynamic>;

              final iconName = data['icon'] as String?;
              final icon = iconMap[iconName] ?? Icons.device_unknown;
              final name = data['name'] ?? 'Unknown';
              final type = data['type'] ?? 'unknown';
              final roomid = data['roomid'];
              final status = data['status'] ?? false;

              return Dismissible(
                key: ValueKey(doc.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  color: Colors.red,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) => doc.reference.delete(),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? Colors.black.withOpacity(0.6) : Colors.grey.withOpacity(0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: InkWell(
                    onTap: () {
                      final deviceid = doc.id;
                      if (type == 'slider') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SliderPercent(
                              deviceid: deviceid,
                              roomid: roomid,
                            ),
                          ),
                        );
                      } else if (type == 'temp') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ButtonPercent(
                              deviceid: deviceid,
                              roomid: roomid,
                            ),
                          ),
                        );
                      } else if (type == 'button') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DeviceToggleButton(
                              deviceid: deviceid,
                              roomid: roomid,
                            ),
                          ),
                        );
                      } else if (type == 'light') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LightControl(
                              deviceid: deviceid,
                            ),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Chưa hỗ trợ thiết bị kiểu: $type')),
                        );
                      }
                    },
                    child: Row(
                      children: [
                        Icon(icon, size: 30, color: isDark ? Colors.lightBlueAccent : Colors.blue),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Type: $type - Room: $roomid',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? Colors.white70 : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: status,
                          activeColor: const Color(0xFF6A3EEA),
                          onChanged: (val) async {
                            await doc.reference.update({'status': val});
                            await FirebaseFirestore.instance
                                .collection('user')
                                .doc(uid)
                                .collection('notifications')
                                .add({
                              'message': '$name has been turned ${val ? 'on' : 'off'}',
                              'timestamp': FieldValue.serverTimestamp(),
                              'deviceid': doc.id,
                              'roomid': roomid,
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
