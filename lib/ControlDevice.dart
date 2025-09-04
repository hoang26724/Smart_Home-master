import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sleek_circular_slider/sleek_circular_slider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

class DeviceToggleButton extends StatefulWidget {
  final String deviceid;
  final String roomid;

  const DeviceToggleButton({
    Key? key,
    required this.deviceid,
    required this.roomid,
  }) : super(key: key);

  @override
  State<DeviceToggleButton> createState() => _DeviceToggleButton();
}

class _DeviceToggleButton extends State<DeviceToggleButton> {
  late final String uid;

  @override
  void initState() {
    super.initState();
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('User not logged in')));
        }
      });
    }
    uid = currentUser?.uid ?? '';
  }

  Future<void> _pickTimer(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final timeOfDay = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (timeOfDay != null) {
      final now = DateTime.now();
      DateTime selectedDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        timeOfDay.hour,
        timeOfDay.minute,
      );

      if (selectedDateTime.isBefore(now)) {
        selectedDateTime = selectedDateTime.add(const Duration(days: 1));
      }

      final duration = selectedDateTime.difference(now);

      await FirebaseFirestore.instance
          .collection('user')
          .doc(uid)
          .collection('all_devices')
          .doc(widget.deviceid)
          .update({
            'timerDurationSeconds': duration.inSeconds,
            'timerSetAt': FieldValue.serverTimestamp(),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Timer set for ${timeOfDay.format(context)} (in ${duration.inMinutes} minutes)',
          ),
        ),
      );
    }
  }

  Future<void> _pickSchedule(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date == null) return;

    final timeOfDay = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (timeOfDay == null) return;

    final scheduleDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      timeOfDay.hour,
      timeOfDay.minute,
    );

    await FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('all_devices')
        .doc(widget.deviceid)
        .update({
          'scheduleTimestamp': scheduleDateTime.millisecondsSinceEpoch,
          'scheduleSetAt': FieldValue.serverTimestamp(),
        });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Schedule set for ${scheduleDateTime.toLocal()}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (uid.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Device Control'), centerTitle: true),
        body: const Center(
          child: Text('User not logged in. Please login to control devices.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Control Device'),
        centerTitle: true,
        leading: const BackButton(),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('user')
                .doc(uid)
                .collection('all_devices')
                .doc(widget.deviceid)
                .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.data!.exists) {
            return const Center(child: Text('Device data not found.'));
          }

          final docData = snapshot.data!.data();
          if (docData == null) {
            return const Center(child: Text('Device document is empty.'));
          }

          final data = docData as Map<String, dynamic>;
          final isOn = data['status'] ?? false;
          final name = data['name'] ?? 'Device';
          final togglesToday = data['togglesToday'] ?? 0;

          final activeGradient = LinearGradient(
            colors: [Colors.redAccent.shade700, Colors.deepOrange.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

          final inactiveGradient = LinearGradient(
            colors: [Colors.grey.shade400, Colors.grey.shade600],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 40,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    elevation: isOn ? 12 : 6,
                    shadowColor:
                        isOn ? Colors.deepOrangeAccent : Colors.black26,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(110),
                      onTap: () async {
                        final newStatus = !isOn;

                        await FirebaseFirestore.instance
                            .collection('user')
                            .doc(uid)
                            .collection('all_devices')
                            .doc(widget.deviceid)
                            .update({
                              'status': newStatus,
                              'togglesToday': FieldValue.increment(1),
                            });

                        await FirebaseFirestore.instance
                            .collection('user')
                            .doc(uid)
                            .collection('notifications')
                            .add({
                              'message':
                                  '$name has been ${newStatus ? 'turned ON' : 'turned OFF'}',
                              'timestamp': FieldValue.serverTimestamp(),
                              'deviceid': widget.deviceid,
                              'roomid': widget.roomid,
                            });

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '$name has been ${newStatus ? 'turned ON' : 'turned OFF'}',
                              ),
                            ),
                          );
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isOn ? activeGradient : inactiveGradient,
                          boxShadow: [
                            BoxShadow(
                              color: (isOn
                                      ? Colors.deepOrangeAccent
                                      : Colors.black26)
                                  .withOpacity(0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.power_settings_new,
                                color: Colors.white,
                                size: 60,
                                shadows: const [
                                  Shadow(
                                    color: Colors.black45,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isOn ? 'ON' : 'OFF',
                                style: const TextStyle(
                                  fontSize: 40,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black38,
                                      blurRadius: 5,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 60),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 24,
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Today\'s Usage Stats',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          Text('Toggles today: $togglesToday times'),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.timer),
                        tooltip: 'Set Timer',
                        onPressed: () => _pickTimer(context, data),
                      ),
                      IconButton(
                        icon: const Icon(Icons.schedule),
                        tooltip: 'Set Schedule',
                        onPressed: () => _pickSchedule(context),
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline),
                        tooltip: 'Device Details',
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Device details not implemented yet',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class SliderPercent extends StatelessWidget {
  final String deviceid;
  final String roomid;

  const SliderPercent({
    super.key,
    required this.deviceid,
    required this.roomid,
  });

  Color getColorByPercent(double percent, bool isDark) {
    if (percent < 30) return isDark ? Colors.lightGreenAccent : Colors.green;
    if (percent < 60) return isDark ? Colors.orangeAccent : Colors.orange;
    if (percent < 90)
      return isDark ? Colors.deepOrangeAccent : Colors.deepOrange;
    return isDark ? Colors.redAccent : Colors.red;
  }

  void _showTimerPicker(BuildContext context, DocumentReference docRef) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      final now = DateTime.now();
      DateTime selectedDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        picked.hour,
        picked.minute,
      );

      if (selectedDateTime.isBefore(now)) {
        selectedDateTime = selectedDateTime.add(const Duration(days: 1));
      }

      final duration = selectedDateTime.difference(now);

      await docRef.update({
        'timerDurationSeconds': duration.inSeconds,
        'timerSetAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Timer set for ${picked.format(context)} (in ${duration.inMinutes} minutes)',
          ),
        ),
      );
    }
  }

  void _showSchedulePicker(
    BuildContext context,
    DocumentReference docRef,
  ) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (pickedTime == null) return;

    final scheduleDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    try {
      await docRef.update({
        'scheduleTimestamp': scheduleDateTime.millisecondsSinceEpoch,
        'scheduleSetAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Schedule set for ${scheduleDateTime.toLocal()}'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to set schedule: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('User not logged in.')));
    }

    final docRef = FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('all_devices')
        .doc(deviceid);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Device Control'), centerTitle: true),
      body: StreamBuilder<DocumentSnapshot>(
        stream: docRef.snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          double speed = (data['value'] ?? 0).toDouble();
          bool status = (data['status'] ?? false);

          final progressColor = getColorByPercent(speed, isDark);

          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    deviceid, // Chỉ còn tên thiết bị, không có "Device:"
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SleekCircularSlider(
                    min: 0,
                    max: 100,
                    initialValue: speed,
                    appearance: CircularSliderAppearance(
                      size: 220,
                      startAngle: 270,
                      angleRange: 360,
                      customWidths: CustomSliderWidths(
                        progressBarWidth: 14,
                        trackWidth: 14,
                        handlerSize: 14,
                      ),
                      customColors: CustomSliderColors(
                        trackColor:
                            isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade300,
                        progressBarColor: progressColor,
                        dotColor: progressColor,
                        shadowColor: Colors.transparent,
                      ),
                      infoProperties: InfoProperties(
                        mainLabelStyle: theme.textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w300,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                      ),
                    ),
                    onChange:
                        (newSpeed) =>
                            docRef.update({'value': newSpeed.toInt()}),
                    innerWidget:
                        (value) => Center(
                          child: Text(
                            '${value.toInt()}%',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w300,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                        ),
                  ),
                  const SizedBox(height: 24),
                  Slider(
                    value: speed,
                    min: 0,
                    max: 100,
                    divisions: 20,
                    label: '${speed.toInt()}%',
                    activeColor: theme.colorScheme.primary,
                    onChanged: (newSpeed) {
                      docRef.update({'value': newSpeed.toInt()});
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _showTimerPicker(context, docRef),
                        icon: const Icon(Icons.timer),
                        label: const Text('Timer'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showSchedulePicker(context, docRef),
                        icon: const Icon(Icons.schedule),
                        label: const Text('Schedule'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final newStatus = !status;
                        docRef.update({'status': newStatus});
                      },
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child:
                            status
                                ? const Icon(
                                  Icons.power_settings_new,
                                  key: ValueKey('on'),
                                )
                                : const Icon(
                                  Icons.power_off,
                                  key: ValueKey('off'),
                                ),
                      ),
                      label: Text(
                        status ? 'Turn Off' : 'Turn On',
                        style: const TextStyle(fontSize: 18),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            status ? Colors.redAccent : Colors.green,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ButtonPercent extends StatelessWidget {
  final String deviceid;
  final String roomid;

  const ButtonPercent({
    super.key,
    required this.deviceid,
    required this.roomid,
  });

  Color tempToColor(double temp, ColorScheme scheme) {
    if (temp <= 23) {
      return Colors.blue;
    } else if (temp <= 30) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  void _showTimerPicker(BuildContext context, DocumentReference docRef) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final now = DateTime.now();
      final triggerTime = DateTime(
        now.year,
        now.month,
        now.day,
        picked.hour,
        picked.minute,
      );
      final timestamp = Timestamp.fromDate(triggerTime);
      await docRef.update({'timer': timestamp});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Timer set for ${picked.format(context)}')),
      );
    }
  }

  void _showSchedulePicker(
    BuildContext context,
    DocumentReference docRef,
  ) async {
    final now = DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
    );

    if (pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (pickedTime == null) return;

    final scheduleDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    try {
      await docRef.update({
        'scheduleTimestamp': scheduleDateTime.millisecondsSinceEpoch,
        'scheduleSetAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Schedule set for ${scheduleDateTime.toLocal()}'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to set schedule: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('User not logged in.')));
    }

    final docRef = FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('all_devices')
        .doc(deviceid);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Temperature Control'),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: docRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Device data not found.'));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final String deviceName = data['name'] ?? 'Device';
          double temperature = (data['value'] ?? 16).toDouble().clamp(
            16.0,
            40.0,
          );
          final progressColor = tempToColor(temperature, colorScheme);

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 40,
                  horizontal: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 👉 Đã sửa: Tên thiết bị căn giữa, to hơn, không có icon
                    Text(
                      deviceName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),

                    const SizedBox(height: 20),

                    SleekCircularSlider(
                      min: 16,
                      max: 40,
                      initialValue: temperature,
                      appearance: CircularSliderAppearance(
                        size: 240,
                        startAngle: 180,
                        angleRange: 180,
                        customWidths: CustomSliderWidths(
                          progressBarWidth: 12,
                          trackWidth: 12,
                          handlerSize: 10,
                        ),
                        customColors: CustomSliderColors(
                          trackColor:
                              isDark ? Colors.grey[700]! : Colors.blue.shade100,
                          progressBarColor: progressColor,
                          shadowColor: progressColor.withOpacity(0.3),
                          dotColor: colorScheme.onPrimary,
                        ),
                        infoProperties: InfoProperties(
                          mainLabelStyle: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 40,
                            fontWeight: FontWeight.w300,
                          ),
                          bottomLabelText: 'Current',
                          bottomLabelStyle: TextStyle(
                            color: colorScheme.secondary,
                            fontSize: 16,
                          ),
                          modifier: (double value) => '${value.toInt()}°C',
                        ),
                      ),
                      onChange: (newTemp) {
                        docRef.update({'value': newTemp.toInt().clamp(16, 40)});
                      },
                      innerWidget:
                          (value) => Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${value.toInt()}°C',
                                style: TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w300,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                    ),

                    const SizedBox(height: 30),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            final newTemp = (temperature - 1).clamp(16.0, 40.0);
                            docRef.update({'value': newTemp.toInt()});
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 6,
                          ),
                          child: const Icon(Icons.remove, size: 30),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            final newTemp = (temperature + 1).clamp(16.0, 40.0);
                            docRef.update({'value': newTemp.toInt()});
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 6,
                          ),
                          child: const Icon(Icons.add, size: 30),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _showTimerPicker(context, docRef),
                          icon: const Icon(Icons.timer),
                          label: const Text('Timer'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _showSchedulePicker(context, docRef),
                          icon: const Icon(Icons.schedule),
                          label: const Text('Schedule'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final newStatus = !(data['status'] ?? false);
                          docRef.update({'status': newStatus});
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              (data['status'] ?? false)
                                  ? Colors.red
                                  : Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 6,
                        ),
                        child: Text(
                          (data['status'] ?? false) ? 'Turn Off' : 'Turn On',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class LightControl extends StatefulWidget {
  final String deviceid;

  const LightControl({super.key, required this.deviceid});

  @override
  State<LightControl> createState() => _LightControlState();
}

class _LightControlState extends State<LightControl> {
  Color currentColor = Colors.white;
  double brightness = 100;
  bool isOn = true;

  late DocumentReference<Map<String, dynamic>> docRef;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    docRef = FirebaseFirestore.instance
        .collection('user')
        .doc(uid)
        .collection('all_devices')
        .doc(widget.deviceid);

    docRef.get().then((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          currentColor = Color(int.parse(data['color'] ?? '0xFFFFFFFF'));
          brightness = (data['value'] ?? 100).toDouble();
          isOn = data['status'] ?? true;
        });
      }
    });
  }

  void updateFirestore() {
    docRef.update({
      'color': currentColor.value.toString(),
      'value': brightness.toInt(),
      'status': isOn,
    });
  }

  Future<void> _showTimerPicker() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final now = DateTime.now();
      final triggerTime = DateTime(
        now.year,
        now.month,
        now.day,
        picked.hour,
        picked.minute,
      );
      final timestamp = Timestamp.fromDate(triggerTime);
      await docRef.update({'timer': timestamp});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Timer set for ${picked.format(context)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white70 : Colors.grey[700];

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        title: const Text('Light Control'),
        centerTitle: true,

        actions: [
          IconButton(
            icon: const Icon(Icons.timer),
            tooltip: 'Set Timer',
            onPressed: _showTimerPicker,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Đèn preview phóng to ở trên cùng
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: isOn ? Colors.white : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(90),
              ),
              child: Icon(
                Icons.lightbulb,
                size: 100,
                color:
                    isOn
                        ? currentColor.withOpacity(brightness / 100)
                        : Colors.grey.shade700,
              ),
            ),

            const SizedBox(height: 40),

            // Label COLOUR
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'COLOUR',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 16),

            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ColorPicker(
                pickerColor: currentColor,
                onColorChanged: (color) {
                  setState(() => currentColor = color);
                  updateFirestore();
                },
                showLabel: false,
                pickerAreaHeightPercent: 0.6,
                enableAlpha: false,
                displayThumbColor: true,
                paletteType: PaletteType.hsvWithHue,
              ),
            ),

            const SizedBox(height: 32),

            // Label BRIGHTNESS
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'BRIGHTNESS',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                  letterSpacing: 1.2,
                ),
              ),
            ),

            Slider(
              value: brightness,
              min: 0,
              max: 100,
              activeColor: isOn ? Colors.amber : Colors.grey,
              inactiveColor: isDark ? Colors.grey[700] : Colors.grey[300],
              onChanged:
                  isOn
                      ? (value) {
                        setState(() => brightness = value);
                        updateFirestore();
                      }
                      : null,
              divisions: 100,
              label: '${brightness.toInt()}%',
            ),

            const SizedBox(height: 32),

            Center(
              child: ElevatedButton(
                onPressed: () {
                  setState(() => isOn = !isOn);
                  updateFirestore();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isOn ? Colors.redAccent : Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(40),
                  ),
                  elevation: 6,
                  shadowColor:
                      isOn
                          ? Colors.redAccent.withOpacity(0.5)
                          : Colors.green.withOpacity(0.5),
                ),
                child: Text(
                  isOn ? 'Turn Off' : 'Turn On',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
