import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../models/programme.dart';
import '../models/student.dart';
import '../models/connectivity_log.dart';
import '../models/tour_location.dart';
import '../models/visit_history.dart';
import '../services/api_service.dart';
import '../services/connectivity_service.dart';
import '../services/storage_service.dart';
import '../services/tour_data_service.dart';
import '../services/notification_service.dart';
import '../utils/colors.dart';
import '../widgets/centered_list.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/emergency_card.dart';
import '../widgets/icon_badge.dart';
import '../widgets/info_row.dart';
import '../widgets/location_card.dart';
import '../widgets/notification_badge.dart';
import '../widgets/section_title.dart';
import '../widgets/stat_card.dart';
import '../widgets/world_clock_widget.dart';
import 'about_screen.dart';
import 'campus_tour_screen.dart';
import 'ar_guide_screen.dart';
import 'analytics_screen.dart';
import 'cloud_screen.dart';
import 'device_dashboard.dart';
import 'faculty_screen.dart';
import 'location_screen.dart';
import 'login_screen.dart';
import 'maps_screen.dart';
import 'notifications_screen.dart';
import 'programmes_screen.dart';
import 'registration_screen.dart';
import 'security_screen.dart';
import 'students_screen.dart';
import 'users_screen.dart';

// Activity 6.2 - shows the time like "10:35:15 AM".
String formatTime(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final period = t.hour < 12 ? 'AM' : 'PM';
  return '$hour:${two(t.minute)}:${two(t.second)} $period';
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  int selectedIndex = 0;

  // The API request used by the Analytics tab.
  late Future<List<dynamic>> usersFuture;

  // Week 4 - Activity 6: real-time synchronisation data.
  Timer? timer;
  int onlineUsers = 0;
  DateTime? lastUpdated;
  // Syncing... / Sync Successful / Sync Failed / Offline
  String syncStatus = 'Syncing...';

  // Week 4: student records saved with SharedPreferences (loaded on start).
  List<Student> registered = [];
  String deviceName = 'Detecting device...';

  // Week 6: true once the GPS has given a position (System Status > GPS).
  bool gpsActive = false;

  // Week 7 - live connectivity, offline visit queue and campus tour analytics.
  final ConnectivityService week7Connectivity = ConnectivityService();
  bool? week7Online;
  bool week7Syncing = false;
  List<TourLocation> week7Locations = [];
  List<VisitHistory> week7Visits = [];
  List<ConnectivityLog> week7ConnectivityLogs = [];
  DateTime? week7LastSync;
  int week7CompletedSyncs = 0;

  // Dynamic count of notifications currently stored in the notification inbox.
  int notificationCount = 0;

  // Model code -> real phone name
  final Map<String, String> deviceNames = {
    'CPH2159': 'OPPO Reno 5', // replace CPH2159 with YOUR code from the header
  };

  final List<String> pageTitles = [
    'LPU Dashboard',
    'Analytics',
    'Device Dashboard',
    'Settings',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    syncUsers();
    loadRegistered();
    loadDevice();
    initializeWeek7();
    loadNotificationCount();

    // Activity 6.1 - automatic refresh every 15 seconds.
    timer = Timer.periodic(
      const Duration(seconds: 15),
      (t) => syncUsers(silent: true),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    week7Connectivity.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Android may pause connectivity events while the app is in the background.
    if (state == AppLifecycleState.resumed) {
      unawaited(week7Connectivity
          .checkNow()
          .then(handleWeek7ConnectivityChange)
          .catchError((_) => handleWeek7ConnectivityChange(false)));
    }
  }

  Future<void> loadDevice() async {
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      if (mounted) {
        setState(() => deviceName =
            deviceNames[info.model] ?? '${info.manufacturer} ${info.model}');
      }
    } catch (_) {
      if (mounted) setState(() => deviceName = 'Unknown device');
    }
  }

  // Activity 5.2 / 6.3 - get the online users, then record how the sync went.
  // silent = true is used by the timer so the screens do not flash a spinner.
  Future<void> syncUsers({bool silent = false}) async {
    final request = fetchUsers();
    if (!silent) {
      setState(() {
        usersFuture = request;
        syncStatus = 'Syncing...';
      });
    }

    try {
      final users = await request;
      if (!mounted) return;
      setState(() {
        if (silent) usersFuture = SynchronousFuture(users);
        onlineUsers = users.length;
        lastUpdated = DateTime.now();
        syncStatus = 'Sync Successful';
      });
    } on SocketException {
      if (mounted) setState(() => syncStatus = 'Offline');
    } catch (_) {
      if (mounted) setState(() => syncStatus = 'Sync Failed');
    }
  }

  // Load the saved notification count for the AppBar badge.
  Future<void> loadNotificationCount() async {
    final count = await notificationService.getAppNotificationCount();
    if (!mounted) return;
    setState(() => notificationCount = count);
  }

  // The notification test controls and inbox are opened from the top-right icon.
  Future<void> openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    await loadNotificationCount();
  }

  // Week 7 - load the local tour records and synchronization statistics.
  Future<void> loadWeek7DashboardData() async {
    final locations = await TourDataService.loadLocations();
    final visits = await TourDataService.loadVisits();
    final logs = await TourDataService.loadConnectivityLogs();
    final lastSync = await TourDataService.loadLastSync();
    final completed = await TourDataService.loadCompletedSyncs();

    if (!mounted) return;
    setState(() {
      week7Locations = locations;
      week7Visits = visits;
      week7ConnectivityLogs = logs;
      week7LastSync = lastSync;
      week7CompletedSyncs = completed;
    });
  }

  Future<void> initializeWeek7() async {
    await loadWeek7DashboardData();
    try {
      final online = await week7Connectivity.checkNow();
      handleWeek7ConnectivityChange(online);
      week7Connectivity.startMonitoring(handleWeek7ConnectivityChange);
    } catch (_) {
      handleWeek7ConnectivityChange(false);
      week7Connectivity.startMonitoring(handleWeek7ConnectivityChange);
    }
  }

  void handleWeek7ConnectivityChange(bool online) {
    final changed = week7Online == null || week7Online != online;
    if (mounted) setState(() => week7Online = online);

    if (changed) {
      unawaited(() async {
        await TourDataService.addConnectivityLog(online);
        if (mounted) await loadWeek7DashboardData();
      }());
    }

    // Automatically upload locally saved visits when the device reconnects.
    if (online && changed) {
      unawaited(syncWeek7Records(silent: true));
    }
  }

  Future<void> syncWeek7Records({bool silent = false}) async {
    if (week7Syncing) return;
    if (week7Online != true) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You are offline. Records remain saved on this device.')),
        );
      }
      return;
    }

    if (mounted) setState(() => week7Syncing = true);
    try {
      final result = await TourDataService.syncPendingRecords();
      await loadWeek7DashboardData();
      if (!silent && mounted) {
        final message = result.recordsSynced == 0
            ? 'Everything is already synchronized.'
            : '${result.recordsSynced} visit record(s) synchronized.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (_) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sync was not completed. Check your internet and Firebase setup.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => week7Syncing = false);
    }
  }

  // Exercise 7: read the saved records again (also runs after an app restart).
  Future<void> loadRegistered() async {
    final students = await loadStudents();
    if (mounted) setState(() => registered = students);
  }

  // Exercise 8 - the totals are recalculated from the saved records.
  Future<void> refreshDashboard() async {
    await loadRegistered();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dashboard refreshed.')),
    );
  }

  // Settings > Reset Database.
  Future<void> resetDatabase() async {
    final ok = await confirmDialog(
      context,
      'Reset Database',
      'This will delete ALL saved student records. Continue?',
    );
    if (!ok) return;

    await clearStudents();
    await loadRegistered();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Database reset.')),
    );
  }

  // Pull down on the Home page to refresh everything.
  Future<void> refreshAll() async {
    await loadRegistered();
    await syncUsers();
    await loadWeek7DashboardData();
  }

  // Week 6 - Logout: back to the fingerprint login (the dashboard is locked again).
  void logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // Opens a page, then refreshes the student counts when we come back.
  void openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    ).then((_) {
      loadRegistered();
      loadWeek7DashboardData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      appBar: AppBar(
        // Top-left: menu button + quick "Register" button (like a login button).
        leadingWidth: 100,
        leading: Row(
          children: [
            IconButton(
              tooltip: 'Menu',
              icon: const Icon(Icons.menu),
              onPressed: () => scaffoldKey.currentState?.openDrawer(),
            ),
            IconButton(
              tooltip: 'Register New Student',
              icon: const Icon(Icons.person_add),
              onPressed: () => openPage(const RegistrationScreen()),
            ),
          ],
        ),
        title: Text(pageTitles[selectedIndex]),
        actions: [
          // Exercise 2: About LPU is opened from an AppBar button.
          IconButton(
            tooltip: 'About LPU',
            icon: const Icon(Icons.info_outline),
            onPressed: () => openPage(const AboutScreen()),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: openNotifications,
            icon: NotificationBadge(count: notificationCount),
          ),
        ],
      ),
      drawer: buildDrawer(),
      body: IndexedStack(
        index: selectedIndex,
        children: [
          buildHomePage(),
          AnalyticsScreen(
            future: usersFuture,
            onRetry: () => syncUsers(),
            registered: registered,
          ),
          // Week 5 - Device Monitoring Dashboard (sensors only run while open).
          selectedIndex == 2 ? const DeviceDashboard() : const SizedBox(),
          buildSettingsPage(),
        ],
      ),
      // Activity 6.3 - manual synchronisation (Home page only).
      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton(
              tooltip: 'Sync Data',
              backgroundColor: lpuRed,
              foregroundColor: lpuWhite,
              onPressed: () => syncUsers(),
              child: const Icon(Icons.sync),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() => selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.phone_android_outlined),
            selectedIcon: Icon(Icons.phone_android),
            label: 'Device',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  // ---------- Left-side menu (the only place that opens these pages) ----------

  Widget drawerLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.black54,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget drawerItem(IconData icon, String title, Widget page) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context); // close the drawer
        openPage(page);
      },
    );
  }

  Widget buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: lpuRed),
            currentAccountPicture: CircleAvatar(
              backgroundColor: lpuWhite,
              child: Icon(Icons.person, size: 40, color: lpuRed),
            ),
            accountName: Text('Clyde Ivan Lucido'),
            accountEmail: Text('Bachelor of Science in Information Technology'),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Dashboard'),
            onTap: () {
              Navigator.pop(context);
              setState(() => selectedIndex = 0);
            },
          ),
          drawerLabel('STUDENTS'),
          drawerItem(
            Icons.how_to_reg,
            'Register New Student',
            const RegistrationScreen(),
          ),
          drawerItem(
            Icons.groups,
            'Manage Student Records',
            const StudentsScreen(),
          ),
          drawerLabel('CAMPUS'),
          drawerItem(Icons.badge, 'Faculty Directory', const FacultyScreen()),
          drawerItem(Icons.school, 'CCS Programmes', const ProgrammesScreen()),
          // Exercise 10 - Online Directory page opened from the Dashboard.
          drawerItem(
            Icons.cloud_download,
            'Online Directory (API Users)',
            const UsersScreen(),
          ),
          drawerItem(Icons.explore_rounded, 'Campus Tour Guide', const CampusTourScreen()),
          drawerLabel('SMART SERVICES'),
          drawerItem(Icons.my_location, 'GPS Location', const LocationScreen()),
          drawerItem(Icons.map, 'Map', const MapScreen()),
          drawerItem(Icons.cloud_sync, 'Cloud Task Manager', const CloudScreen()),
          drawerLabel('INFORMATION'),
          drawerItem(Icons.info_outline, 'About LPU', const AboutScreen()),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () {
              Navigator.pop(context); // close the drawer
              logout();
            },
          ),
        ],
      ),
    );
  }

  // ---------- Home page: dashboard overview ----------

  Widget buildHomePage() {
    final double width = MediaQuery.of(context).size.width;
    final bool isTablet = width > 600;

    // Dashboard statistics - recalculated from the saved records.
    final int totalStudents =
        programmes.fold<int>(0, (sum, p) => sum + p.totalWith(registered));

    double gradeSum = 0;
    Student? top; // the student with the highest grade
    for (final s in registered) {
      gradeSum += s.grade;
      if (top == null || s.grade > top.grade) top = s;
    }
    final String average =
        top == null ? 'N/A' : (gradeSum / registered.length).toStringAsFixed(2);
    final String highest = top == null ? 'N/A' : top.grade.toStringAsFixed(2);

    // Exercise 1 - four statistic cards in a GridView.
    final List<Widget> gridCards = [
      StatCard(
        icon: Icons.people,
        value: '$totalStudents',
        label: 'Total Students',
      ),
      StatCard(
        icon: Icons.grade,
        value: average,
        label: 'Average Grade',
      ),
      StatCard(
        icon: Icons.emoji_events,
        value: top?.name ?? 'N/A',
        label: 'Top Performer',
      ),
      StatCard(
        icon: Icons.cloud_done,
        value: lastUpdated == null ? '--' : '$onlineUsers',
        label: 'Online Users',
      ),
    ];

    // Exercise 7 (Week 1) - phone: vertical (Column), tablet: horizontal (Row).
    final List<Widget> statCards = [
      StatCard(icon: Icons.star, value: highest, label: 'Highest Grade'),
      StatCard(
        icon: Icons.school,
        value: '${programmes.length}',
        label: 'Active Programs',
      ),
      const StatCard(
        icon: Icons.location_city,
        value: '1st Sem',
        label: 'Current Semester',
      ),
    ];

    // Network and API status now come from the latest sync.
    final bool loading = syncStatus == 'Syncing...' && lastUpdated == null;
    final bool failed = syncStatus == 'Sync Failed' || syncStatus == 'Offline';
    final String networkStatus =
        loading ? 'Checking...' : (syncStatus == 'Offline' ? 'Offline' : 'Online');
    final String apiStatus =
        loading ? 'Connecting...' : (failed ? 'Not Connected' : 'Connected');
    final Color statusColor =
        loading ? Colors.orange : (failed ? lpuRed : Colors.green.shade700);

    String activity = 'Fetching data from the API...';
    if (syncStatus == 'Sync Successful') {
      activity = 'Synced $onlineUsers user records from the API';
    } else if (failed) {
      activity = 'Last API request failed';
    }

    return RefreshIndicator(
      onRefresh: refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildHeader(),

            const SizedBox(height: 16),

            // Exercise 8 - Dashboard Refresh button.
            Row(
              children: [
                const Expanded(child: SectionTitle('Dashboard Overview')),
                TextButton.icon(
                  onPressed: refreshDashboard,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            ),

            GridView.count(
              crossAxisCount: isTablet ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.0,
              children: gridCards,
            ),

            isTablet
                ? Row(children: [for (final c in statCards) Expanded(child: c)])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: statCards,
                  ),

            const SizedBox(height: 20),

            // ---------- Week 7: Connectivity Analytics and Campus Tour ----------
            buildWeek7Dashboard(isTablet),

            const SizedBox(height: 20),

            // ---------- Week 6: Smart Connected Dashboard modules ----------
            const SectionTitle('Current Location'),
            const SizedBox(height: 8),
            LocationCard(
              onStatus: (active) {
                if (mounted) setState(() => gpsActive = active);
              },
            ),

            const SizedBox(height: 20),

            const SectionTitle('Emergency Contacts'),
            const SizedBox(height: 8),
            const EmergencyCard(),

            const SizedBox(height: 20),

            const SectionTitle('Cloud Tasks'),
            Card(
              child: ListTile(
                leading: const IconBadge(Icons.cloud_sync),
                title: const Text('Cloud Task Manager'),
                subtitle: const Text('Add, edit and delete tasks synced with Firebase'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openPage(const CloudScreen()),
              ),
            ),

            const SizedBox(height: 20),

            // Last Sync Time = "Last Updated" in this Sync Status card.
            const SectionTitle('Sync Status'),

            buildSyncCard(),

            const SizedBox(height: 20),

            const SectionTitle('System Status'),

            GridView.count(
              crossAxisCount: isTablet ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.3,
              children: [
                StatusCard(
                  title: 'Network',
                  status: networkStatus,
                  icon: Icons.wifi,
                  statusColor: statusColor,
                ),
                StatusCard(
                  title: 'GPS',
                  status: gpsActive ? 'Active' : 'Inactive',
                  icon: Icons.location_on,
                  statusColor: gpsActive ? Colors.green.shade700 : null,
                ),
                StatusCard(
                  title: 'API',
                  status: apiStatus,
                  icon: Icons.cloud,
                  statusColor: statusColor,
                ),
                StatusCard(
                  title: 'Storage',
                  status: 'Available',
                  icon: Icons.storage,
                  statusColor: Colors.green.shade700,
                ),
              ],
            ),

            const SizedBox(height: 20),

            const SectionTitle('World Clock'),

            const WorldClockWidget(),

            const SizedBox(height: 20),

            const SectionTitle('Recent Activity'),

            Card(
              child: ListTile(
                leading: const IconBadge(Icons.history),
                title: Text(activity),
              ),
            ),

            Card(
              child: ListTile(
                leading: const IconBadge(Icons.how_to_reg),
                title: Text('${registered.length} student(s) registered on this phone'),
              ),
            ),

            const SizedBox(height: 20),

            // Week 6 - Logout module.
            OutlinedButton.icon(
              onPressed: logout,
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
            ),

            const SizedBox(height: 72), // space so the sync button never covers a card
          ],
        ),
      ),
    );
  }

  // Week 7 - compact analytics cards, recent connectivity logs and tour shortcuts.
  Widget buildWeek7Dashboard(bool isTablet) {
    final pendingRecords =
        week7Visits.where((visit) => !visit.synced).length +
        week7Locations.where((location) => !location.synced).length;
    final visitedLocations = week7Visits.map((visit) => visit.location).toSet().length;
    final bookmarks = week7Locations.where((location) => location.bookmarked).length;
    final networkText = week7Online == null
        ? 'CHECKING'
        : (week7Online! ? 'ONLINE' : 'OFFLINE');
    final networkColor = week7Online == null
        ? lpuWarning
        : (week7Online! ? lpuSuccess : lpuError);
    final lastSyncText = week7LastSync == null
        ? 'Not yet'
        : DateFormat('h:mm a').format(week7LastSync!);

    final metrics = <Widget>[
      week7MetricCard(
        icon: week7Online == true ? Icons.wifi_rounded : Icons.wifi_off_rounded,
        label: 'Network Status',
        value: networkText,
        accent: networkColor,
      ),
      week7MetricCard(
        icon: Icons.schedule_rounded,
        label: 'Last Sync',
        value: lastSyncText,
        accent: lpuNavy,
      ),
      week7MetricCard(
        icon: Icons.cloud_upload_rounded,
        label: 'Pending Records',
        value: '$pendingRecords',
        accent: pendingRecords > 0 ? lpuWarning : lpuSuccess,
      ),
      week7MetricCard(
        icon: Icons.qr_code_rounded,
        label: 'Pending Visit Uploads',
        value: '${week7Visits.where((visit) => !visit.synced).length}',
        accent: week7Visits.any((visit) => !visit.synced) ? lpuWarning : lpuSuccess,
      ),
      week7MetricCard(
        icon: Icons.storage_rounded,
        label: 'Total Records',
        value: '${week7Locations.length + week7Visits.length}',
        accent: lpuRed,
      ),
      week7MetricCard(
        icon: Icons.cloud_done_rounded,
        label: 'Completed Syncs',
        value: '$week7CompletedSyncs',
        accent: lpuSuccess,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Connectivity Analytics'),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: isTablet ? 3 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: isTablet ? 1.75 : 1.42,
          children: metrics,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'Last Sync Time: ${week7LastSync == null ? '--' : DateFormat('MMM d, h:mm a').format(week7LastSync!)}',
                style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 12),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton.icon(
              onPressed: week7Syncing ? null : () => syncWeek7Records(),
              icon: week7Syncing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: lpuWhite),
                    )
                  : const Icon(Icons.sync_rounded, size: 18),
              label: Text(week7Syncing ? 'Syncing' : 'SYNC NOW'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE4E8EF)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.network_check_rounded, color: lpuRed),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Recent Connectivity Events',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      'Latest 5',
                      style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 11),
                    ),
                  ],
                ),
                const Divider(height: 18),
                if (week7ConnectivityLogs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No connectivity changes recorded yet.'),
                  )
                else
                  for (final log in week7ConnectivityLogs.take(5))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Icon(
                            log.status == 'ONLINE'
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                            size: 18,
                            color: log.status == 'ONLINE' ? lpuSuccess : lpuError,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              log.status,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            DateFormat('MMM d  •  h:mm a').format(log.timestamp),
                            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(child: SectionTitle('Smart Campus Tour Guide')),
            TextButton.icon(
              onPressed: () => openPage(const CampusTourScreen()),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Open'),
            ),
          ],
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [lpuDarkRed, lpuRed, Color(0xFFCF4D56)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: lpuRed.withValues(alpha: 0.16),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.explore_rounded, color: lpuWhite, size: 25),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Explore the Campus',
                      style: TextStyle(
                        color: lpuWhite,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_outward_rounded, color: Colors.white70),
                ],
              ),
              const SizedBox(height: 7),
              const Text(
                'Find campus locations, save bookmarks and record your visits.',
                style: TextStyle(color: Colors.white70, height: 1.35),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: tourQuickStat('LOCATIONS', '${week7Locations.length}'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: tourQuickStat(
                      'VISITED',
                      '$visitedLocations/${week7Locations.isEmpty ? 0 : week7Locations.length}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: tourQuickStat('BOOKMARKS', '$bookmarks')),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => openPage(const CampusTourScreen()),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('OPEN CAMPUS TOUR GUIDE'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: lpuWhite,
                    side: const BorderSide(color: Colors.white70),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => openPage(const ARGuideScreen()),
                  icon: const Icon(Icons.view_in_ar_rounded),
                  label: const Text('LAUNCH AR CAMPUS GUIDE'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: lpuWhite,
                    side: const BorderSide(color: Colors.white70),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget week7MetricCard({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: lpuWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 19),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.blueGrey.shade700,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget tourQuickStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: lpuWhite,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  // Exercises 11 and 12 - Sync Status Card with a visual indicator.
  Widget buildSyncCard() {
    IconData icon = Icons.sync;
    Color color = Colors.orange;
    if (syncStatus == 'Sync Successful') {
      icon = Icons.check_circle;
      color = Colors.green.shade700;
    } else if (syncStatus == 'Sync Failed') {
      icon = Icons.error;
      color = lpuRed;
    } else if (syncStatus == 'Offline') {
      icon = Icons.wifi_off;
      color = Colors.grey.shade700;
    }

    final updated = lastUpdated;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Text(
                  syncStatus,
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            InfoRow(
              icon: Icons.wifi,
              text: 'Online: ${syncStatus == 'Offline' ? 'No' : 'Yes'}',
            ),
            InfoRow(
              icon: Icons.access_time,
              text: 'Last Updated: ${updated == null ? '--' : formatTime(updated)}',
            ),
            InfoRow(
              icon: Icons.people,
              text: 'Users Retrieved: $onlineUsers',
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Settings tab ----------

  Widget buildSettingsPage() {
    return CenteredList(
      children: [
        Card(
          child: ListTile(
            leading: const IconBadge(Icons.refresh),
            title: const Text('Refresh Dashboard'),
            subtitle: const Text('Recalculate total, average and highest grade'),
            onTap: refreshDashboard,
          ),
        ),
        Card(
          child: ListTile(
            leading: const IconBadge(Icons.sync),
            title: const Text('Sync Data'),
            subtitle: const Text('Get the latest online users from the API'),
            onTap: () => syncUsers(),
          ),
        ),
        Card(
          child: ListTile(
            leading: const IconBadge(Icons.security),
            title: const Text('Security Center'),
            subtitle: const Text('Fingerprint, face, last login and access status'),
            onTap: () => openPage(const SecurityScreen()),
          ),
        ),
        Card(
          child: ListTile(
            leading: const IconBadge(Icons.delete_forever),
            title: const Text('Reset Database'),
            subtitle: const Text('Delete all saved student records'),
            onTap: resetDatabase,
          ),
        ),
      ],
    );
  }

  // Welcome banner: logo on top, then profile, name, course and device.
  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [lpuRed, lpuDarkRed],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logo at the top center
          Center(
            child: CircleAvatar(
              radius: 36,
              backgroundColor: lpuWhite,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Image.asset(
                  'assets/images/LPU_CAVITE.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.school, size: 36, color: lpuRed),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Lyceum of the Philippines University - Cavite',
            textAlign: TextAlign.center,
            style: TextStyle(color: lpuWhite, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const Divider(color: Colors.white24, height: 28),

          // Profile icon + welcome + name
          const Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: lpuWhite,
                child: Icon(Icons.person, size: 34, color: lpuRed),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: TextStyle(color: Colors.white70),
                    ),
                    Text(
                      'Clyde Ivan Lucido',
                      style: TextStyle(
                        color: lpuWhite,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Course
          const Text(
            'Bachelor of Science in Information Technology - Web and Mobile Development',
            style: TextStyle(color: lpuWhite),
          ),
          const SizedBox(height: 8),

          // Device name (detected automatically)
          Row(
            children: [
              const Icon(Icons.phone_android, size: 16, color: Colors.white70),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  deviceName,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

}

class StatusCard extends StatelessWidget {
  final String title;
  final String status;
  final IconData icon;
  final Color? statusColor;

  const StatusCard({
    super.key,
    required this.title,
    required this.status,
    required this.icon,
    this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconBadge(icon),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            status,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: statusColor,
              fontWeight: statusColor == null ? null : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
