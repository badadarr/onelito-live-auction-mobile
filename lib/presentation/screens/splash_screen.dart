import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/auction_controller.dart';
import '../controllers/server_discovery_controller.dart';
import 'dashboard_operator_screen.dart';
import 'widgets/server_discovery_dialog.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutBack,
      ),
    );

    _animController.forward();

    // Start server connection & discovery workflow
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(serverDiscoveryProvider.notifier).startDiscovery();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  /// Direct navigation to Dashboard Operator Console (DevBadar GET /events/live spec)
  void _navigateToDashboard() {
    ref.read(auctionControllerProvider.notifier).initialize();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardOperatorScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ServerDiscoveryState>(serverDiscoveryProvider, (previous, next) {
      if (next.status == DiscoveryStatus.connected) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            _navigateToDashboard();
          }
        });
      }
    });

    final discoveryState = ref.watch(serverDiscoveryProvider);
    final isLoading = discoveryState.status == DiscoveryStatus.checkingWifi ||
        discoveryState.status == DiscoveryStatus.scanningNetwork ||
        discoveryState.status == DiscoveryStatus.validatingServer ||
        discoveryState.status == DiscoveryStatus.initial;

    final isFailed = discoveryState.status == DiscoveryStatus.wifiNotConnected ||
        discoveryState.status == DiscoveryStatus.serverNotFound ||
        discoveryState.status == DiscoveryStatus.enteredAddressNotFound ||
        discoveryState.status == DiscoveryStatus.error;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated Logo
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: Colors.white.withValues(alpha: 0.03),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blueAccent.withValues(alpha: 0.15),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/logo/onelito-logo.jpg',
                          height: 140,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.gavel,
                              size: 100,
                              color: Colors.blueAccent,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Title
                const Text(
                  'ONELITO LIVE AUCTION',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.0,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Operator Control Console',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white54,
                    letterSpacing: 1.2,
                  ),
                ),

                const SizedBox(height: 40),

                // Discovery Progress & Status Card
                SizedBox(
                  width: 480,
                  child: Card(
                    color: const Color(0xFF1E1E1E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isFailed
                            ? Colors.redAccent.withValues(alpha: 0.5)
                            : Colors.blueAccent.withValues(alpha: 0.3),
                      ),
                    ),
                    elevation: 8,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLoading) ...[
                            const SizedBox(
                              height: 36,
                              width: 36,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          if (discoveryState.status == DiscoveryStatus.connected) ...[
                            const Icon(
                              Icons.check_circle,
                              color: Colors.greenAccent,
                              size: 40,
                            ),
                            const SizedBox(height: 12),
                          ],

                          if (isFailed) ...[
                            const Icon(
                              Icons.error_outline,
                              color: Colors.redAccent,
                              size: 40,
                            ),
                            const SizedBox(height: 12),
                          ],

                          Text(
                            discoveryState.statusMessage.isNotEmpty
                                ? discoveryState.statusMessage
                                : 'Connecting to Server...',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: isFailed
                                  ? Colors.redAccent
                                  : (discoveryState.status == DiscoveryStatus.connected
                                      ? Colors.greenAccent
                                      : Colors.white.withValues(alpha: 0.87)),
                            ),
                          ),

                          if (isFailed) ...[
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blueAccent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                  ),
                                  onPressed: () {
                                    ref
                                        .read(serverDiscoveryProvider.notifier)
                                        .startDiscovery();
                                  },
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: const Text('Retry Connection'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white70,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                  ),
                                  onPressed: () {
                                    ServerDiscoveryDialog.show(context);
                                  },
                                  icon: const Icon(Icons.settings_remote, size: 18),
                                  label: const Text('Manual IP'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
