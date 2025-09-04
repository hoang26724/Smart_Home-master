import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'ControlDevice.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final uid = FirebaseAuth.instance.currentUser!.uid;

 Future<void> applyMode(Map<String, dynamic> modeData) async {
  final devices = modeData['devices'] as Map<String, dynamic>;
  final modeName = modeData['name'] ?? 'Unnamed';

  for (final entry in devices.entries) {
    final deviceId = entry.key;
    final deviceData = entry.value;

    // Chuẩn bị dữ liệu update
    final updateData = <String, dynamic>{
      'status': deviceData['status'],
    };

    // Nếu có color (thường thiết bị loại light sẽ có color)
    if (deviceData.containsKey('color')) {
      // Cập nhật value và color riêng
      updateData['value'] = deviceData['value'];  // brightness
      updateData['color'] = deviceData['color'];
    } else {
      // Thiết bị khác thì update value trực tiếp
      updateData['value'] = deviceData['value'];
    }

    await FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('all_devices')
        .doc(deviceId)
        .update(updateData);
  }

  await FirebaseFirestore.instance
    .collection('user')
    .doc(uid)
    .collection('notifications')
    .add({
      'message': 'Mode "$modeName" has been applied',
      'timestamp': FieldValue.serverTimestamp(),
      'mode': modeName,
      'devicesAffected': devices.keys.toList(),
    });

}


  String _formatDate(DateTime date) {
    return "${_getWeekday(date.weekday)}, ${_getMonth(date.month)} ${date.day}, ${date.year}";
  }

  String _getWeekday(int day) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return weekdays[day % 7];
  }

  String _getMonth(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mainColor = const Color(0xFF6A3EEA);
    final email = FirebaseAuth.instance.currentUser?.email ?? 'User';
    final name = email.split('@')[0];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(160),
        child: Stack(
          children: [
            Container(
              height: 160,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors:
                      isDark
                          ? [Color(0xFF2C2C54), Color(0xFF4B4B8C)]
                          : [Color(0xFF6A3EEA), Color(0xFFAB8BFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
            ),
            Positioned(
              top: 50,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey, $name!',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(DateTime.now()),
                        style: TextStyle(fontSize: 15, color: Colors.white70),
                      ),
                    ],
                  ),
              
                ],
              ),
            ),
          ],
        ),
      ),

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('user')
                      .doc(uid)
                      .collection('modes')
                      .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final modes = snapshot.data!.docs;
                if (modes.isEmpty) {
                  return const Text("No mode available.");
                }
                return SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: modes.length,
                    itemBuilder: (context, index) {
                      final mode = modes[index];
                      final data = mode.data() as Map<String, dynamic>;
                      IconData? modeIcon;
                      if (data['icon'] != null &&
                          data['iconFontFamily'] != null) {
                          modeIcon = IconData(
                          data['icon'],
                          fontFamily: data['iconFontFamily'],
                        );
                      }
                      return GestureDetector(
                        onTap: () async {
                          await applyMode(data);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Mode ${data['name']} has been applied ",
                              ),
                            ),
                          );
                        },
                        child: SizedBox(
                          width: 200,
                          
                          child: Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isDark
                                      ? Colors.white10
                                      : const Color(0xFFF5F2FF),
                              borderRadius: BorderRadius.circular(12),
                              
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (modeIcon != null)
                                  Icon(
                                    modeIcon,
                                    size: 35,
                                    color: isDark ? mainColor : const Color(0xFF009688), // xanh ngọc cho sáng
                                  ),

                                const SizedBox(height: 10),
                                Text(
                                  data['name'] ?? '',
                                  style: TextStyle(
                                    color: isDark ? Colors.white :Colors.black,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 25,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('user')
                      .doc(uid)
                      .collection('rooms')
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No rooms available.'));
                }
                final rooms = snapshot.data!.docs;
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    final data = rooms[index].data() as Map<String, dynamic>;
                    final roomid = rooms[index].id;
                    final name = data['name'] ?? 'Unamed';
                    final icon = data['icon'] ?? '🏠';
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => RoomDevicesScreen(roomid: roomid),
                          ),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color:
                              isDark
                                  ? Colors.white10
                                  : const Color(0xFFF2EEFF),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(icon, style: const TextStyle(fontSize: 60)),
                            const SizedBox(height: 25),
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            StreamBuilder<QuerySnapshot>(
                              stream:
                                  FirebaseFirestore.instance
                                      .collection('user')
                                      .doc(uid)
                                      .collection('all_devices')
                                      .where('roomid', isEqualTo: roomid)
                                      .snapshots(),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return const Text(
                                    "Loading...",
                                    style: TextStyle(fontSize: 25),
                                  );
                                }
                                final count = snapshot.data!.docs.length;
                                return Text(
                                  "$count Device${count > 1 ? 's' : ''}",
                                  style: TextStyle(
                                    fontSize: 20,
                                    color:
                                        isDark
                                            ? Colors.white70
                                            : Colors.black54,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class RoomDevicesScreen extends StatefulWidget {
  final String roomid;

  const RoomDevicesScreen({super.key, required this.roomid});

  @override
  State<RoomDevicesScreen> createState() => _RoomDevicesScreenState();
}

class _RoomDevicesScreenState extends State<RoomDevicesScreen> {
  final Map<String, IconData> iconMap = {
    'lightbulb': Icons.lightbulb,
    'ac_unit': Icons.ac_unit,
    'tv': Icons.tv,
    'router': Icons.router,
    'speaker': Icons.speaker,
    'computer': Icons.computer,
    'other': Icons.device_unknown,
  };

  IconData getIconFromString(String? iconName) {
    return iconMap[iconName] ?? Icons.device_unknown;
  }

 Color getDeviceCardColor(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? const Color(0xFF2E2E2E) : const Color(0xFFF2EEFF);
}

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance
              .collection('user')
              .doc(uid)
              .collection('rooms')
              .doc(widget.roomid)
              .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final roomData = snapshot.data!.data() as Map<String, dynamic>;
        final roomName = roomData['name'] ?? 'Unknown Room';

        return Scaffold(
          appBar: AppBar(title: Text('Devices in $roomName'),centerTitle: true,),
          body: StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance
                    .collection('user')
                    .doc(uid)
                    .collection('all_devices')
                    .where('roomid', isEqualTo: widget.roomid)
                    .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No devices found.'));
              }

              final devices = snapshot.data!.docs;

              return GridView.builder(
                padding: const EdgeInsets.all(14),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1,
                ),
                itemCount: devices.length,
                itemBuilder: (context, index) {
                  final doc = devices[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final type = data['type'];
                  final value = data['value'];
                  final name = data['name'] ?? 'Thiết bị';
                  final status = data['status'] ?? false;
                  final iconData = getIconFromString(data['icon']);
                  final roomid = data['roomid'];
                  final isDark = Theme.of(context).brightness == Brightness.dark;
                  final iconColor = isDark ? Color(0xFF5A46A7) :Color(0xFF009688) ;  
                  final textColor = isDark ? Colors.white : Colors.black; 
         
                  String? valueDisplay;
                  if (type == 'slider' && value != null) {
                    valueDisplay = '$value%';
                  } else if (type == 'temp' && value != null) {
                    valueDisplay = '$value°C';
                  } else if (type == 'light' && value != null) {
                    valueDisplay = '$value%';
                  }

                  return GestureDetector(
                    onTap: () {
                      final deviceid = doc.id;

                      if (type == 'slider') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) => SliderPercent(
                                  deviceid: deviceid,
                                  roomid: roomid,
                                ),
                          ),
                        );
                      } else if (type == 'temp') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) => ButtonPercent(
                                  deviceid: deviceid,
                                  roomid: roomid,
                                ),
                          ),
                        );
                      } else if (type == 'button') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) => DeviceToggleButton(
                                  deviceid: deviceid,
                                  roomid: roomid,
                                ),
                          ),
                        );
                      } else if (type == 'light') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LightControl(deviceid: deviceid),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Unsupported device type: $type'),
                          ),
                        );

                      }
                    },
                    
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                              color:
                                  isDark
                                      ? Colors.white10
                                      :  Color(0xD9D9D9FF),
                              borderRadius: BorderRadius.circular(12),
                             boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.5), // Màu của bóng và độ trong suốt
                                  spreadRadius: 1, // Độ lan rộng của bóng
                                  blurRadius: 1, // Độ mờ của bóng
                                  
                                ),
                              ],
                            ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.spaceAround, // thay đổi
                        children: [
                          // Icon + Switch row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              
                               Icon(iconData, color: iconColor, size: 60),
                              SizedBox(width: 1,),
                               Switch(
                                      value: status,
                                      activeColor: Color(0xFF5A46A7) ,
                                      inactiveThumbColor: Colors.grey[300],
                                      inactiveTrackColor: const Color.fromARGB(255, 125, 119, 133),
                                  onChanged: (val) async {
                                   
                                    try {
                                      await doc.reference.update({
                                        'status': val,
                                      });
                                      await FirebaseFirestore.instance
                                          .collection('user')
                                          .doc(uid)
                                          .collection('notifications')
                                          .add({
                                            'message':
                                                '$name has been turned ${val ? 'on' : 'off'}',
                                            'timestamp':
                                                FieldValue.serverTimestamp(),
                                            'deviceid': doc.id,
                                            'roomid': roomid,
                                          });
                                    } catch (e) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(content: Text('Error: $e')),
                                      );
                                    }
                                  },
                                ),
                              
                            ],
                          ),
                          const SizedBox(height: 4), 
                          // Tên + nhiệt độ (thụt trái)
                           Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                if (valueDisplay != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      valueDisplay,
                                      style:  TextStyle(
                                        
                                        fontSize: 25,
                                        color: textColor.withOpacity(0.5),
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  SizedBox(height: 5,),
                                Text(
                                  name,
                                  style:  TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w600,
                                    color: textColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                
                              ],
                            ),
                          
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
