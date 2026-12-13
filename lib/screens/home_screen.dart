import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import 'announcements_screen.dart';
import 'events_screen.dart';
import 'schedule_screen.dart';
import 'notifications_screen.dart';
import '../features/students/presentation/screens/student_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _unreadCount = 0;

  final ApiService _apiService = ApiService();

  final List<Widget> _screens = const [
    AnnouncementsScreen(),
    EventsScreen(),
    ScheduleScreen(),
    NotificationsScreen(),
    StudentListScreen(),
  ];

  final List<String> _titles = const [
    'Announcements',
    'Events',
    'Schedule',
    'Notifications',
    'Students',
  ];

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    try {
      final result = await _apiService.getNotifications();

      if (!mounted) return;

      setState(() {
        _unreadCount = result['unread_count'] ?? 0;
      });
    } catch (e) {
      // Do not break the Home screen if badge loading fails.
    }
  }

  void _changePage(int index) {
    setState(() {
      _currentIndex = index;
    });

    // Refresh the unread count whenever the user changes tabs.
    _loadUnreadCount();
  }

  void _openProfile() {
    context.push('/profile');
  }

  Widget _notificationIcon({required IconData icon}) {
    return Badge(
      isLabelVisible: _unreadCount > 0,
      label: Text(_unreadCount > 99 ? '99+' : '$_unreadCount'),
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _currentIndex == 4
          ? null
          : AppBar(
              title: Text(_titles[_currentIndex]),
              actions: [
                IconButton(
                  tooltip: 'Profile',
                  onPressed: _openProfile,
                  icon: const Icon(Icons.account_circle_outlined),
                ),
              ],
            ),
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _changePage,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: 'Announcements',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Events',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: _notificationIcon(icon: Icons.notifications_outlined),
            selectedIcon: _notificationIcon(icon: Icons.notifications),
            label: 'Notifications',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_alt_outlined),
            selectedIcon: Icon(Icons.people_alt),
            label: 'Students',
          ),
        ],
      ),
    );
  }
}
