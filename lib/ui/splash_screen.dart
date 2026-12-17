import 'dart:async';

import 'package:flutter/material.dart';

import 'login_screen.dart';

/// Layar pembuka aplikasi: animasi logo + tulisan "CampusFind",
/// lalu otomatis pindah ke layar Login.
class SplashScreen extends StatefulWidget {
  /// Layar tujuan setelah animasi selesai.
  final Widget next;

  const SplashScreen({super.key, this.next = const LoginScreen()});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Lama layar pembuka tampil sebelum pindah.
  static const Duration _tampil = Duration(milliseconds: 3000);

  late final AnimationController _masuk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  late final AnimationController _denyut = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  late final Animation<double> _logoSkala = CurvedAnimation(
    parent: _masuk,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
  );
  late final Animation<double> _logoMuncul = CurvedAnimation(
    parent: _masuk,
    curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
  );
  late final Animation<double> _teksMuncul = CurvedAnimation(
    parent: _masuk,
    curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
  );
  late final Animation<double> _slogan = CurvedAnimation(
    parent: _masuk,
    curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
  );

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _masuk.forward();
    _denyut.repeat();
    _timer = Timer(_tampil, _lanjut);
  }

  void _lanjut() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _masuk.dispose();
    _denyut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B2A6F), Color(0xFF1E2378), Color(0xFF1D4ED8)],
          ),
        ),
        child: Stack(
          children: [
            // Lingkaran dekorasi
            Positioned(
              top: -90,
              right: -70,
              child: _lingkaran(260, 0.07),
            ),
            Positioned(
              bottom: -110,
              left: -80,
              child: _lingkaran(300, 0.06),
            ),

            // Isi tengah
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _logo(),
                  const SizedBox(height: 34),
                  _judul(),
                  const SizedBox(height: 10),
                  FadeTransition(
                    opacity: _slogan,
                    child: const Text(
                      'Temukan & Kembalikan Barang Kampus',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        letterSpacing: 0.4,
                        color: Color(0xFFCBD5F5),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bagian bawah
            Positioned(
              left: 0,
              right: 0,
              bottom: 44,
              child: FadeTransition(
                opacity: _slogan,
                child: const Column(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Academic Assistant • BSI',
                      style: TextStyle(
                        fontSize: 11.5,
                        letterSpacing: 0.5,
                        color: Color(0xFF9FB0E8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lingkaran(double ukuran, double alpha) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }

  /// Logo: kotak putih + ikon pencarian, dengan cincin yang berdenyut.
  Widget _logo() {
    return AnimatedBuilder(
      animation: Listenable.merge([_masuk, _denyut]),
      builder: (context, _) {
        final t = _denyut.value; // 0 -> 1 berulang
        return FadeTransition(
          opacity: _logoMuncul,
          child: ScaleTransition(
            scale: _logoSkala,
            child: SizedBox(
              width: 190,
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Dua cincin berdenyut
                  for (final geser in const [0.0, 0.5])
                    _cincin(((t + geser) % 1.0)),
                  // Kotak logo
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 30,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.travel_explore_rounded,
                      size: 62,
                      color: Color(0xFF1E2378),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cincin(double p) {
    final ukuran = 112 + 78 * p;
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35 * (1 - p)),
          width: 2,
        ),
      ),
    );
  }

  /// Tulisan "CampusFind": muncul sambil naik dari bawah.
  Widget _judul() {
    return FadeTransition(
      opacity: _teksMuncul,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.6),
          end: Offset.zero,
        ).animate(_teksMuncul),
        child: RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 38,
              letterSpacing: -0.5,
              height: 1.1,
            ),
            children: [
              TextSpan(
                text: 'Campus',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w300,
                ),
              ),
              TextSpan(
                text: 'Find',
                style: TextStyle(
                  color: Color(0xFFFBBF24),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}