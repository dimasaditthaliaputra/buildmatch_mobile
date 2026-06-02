import 'package:buildmatch_mobile/core/theme/app_text_styles.dart';
import 'package:buildmatch_mobile/core/widgets/logo.dart';
import 'package:buildmatch_mobile/core/utils/snackbar_utils.dart';
import 'package:buildmatch_mobile/core/utils/permission_utils.dart';
import 'package:buildmatch_mobile/core/routes/app_router.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/global_background.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _initialized = false;
  bool _isImageReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      SnackbarUtils.suppressSnackbars = true;
      _initSplash();
    }
  }

  @override
  void dispose() {
    SnackbarUtils.suppressSnackbars = false;
    super.dispose();
  }

  Future<void> _initSplash() async {
    await precacheImage(
      const AssetImage('assets/icons/buildmatch.png'),
      context,
    );

    if (mounted) {
      setState(() {
        _isImageReady = true;
      });
    }

    // Biarkan logo splash screen tampil (misal 2 detik)
    await Future.delayed(const Duration(seconds: 2));

    // Setelah loading selesai, baru cek internet
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) {
      if (mounted) {
        SnackbarUtils.suppressSnackbars = false;
        context.go('/no-connection'); // Arahkan ke halaman terputus
      }
      return;
    }

    // Meminta izin sistem bawaan (Kamera, Lokasi, Media)
    await PermissionUtils.requestInitialPermissions();

    if (mounted) {
      SnackbarUtils.suppressSnackbars = false;
      try {
        final destination = await AppRouter.getHomeRouteForCurrentUser();
        if (mounted) {
          context.go(destination);
        }
      } catch (e) {
        if (mounted) {
          context.go('/auth');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isImageReady) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      );
    }

    return Scaffold(
      body: GlobalBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
             const Logo(),
              const SizedBox(height: 6),
              Text('BuildMatch', style: AppTextStyles.heading1Primary),
            ],
          ),
        ),
      ),
    );
  }
}
