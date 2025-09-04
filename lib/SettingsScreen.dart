import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_material_color_picker/flutter_material_color_picker.dart';
class SettingsScreen extends StatelessWidget {
  SettingsScreen({super.key});

  void _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final themeController = ThemeProvider.of(context);
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? 'No email';
    final isDark = themeController.isDark;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'),centerTitle: true,),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildCard(
            icon: Icons.person,
            title: 'Account',
            subtitle: userEmail,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildNavCard(
            context,
            icon: Icons.room_preferences,
            title: 'Room Manager',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RoomManagerScreen()),
            ),
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildNavCard(
            context,
            icon: Icons.devices,
            title: 'Devices Manager',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddDeleteDeviceScreen()),
            ),
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildNavCard(
            context,
            icon: Icons.devices_other,
            title: 'Mode Manager',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ModeManagerScreen()),
            ),
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildSwitchCard(
            icon: Icons.dark_mode,
            title: 'Dark Mode',
            value: isDark,
            onChanged: (val) => themeController.toggle(),
            isDark: isDark,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6A3EEA),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      backgroundColor: isDark ? Colors.black : Colors.grey[200],
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(isDark),
      child: Row(
        children: [
          Icon(icon, size: 30, color: isDark ? Colors.lightBlueAccent : Colors.blue),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black,
                    )),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                      color: isDark ? Colors.grey[300] : Colors.grey,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavCard(BuildContext context,
      {required IconData icon,
      required String title,
      required VoidCallback onTap,
      required bool isDark}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(isDark),
        child: Row(
          children: [
            Icon(icon, size: 30, color: isDark ? Colors.tealAccent : Colors.teal),
            const SizedBox(width: 16),
            Expanded(
              child: Text(title,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.white : Colors.black,
                  )),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: isDark ? Colors.grey[400] : Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchCard({
    required IconData icon,
    required String title,
    required bool value,
    required Function(bool) onChanged,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: _cardDecoration(isDark),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(icon, size: 30, color: isDark ? Colors.deepPurpleAccent : Colors.deepPurple),
        title: Text(title,
            style: TextStyle(
              fontSize: 16,
              color: isDark ? Colors.white : Colors.black,
            )),
        value: value,
        onChanged: onChanged,
        activeColor: Colors.deepPurpleAccent,
        inactiveThumbColor: Colors.grey,
        inactiveTrackColor: Colors.grey.shade400,
      ),
    );
  }

  BoxDecoration _cardDecoration(bool isDark) {
    return BoxDecoration(
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: isDark ? Colors.black.withOpacity(0.6) : Colors.grey.withOpacity(0.1),
          blurRadius: 6,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}



class RoomManagerScreen extends StatefulWidget {
  const RoomManagerScreen({super.key});

  @override
  State<RoomManagerScreen> createState() => _RoomManagerScreenState();
}

class _RoomManagerScreenState extends State<RoomManagerScreen> {
  final TextEditingController _roomNameController = TextEditingController();
  final TextEditingController _iconController = TextEditingController();
  final uid = FirebaseAuth.instance.currentUser!.uid;

  Future<void> _addRoom() async {
    final name = _roomNameController.text.trim();
    final icon = _iconController.text.trim();

    if (name.isEmpty || icon.isEmpty) return;

    final roomId = name.toLowerCase().replaceAll(' ', '_');

    await FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('rooms')
        .doc(roomId)
        .set({
      'name': name,
      'icon': icon,
    });

    _roomNameController.clear();
    _iconController.clear();
    setState(() {});
  }

  Future<void> _deleteRoom(String roomId) async {
    await FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('rooms')
        .doc(roomId)
        .delete();
    setState(() {});
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          blurRadius: 6,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Room Management"),centerTitle: true,),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDecoration(),
              child: Column(
                children: [
                  TextField(
                    controller: _roomNameController,
                    decoration: const InputDecoration(
                      labelText: "Room Name",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _iconController,
                    decoration: const InputDecoration(
                      labelText: "Icon (e.g., 🛋️)",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text("Add Room"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6A3EEA),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _addRoom,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('user')
                    .doc(uid)
                    .collection('rooms')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rooms = snapshot.data!.docs;

                  if (rooms.isEmpty) {
                    return const Center(child: Text('No rooms available.'));
                  }

                  return ListView.separated(
                    itemCount: rooms.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final data = rooms[index].data() as Map<String, dynamic>;
                      final docId = rooms[index].id;

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _cardDecoration(),
                        child: Row(
                          children: [
                            Text(
                              data['icon'] ?? '🏠',
                              style: const TextStyle(fontSize: 28),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                data['name'] ?? '',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteRoom(docId),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}



class AddDeleteDeviceScreen extends StatefulWidget {
  const AddDeleteDeviceScreen({super.key});

  @override
  State<AddDeleteDeviceScreen> createState() => _AddDeleteDeviceScreenState();
}

class _AddDeleteDeviceScreenState extends State<AddDeleteDeviceScreen> {
  final nameController = TextEditingController();
  final uid = FirebaseAuth.instance.currentUser!.uid;

  String? selectedroomid;
  String? selectedType = 'button';
  String? selectedIconName;

  final Map<String, IconData> iconMap = {
    'lightbulb': Icons.lightbulb,
    'ac_unit': Icons.ac_unit,
    'tv': Icons.tv,
    'router': Icons.router,
    'speaker': Icons.speaker,
    'computer': Icons.computer,
    'other': Icons.device_unknown,
  };

  Future<void> _addDevice() async {
    final name = nameController.text.trim();
    final type = selectedType;
    final roomid = selectedroomid;
    final icon = selectedIconName;

    if (name.isEmpty || type == null || roomid == null || icon == null) return;
          await FirebaseFirestore.instance
              .collection('user')
              .doc(uid)
              .collection('all_devices')
              .add({
            'name': name,
            'type': type,
            'roomid': roomid,
            'icon': icon,
            'status': false,
          });

    nameController.clear();
    selectedIconName = null;
    selectedType = 'button';
    setState(() {});
  }

  Future<void> _deleteDevice(String deviceid) async {
    await FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('all_devices')
        .doc(deviceid)
        .delete();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Devices'),centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('user')
                  .doc(uid)
                  .collection('rooms')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final rooms = snapshot.data!.docs;

                return DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Select Room',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedroomid,
                  items: rooms.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text(data['name'] ?? doc.id),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => selectedroomid = value),
                );
              },
            ),

            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Device Name',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedType,
              decoration: const InputDecoration(
                labelText: 'Device Type',
                border: OutlineInputBorder(),
              ),
              items: ['button', 'slider', 'temp', 'light'].map((type) {
                return DropdownMenuItem(value: type, child: Text(type));
              }).toList(),
              onChanged: (value) => setState(() => selectedType = value),
            ),

            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedIconName,
              decoration: const InputDecoration(
                labelText: 'Device Icon',
                border: OutlineInputBorder(),
              ),
              items: iconMap.entries.map((entry) {
                return DropdownMenuItem(
                  value: entry.key,
                  child: Row(
                    children: [
                      Icon(entry.value, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text(entry.key),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) => setState(() => selectedIconName = value),
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add Device'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6A3EEA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _addDevice,
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              "All Devices",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('user')
                  .doc(uid)
                  .collection('all_devices')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final devices = snapshot.data!.docs;

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: devices.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doc = devices[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final iconName = data['icon'] as String?;
                    final iconData = iconMap[iconName] ?? Icons.device_unknown;

                    return Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: Icon(iconData, color: Colors.deepPurple, size: 30),
                        title: Text(
                          data['name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('Room: ${data['roomid']} | Type: ${data['type']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteDevice(doc.id),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ModeManagerScreen extends StatefulWidget {
  const ModeManagerScreen({super.key});

  @override
  State<ModeManagerScreen> createState() => _ModeManagerScreenState();
}

class _ModeManagerScreenState extends State<ModeManagerScreen> {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final modeNameController = TextEditingController();

  final List<IconData> availableIcons = [
    Icons.bedtime,
    Icons.people,
    Icons.tv,
    Icons.sensors,
    Icons.home,
    Icons.lock,
    Icons.work,
    Icons.eco,
  ];

  IconData? selectedIcon;
  Map<String, Map<String, dynamic>> selectedDevices = {};

  Future<void> _createMode() async {
  final modeName = modeNameController.text.trim();
  if (modeName.isEmpty || selectedDevices.isEmpty) return;

  final devicesData = <String, dynamic>{};
  selectedDevices.forEach((deviceId, deviceData) {
    final type = deviceData['type'] ?? '';
    final status = deviceData['status'] ?? false;
    final value = deviceData['value'];

    if (type == 'light' && value is Map<String, dynamic>) {
      // Lưu riêng brightness và color
      devicesData[deviceId] = {
        'status': status,
        'value': value['brightness'] ?? 0,
        'color': value['color'] ?? 0xFFFFFFFF,
      };
    } else {
      // Các loại thiết bị khác lưu nguyên value
      devicesData[deviceId] = {
        'status': status,
        'value': value,
      };
    }
  });

  await FirebaseFirestore.instance
      .collection('user')
      .doc(uid)
      .collection('modes')
      .add({
    'name': modeName,
    'icon': selectedIcon?.codePoint,
    'iconFontFamily': selectedIcon?.fontFamily,
    'devices': devicesData,
  });

  modeNameController.clear();
  selectedDevices.clear();
  selectedIcon = null;
  setState(() {});
}
  Future<void> _deleteMode(String modeId) async {
    await FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('modes')
        .doc(modeId)
        .delete();
    setState(() {});
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          blurRadius: 6,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _deviceSelector() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('user')
          .doc(uid)
          .collection('all_devices')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CircularProgressIndicator();

        final devices = snapshot.data!.docs;

        return Column(
          children: devices.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final deviceId = doc.id;

            final isSelected = selectedDevices.containsKey(deviceId);

            // Khởi tạo currentValue nếu chưa có
            final currentValue = selectedDevices[deviceId]?['value'] ?? (data['type'] == 'slider'
                ? 50
                : data['type'] == 'temp'
                    ? 28
                    : data['type'] == 'light'
                        ? {'brightness': 50, 'color': 0xFFFFFFFF}
                        : 0);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: _cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: isSelected,
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              selectedDevices[deviceId] = {
                                'type': data['type'],
                                'status': false,
                                'value': data['type'] == 'slider'
                                    ? 50
                                    : data['type'] == 'temp'
                                        ? 28
                                        : data['type'] == 'light'
                                            ? {'brightness': 50, 'color': 0xFFFFFFFF}
                                            : 0,
                              };
                            } else {
                              selectedDevices.remove(deviceId);
                            }
                          });
                        },
                      ),
                      Expanded(
                        child: Text(
                          data['name'] ?? 'Unknown',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                      if (isSelected)
                        Switch(
                          value: selectedDevices[deviceId]!['status'] ?? false,
                          onChanged: (val) {
                            setState(() {
                              selectedDevices[deviceId]!['status'] = val;
                            });
                          },
                        ),
                    ],
                  ),
                  if (isSelected && data['type'] == 'slider')
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Slider(
                          min: 0,
                          max: 100,
                          divisions: 10,
                          value: (currentValue as num).toDouble(),
                          label: '$currentValue%',
                          onChanged: (val) {
                            setState(() {
                              selectedDevices[deviceId]!['value'] = val.toInt();
                            });
                          },
                        ),
                        Text('Current value: $currentValue%', style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  if (isSelected && data['type'] == 'temp')
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Slider(
                          min: 16,
                          max: 40,
                          divisions: 24,
                          value: (currentValue as num).toDouble().clamp(16.0, 40.0),
                          label: '$currentValue°C',
                          onChanged: (val) {
                            setState(() {
                              selectedDevices[deviceId]!['value'] = val.toInt();
                            });
                          },
                        ),
                        Text('Temperature: $currentValue°C', style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  if (isSelected && data['type'] == 'light')
                    Builder(
                      builder: (_) {
                        final lightValue = currentValue is Map<String, dynamic>
                            ? Map<String, dynamic>.from(currentValue)
                            : {'brightness': 50, 'color': 0xFFFFFFFF};

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Brightness:', style: TextStyle(fontWeight: FontWeight.bold)),
                            Slider(
                              min: 0,
                              max: 100,
                              divisions: 10,
                              value: (lightValue['brightness'] as num).toDouble(),
                              label: '${lightValue['brightness']}%',
                              onChanged: (val) {
                                setState(() {
                                  selectedDevices[deviceId]!['value']['brightness'] = val.toInt();
                                });
                              },
                            ),
                            const SizedBox(height: 8),
                            const Text('Color:', style: TextStyle(fontWeight: FontWeight.bold)),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () async {
                                    final selectedColor = await showDialog<Color>(
                                      context: context,
                                      builder: (context) {
                                        Color? tempColor = Color(lightValue['color']);
                                        return AlertDialog(
                                          title: const Text("Pick a color"),
                                          content: MaterialColorPicker(
                                            selectedColor: tempColor,
                                            onMainColorChange: (color) {
                                              tempColor = color as Color;
                                            },
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.of(context).pop(tempColor),
                                              child: const Text("OK"),
                                            ),
                                          ],
                                        );
                                      },
                                    );

                                    if (selectedColor != null) {
                                      setState(() {
                                        selectedDevices[deviceId]!['value']['color'] = selectedColor.value;
                                      });
                                    }
                                  },
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: Color(lightValue['color']),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.grey),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text('#${lightValue['color'].toRadixString(16).padLeft(8, '0').toUpperCase()}'),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  void dispose() {
    modeNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mode Manager'),centerTitle: true,),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: modeNameController,
                    decoration: const InputDecoration(
                      labelText: 'Mode Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Select Icon:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: availableIcons.map((iconData) {
                      final isSelected = iconData == selectedIcon;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedIcon = iconData;
                          });
                        },
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: isSelected ? Colors.blue : Colors.grey.shade300,
                          child: Icon(iconData, color: isSelected ? Colors.white : Colors.black),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: SingleChildScrollView(child: _deviceSelector())),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Create Mode'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6A3EEA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _createMode,
              ),
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Existing Modes:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('user')
                    .doc(uid)
                    .collection('modes')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const CircularProgressIndicator();

                  final modes = snapshot.data!.docs;

                  return ListView.separated(
                    itemCount: modes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final doc = modes[index];
                      final data = doc.data() as Map<String, dynamic>;
                      IconData? modeIcon;
                      if (data['icon'] != null && data['iconFontFamily'] != null) {
                        modeIcon = IconData(data['icon'], fontFamily: data['iconFontFamily']);
                      }

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: _cardDecoration(),
                        child: Row(
                          children: [
                            if (modeIcon != null)
                              Icon(modeIcon, size: 28, color: Colors.blue),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(data['name'] ?? 'Unnamed mode',
                                  style: const TextStyle(fontSize: 16)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteMode(doc.id),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}



class ThemeController extends ChangeNotifier {
  bool _isDark = false;
  bool get isDark => _isDark;

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();

  }
}
class ThemeProvider extends InheritedNotifier<ThemeController> {
  const ThemeProvider({
    Key? key,
    required ThemeController controller,
    required Widget child,
  }) : super(key: key, notifier: controller, child: child);

  static ThemeController of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ThemeProvider>()!.notifier!;
  }
}