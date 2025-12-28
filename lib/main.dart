// import 'dart:async';
// import 'dart:io';
// import 'dart:typed_data';
// import 'dart:ui' as ui show window;

// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_device_apps/flutter_device_apps.dart';
// import 'package:permission_handler/permission_handler.dart';

// void main() {
//   runApp(MyApp());
// }

// class MyApp extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'App Automator',
//       theme: ThemeData(primarySwatch: Colors.blue),
//       home: HomeScreen(),
//     );
//   }
// }

// class HomeScreen extends StatefulWidget {
//   @override
//   _HomeScreenState createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
//   static const platform = MethodChannel('automate_channel');

// List<dynamic> _apps = [];
//   String? _selectedPackage;
//   Uint8List? _selectedIcon;
//   int _timerSeconds = 3;
//   Timer? _autoActionTimer;
//   String? _currentActivePackage;
//   bool _isServiceEnabled = false;

//   // Settings
//   bool _isSwipeMode = true;
//   double _swipeStartX = 0.5;
//   double _swipeStartY = 0.8;
//   double _swipeEndX = 0.5;
//   double _swipeEndY = 0.2;
//   int _gestureDurationMs = 500;
//   double _tapX = 0.5;
//   double _tapY = 0.5;
  
// @override
// void initState() {
//   super.initState();
//   WidgetsBinding.instance.addObserver(this); 
  
//   platform.setMethodCallHandler((call) async {
//     if (call.method == "onToggleState") {
//       // The Android side now sends a Map: {"isRunning": bool, "interval": int}
//       final bool isRunning = call.arguments["isRunning"];
//       final int newInterval = call.arguments["interval"];
      
//       setState(() {
//         _timerSeconds = newInterval; // Sync the timer with the floating menu
//       });

//       if (isRunning) {
//         _startAutomationTimer(); 
//       } else {
//         _stopAutomation();
//       }
//     }
//   });
  
//   _loadApps();
//   _setupAutomation(); 
// }
//   Future<void> _loadApps() async {
//     if (Platform.isAndroid) {
//       try {
//         List<dynamic> apps = await FlutterDeviceApps.listApps(
//           includeSystem: true,  // Skip system apps
//           onlyLaunchable: true,  // Only apps with launcher intent
//           includeIcons: false,   // Load icons on-demand for performance
//         );
//         setState(() {
//           _apps = apps;
//         });
//       } catch (e) {
//         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading apps: $e')));
//       }
//     } else {
//       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Android only')));
//     }
//   }

//   Future<void> _setupAutomation() async {
//     if (Platform.isAndroid) {
//       try {
//         _isServiceEnabled = await platform.invokeMethod('isAccessibilityEnabled');
//         setState(() {});
//         if (!_isServiceEnabled) {
//           await platform.invokeMethod('requestAccessibilityPermission');
//           // Re-check after request
//           await Future.delayed(Duration(seconds: 2));  // Give time for user to enable
//           _isServiceEnabled = await platform.invokeMethod('isAccessibilityEnabled');
//           setState(() {});
//         }
//         // Poll for current package and screen events (extend with real-time stream if needed)
//         Timer.periodic(Duration(seconds: 1), (timer) async {
//           _currentActivePackage = await platform.invokeMethod('getCurrentPackage');
//           setState(() {});
//           // Screen reading/detection: Logs to console via service; extend as needed
//         });
//       } catch (e) {
//         print('Automation setup error: $e');
//       }
//     }
//   }

//   Future<void> _performSwipe() async {
//     final size = ui.window.physicalSize / ui.window.devicePixelRatio;
//     try {
//       await platform.invokeMethod('performSwipe', {
//         'startX': _swipeStartX * size.width,
//         'startY': _swipeStartY * size.height,
//         'endX': _swipeEndX * size.width,
//         'endY': _swipeEndY * size.height,
//         'duration': _gestureDurationMs,
//       });
//       print('Performed swipe');
//     } catch (e) {
//       print('Swipe error: $e');
//     }
//   }

//   Future<void> _performTap() async {
//     final size = ui.window.physicalSize / ui.window.devicePixelRatio;
//     try {
//       await platform.invokeMethod('performTap', {
//         'x': _tapX * size.width,
//         'y': _tapY * size.height,
//       });
//       print('Performed tap');
//     } catch (e) {
//       print('Tap error: $e');
//     }
//   }
// void _startAutomationTimer() {
//   // Always cancel the old timer before starting a new one
//   _autoActionTimer?.cancel();
  
//   print("Automation starting with interval: $_timerSeconds seconds");
  
//   _autoActionTimer = Timer.periodic(Duration(seconds: _timerSeconds), (timer) async {
//     // Only perform actions if we are in the target app
//     if (_currentActivePackage == _selectedPackage) {
//       if (_isSwipeMode) {
//         await _performSwipe();
//       } else {
//         await _performTap();
//       }
//     } else {
//       print("Automation paused: Target app not in foreground");
//     }
//   });
// }

// void _startAutomation() async {
//   if (_selectedPackage == null) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Select an app first')));
//     return;
//   }
  
//   if (!_isServiceEnabled) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enable Accessibility Service first')));
//     return;
//   }

//   // Request "Display over other apps" permission
//   if (await Permission.systemAlertWindow.request().isGranted) {
//     try {
//       // 1. Show the floating bubble
//       await platform.invokeMethod('showOverlay');
//       // 2. Open the target app
//       FlutterDeviceApps.openApp(_selectedPackage!);
      
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Floating bubble active! Tap it to start $_selectedPackage'))
//       );
//     } catch (e) {
//       print("Error showing overlay: $e");
//     }
//   } else {
//     openAppSettings();
//   }
// }
//   void _stopAutomation() {
//     _autoActionTimer?.cancel();
//     _autoActionTimer = null;
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Automation stopped')));
//   }

//   @override
//   void dispose() {
//     _stopAutomation();
//     WidgetsBinding.instance.removeObserver(this); // Remove observer
//     super.dispose();
//   }

//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     // Check when the app comes back to the foreground
//     if (state == AppLifecycleState.resumed) {
//       _checkAccessibilityStatus();
//     }
//   }

// Future<void> _checkAccessibilityStatus() async {
//     try {
//       final bool isEnabled = await platform.invokeMethod('isAccessibilityEnabled');
//       if (_isServiceEnabled != isEnabled) {
//         setState(() {
//           _isServiceEnabled = isEnabled;
//         });
//       }
//     } catch (e) {
//       print('Status check error: $e');
//     }
//   }
  
//   @override
//   Widget build(BuildContext context) {
//     final screenHeight = MediaQuery.of(context).size.height;
//     return Scaffold(
//       appBar: AppBar(title: Text('App Automator')),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: EdgeInsets.all(16.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Card(
//                 child: Padding(
//                   padding: EdgeInsets.all(16.0),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text('Service Status: ${_isServiceEnabled ? "Enabled" : "Disabled"}', style: Theme.of(context).textTheme.titleMedium),
//                       if (!_isServiceEnabled) Text('Enable in Settings > Accessibility > App Automator Service'),
//                     ],
//                   ),
//                 ),
//               ),
//               SizedBox(height: 16),
//               TextField(
//                 keyboardType: TextInputType.number,
//                 decoration: InputDecoration(
//                   labelText: 'Timer (seconds, default 3)',
//                   border: OutlineInputBorder(),
//                 ),
//                 onChanged: (value) => _timerSeconds = int.tryParse(value) ?? 3,
//               ),
//               SizedBox(height: 16),
//               SwitchListTile(
//                 title: Text('Swipe Mode (vs Tap)'),
//                 value: _isSwipeMode,
//                 onChanged: (value) => setState(() => _isSwipeMode = value),
//               ),
//               if (_isSwipeMode) ...[
//                 _buildPositionField('Swipe Start X (0-1)', _swipeStartX, (v) => setState(() => _swipeStartX = v)),
//                 _buildPositionField('Swipe Start Y (0-1)', _swipeStartY, (v) => setState(() => _swipeStartY = v)),
//                 _buildPositionField('Swipe End X (0-1)', _swipeEndX, (v) => setState(() => _swipeEndX = v)),
//                 _buildPositionField('Swipe End Y (0-1)', _swipeEndY, (v) => setState(() => _swipeEndY = v)),
//                 TextField(
//                   keyboardType: TextInputType.number,
//                   decoration: InputDecoration(
//                     labelText: 'Gesture Duration (ms, default 500)',
//                     border: OutlineInputBorder(),
//                   ),
//                   onChanged: (value) => _gestureDurationMs = int.tryParse(value) ?? 500,
//                 ),
//               ] else ...[
//                 _buildPositionField('Tap X (0-1)', _tapX, (v) => setState(() => _tapX = v)),
//                 _buildPositionField('Tap Y (0-1)', _tapY, (v) => setState(() => _tapY = v)),
//               ],
//               SizedBox(height: 16),
//               Text('Installed Apps (Tap to select):', style: Theme.of(context).textTheme.titleMedium),
//               SizedBox(
//                 height: 300,
//                 child: _buildAppList(),
//               ),
//               SizedBox(height: 16),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                 children: [
//                   ElevatedButton(
//                     onPressed: _startAutomation,
//                     style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
//                     child: Text('Start Automation'),
//                   ),
//                   ElevatedButton(
//                     onPressed: _stopAutomation,
//                     style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
//                     child: Text('Stop'),
//                   ),
//                 ],
//               ),
//               SizedBox(height: 16),
//               Text('Current Active App: $_currentActivePackage', style: TextStyle(fontWeight: FontWeight.bold)),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildPositionField(String label, double value, Function(double) onChanged) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         TextField(
//           keyboardType: TextInputType.numberWithOptions(decimal: true),
//           decoration: InputDecoration(
//             labelText: label,
//             border: OutlineInputBorder(),
//           ),
//           onChanged: (v) => onChanged(double.tryParse(v) ?? value),
//         ),
//         Slider(
//           value: value,
//           min: 0.0,
//           max: 1.0,
//           divisions: 20,
//           label: value.toStringAsFixed(2),
//           onChanged: onChanged,
//         ),
//       ],
//     );
//   }

//   Widget _buildAppList() {
//     return ListView.builder(
//       itemCount: _apps.length,
//       itemBuilder: (context, index) {
//         final app = _apps[index];
//         return FutureBuilder<AppInfo?>(
//           future: FlutterDeviceApps.getApp(
//           app.packageName, 
//           includeIcon: true, // Must request the icon here
//         ),
//           builder: (context, snapshot) {
//        final iconBytes = snapshot.data?.iconBytes;
//             return ListTile(
//               leading: iconBytes != null ? Image.memory(iconBytes, width: 40, height: 40) : null,
//               title: Text(app.appName),
//               subtitle: Text(app.packageName),
//               selected: _selectedPackage == app.packageName,
//               trailing: _selectedPackage == app.packageName ? Icon(Icons.check, color: Colors.green) : null,
//               onTap: () async {
//                 setState(() {
//                   _selectedPackage = app.packageName;
//                   _selectedIcon = iconBytes;
//                 });
//                 // Preload icon if needed
//               },
//             );
//           },
//         );
//       },
//     );
//   }
// }



import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui show window;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Automator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const platform = MethodChannel('automate_channel');

  List<dynamic> _apps = [];
  String? _selectedPackage;
  int _timerSeconds = 3;
  Timer? _autoActionTimer;
  String? _currentActivePackage;
  bool _isServiceEnabled = false;

  // Settings
  String _actionMode = 'swipe'; // Changed from bool to String: 'swipe', 'tap', 'both'
  double _swipeStartX = 0.5;
  double _swipeStartY = 0.8;
  double _swipeEndX = 0.5;
  double _swipeEndY = 0.2;
  int _gestureDurationMs = 500;
  double _tapX = 0.5;
  double _tapY = 0.5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    platform.setMethodCallHandler((call) async {
      if (call.method == "onToggleState") {
        final bool isRunning = call.arguments["isRunning"];
        final int newInterval = call.arguments["interval"];

        setState(() {
          _timerSeconds = newInterval;
        });

        if (isRunning) {
          platform.invokeMethod('updatePreview', {'visible': false});
          _startAutomationTimer();
        } else {
          _stopAutomation();
        }
      }
    });

    _loadApps();
    _setupAutomation();
  }

  Future<void> _loadApps() async {
    if (Platform.isAndroid) {
      try {
        List<dynamic> apps = await FlutterDeviceApps.listApps(
          includeSystem: true,
          onlyLaunchable: true,
          includeIcons: false,
        );
        setState(() {
          _apps = apps;
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading apps: $e')));
      }
    }
  }

  Future<void> _setupAutomation() async {
    if (Platform.isAndroid) {
      try {
        _isServiceEnabled = await platform.invokeMethod('isAccessibilityEnabled');
        setState(() {});
        if (!_isServiceEnabled) {
          await platform.invokeMethod('requestAccessibilityPermission');
        }
        Timer.periodic(const Duration(seconds: 1), (timer) async {
          _currentActivePackage = await platform.invokeMethod('getCurrentPackage');
          if (mounted) setState(() {});
        });
      } catch (e) {
        print('Automation setup error: $e');
      }
    }
  }

  Future<void> _performSwipe() async {
    final size = ui.window.physicalSize;
    try {
      await platform.invokeMethod('performSwipe', {
        'startX': _swipeStartX * size.width,
        'startY': _swipeStartY * size.height,
        'endX': _swipeEndX * size.width,
        'endY': _swipeEndY * size.height,
        'duration': _gestureDurationMs,
      });
    } catch (e) {
      print('Swipe error: $e');
    }
  }

  Future<void> _performTap() async {
    final size = ui.window.physicalSize;
    try {
      await platform.invokeMethod('performTap', {
        'x': _tapX * size.width,
        'y': _tapY * size.height,
      });
    } catch (e) {
      print('Tap error: $e');
    }
  }

  void _startAutomationTimer() {
    _autoActionTimer?.cancel();
    _autoActionTimer = Timer.periodic(Duration(seconds: _timerSeconds), (timer) async {
      if (_currentActivePackage == _selectedPackage) {
        if (_actionMode == 'swipe') {
          await _performSwipe();
        } else if (_actionMode == 'tap') {
          await _performTap();
        } else if (_actionMode == 'both') {
          await _performTap();
          await Future.delayed(const Duration(milliseconds: 300));
          await _performSwipe();
        }
      }
    });
  }

  void _startAutomation() async {
    if (_selectedPackage == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select an app first')));
      return;
    }
    if (!_isServiceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enable Accessibility Service first')));
      return;
    }

    if (await Permission.systemAlertWindow.request().isGranted) {
      try {
        await platform.invokeMethod('showOverlay');
        FlutterDeviceApps.openApp(_selectedPackage!);
      } catch (e) {
        print("Error showing overlay: $e");
      }
    } else {
      openAppSettings();
    }
  }

  void _stopAutomation() {
    _autoActionTimer?.cancel();
    _autoActionTimer = null;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Automation stopped')));
  }

  void _updateVisualTarget() {
    final physicalSize = ui.window.physicalSize;
    platform.invokeMethod('updatePreview', {
      'visible': true,
      'isSwipe': _actionMode == 'swipe' || _actionMode == 'both',
      'isTap': _actionMode == 'tap' || _actionMode == 'both',
      'x': _tapX * physicalSize.width,
      'y': _tapY * physicalSize.height,
      'startX': _swipeStartX * physicalSize.width,
      'startY': _swipeStartY * physicalSize.height,
      'endX': _swipeEndX * physicalSize.width,
      'endY': _swipeEndY * physicalSize.height,
    });
  }

  @override
  void dispose() {
    _stopAutomation();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAccessibilityStatus();
    }
  }

  Future<void> _checkAccessibilityStatus() async {
    try {
      final bool isEnabled = await platform.invokeMethod('isAccessibilityEnabled');
      if (_isServiceEnabled != isEnabled) {
        setState(() => _isServiceEnabled = isEnabled);
      }
    } catch (e) {
      print('Status check error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Automator', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadApps,
          )
        ],
      ),
      body: Column(
        children: [
          _buildStatusHeader(theme),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildSectionTitle('Global Settings'),
                  _buildSettingsCard(theme),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Select Target App'),
                  const SizedBox(height: 8),
                  Container(
                    height: 250,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: _buildAppList(),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomActions(theme),
    );
  }

  Widget _buildStatusHeader(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isServiceEnabled ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
        border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isServiceEnabled ? Icons.check_circle : Icons.warning_amber_rounded,
                color: _isServiceEnabled ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 8),
              Text(
                'Accessibility Service: ${_isServiceEnabled ? "Active" : "Disabled"}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _isServiceEnabled ? Colors.green.shade800 : Colors.orange.shade800,
                ),
              ),
            ],
          ),
          if (!_isServiceEnabled)
            TextButton(
              onPressed: () => platform.invokeMethod('requestAccessibilityPermission'),
              child: const Text('Grant Permission'),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.1),
      ),
    );
  }

  Widget _buildSettingsCard(ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Execution Interval',
                suffixText: 'seconds',
                prefixIcon: Icon(Icons.timer_outlined),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => _timerSeconds = int.tryParse(value) ?? 3,
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'swipe', label: Text('Swipe'), icon: Icon(Icons.swipe_vertical)),
                ButtonSegment(value: 'tap', label: Text('Tap'), icon: Icon(Icons.touch_app)),
                ButtonSegment(value: 'both', label: Text('Both'), icon: Icon(Icons.add_circle_outline)),
              ],
              selected: {_actionMode},
              onSelectionChanged: (val) {
                setState(() {
                  _actionMode = val.first;
                });
                _updateVisualTarget();
              },
            ),
            const SizedBox(height: 16),
            
            // TAP SETTINGS (Visible in Tap or Both mode)
            if (_actionMode == 'tap' || _actionMode == 'both') ...[
              const Divider(),
              const Text("Tap Location", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              _buildPositionSlider('Tap X', _tapX, (v) { setState(() => _tapX = v); _updateVisualTarget(); }),
              _buildPositionSlider('Tap Y', _tapY, (v) { setState(() => _tapY = v); _updateVisualTarget(); }),
            ],

            // SWIPE SETTINGS (Visible in Swipe or Both mode)
            if (_actionMode == 'swipe' || _actionMode == 'both') ...[
              const Divider(),
              const Text("Swipe Settings", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              _buildPositionSlider('Start Y', _swipeStartY, (v) { setState(() => _swipeStartY = v); _updateVisualTarget(); }),
              _buildPositionSlider('End Y', _swipeEndY, (v) { setState(() => _swipeEndY = v); _updateVisualTarget(); }),
              const SizedBox(height: 8),
              TextField(
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (ms)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (value) => _gestureDurationMs = int.tryParse(value) ?? 500,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPositionSlider(String label, double value, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12)),
              Text(value.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Slider(
          value: value,
          min: 0.0,
          max: 1.0,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildAppList() {
    if (_apps.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: _apps.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final app = _apps[index];
        final isSelected = _selectedPackage == app.packageName;
   return FutureBuilder<AppInfo?>(
          future: FlutterDeviceApps.getApp(
          app.packageName, 
          includeIcon: true, // Must request the icon here
        ),
          builder: (context, snapshot) {
       final iconBytes = snapshot.data?.iconBytes;
            return ListTile(
                  leading: iconBytes != null ? Image.memory(iconBytes, width: 40, height: 40) : Icon(Icons.android),
              title: Text(app.appName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              subtitle: Text(app.packageName, style: const TextStyle(fontSize: 11)),
              selected: isSelected,
              selectedTileColor: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5),
              trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.deepPurple) : null,
              onTap: () {
                setState(() {
                  _selectedPackage = app.packageName;
                });
              },
            );
          }
        );
      },
    );
  }

  Widget _buildBottomActions(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _stopAutomation,
              icon: const Icon(Icons.stop),
              label: const Text('Stop'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: FilledButton.icon(
              onPressed: _startAutomation,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start'),
            ),
          ),
        ],
      ),
    );
  }
}