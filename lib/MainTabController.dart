import 'package:flutter/material.dart';
import 'AllDevicesScreen.dart';
import 'HomeScreen.dart';
import 'NotificationScreen.dart';
import 'SettingsScreen.dart';
class MainTabController extends StatefulWidget {
  const MainTabController({super.key});
  @override
  State<MainTabController> createState() => _MainTabControllerState();
}

class _MainTabControllerState extends State<MainTabController> {
  int currentIndex = 3;

  final List<Widget> screens = [
     HomeScreen(),
    AllDevicesScreen(),
    NotificationScreen(),
   SettingsScreen(),
  ];

 @override
Widget build(BuildContext context) {
  return Scaffold(
    body: IndexedStack(
      index: currentIndex,
      children: screens,
    ),
    bottomNavigationBar: BottomNavigationBar(
      currentIndex: currentIndex,
      selectedItemColor: Colors.blue,
      unselectedItemColor: Colors.grey,
      onTap: (index) => setState(() => currentIndex = index),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
        BottomNavigationBarItem(icon: Icon(Icons.devices), label: "Devices"),
        BottomNavigationBarItem(icon: Icon(Icons.notifications), label: "Notifications"),
        BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Settings"),
      ],
    ),
  );
}
}
