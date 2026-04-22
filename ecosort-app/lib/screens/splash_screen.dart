import 'dart:async';

import 'package:flutter/material.dart';

import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/pickup_prefs_service.dart';
import '../widgets/app_page_route.dart';
import 'admin/admin_dashboard_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);

    _routeFromSession();
  }

  Future<void> _routeFromSession() async {
    // Prime admin + prefs caches in parallel with the splash animation
    // so the home/admin screen renders with accurate state on first
    // frame.
    final user = AuthService.instance.currentUser;
    var isAdmin = false;
    final primeFutures = <Future<void>>[
      Future<void>.delayed(const Duration(seconds: 2)),
    ];
    if (user != null) {
      primeFutures.add(
        AdminService.instance.isAdmin(forceRefresh: true).then((value) {
          isAdmin = value;
        }),
      );
      primeFutures.add(PickupPrefsService.instance.load());
    }
    await Future.wait(primeFutures);

    if (!mounted) return;

    final Widget destination;
    if (user == null) {
      destination = const LoginScreen();
    } else if (isAdmin) {
      destination = const AdminDashboardScreen();
    } else {
      destination = const HomeScreen();
    }

    Navigator.of(context).pushReplacement(
      AppPageRoute(child: destination),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE9F8F4),
              Color(0xFFDDF3F6),
              Color(0xFFF4FAFB),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 98,
                height: 98,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F7B6C), Color(0xFF1FA3A0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2A0F7B6C),
                      blurRadius: 22,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.recycling_rounded,
                  size: 50,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'EcoSort',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 6),
              const Text(
                'Sort Smart. Live Green.',
                style: TextStyle(
                  color: Color(0xFF5B7171),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: 140,
                child: AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return LinearProgressIndicator(
                      value: _animationController.value,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(12),
                      color: const Color(0xFF0F7B6C),
                      backgroundColor: const Color(0xFFCAE5E8),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
