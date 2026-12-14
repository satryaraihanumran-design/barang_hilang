import 'package:flutter/material.dart';

import 'package:supabase_flutter/supabase_flutter.dart';


class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();

  /// 1 = masukkan email, 2 = masukkan password baru
  int _langkah = 1;

  /// Email yang sudah dipastikan terdaftar (dipakai di langkah 2).
  String _emailOk = '';

  bool _showPassword = false;
  bool _showConfirm = false;
  bool _saving = false;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void _snack(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.redAccent,
        ),
      );
  }

  String _pesanError(Object e) {
    if (e is PostgrestException) {
      if (e.code == 'PGRST202' ||
          e.message.contains('Could not find the function')) {
        return 'Fungsi database belum terpasang. Jalankan '
            'tambah_lupa_sandi_email.sql di SQL Editor Supabase.';
      }
      return e.message;
    }
    return 'Gagal terhubung ke server. Periksa koneksi internet.';
  }

  /// LANGKAH 1: cek apakah email terdaftar. Jika ya -> lanjut ke langkah 2.
  Future<void> _lanjut() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final ada = await _db.rpc(
        'cek_email_pengguna',
        params: {'p_email': emailController.text.trim()},
      );
      if (!mounted) return;
      if (ada == true) {
        setState(() {
          _emailOk = emailController.text.trim();
          _langkah = 2;
        });
      } else {
        _snack('Email tidak terdaftar. Periksa kembali emailnya.');
      }
    } catch (e) {
      if (mounted) _snack(_pesanError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// LANGKAH 2: simpan password baru untuk email yang sudah terverifikasi.
  Future<void> _ubahPassword() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final ok = await _db.rpc(
        'reset_sandi_email',
        params: {
          'p_email': _emailOk,
          'p_sandi_baru': passwordController.text,
        },
      );
      if (!mounted) return;
      if (ok == true) {
        _dialogBerhasil();
      } else {
        _snack('Password gagal diubah. Silakan ulangi dari awal.');
        setState(() => _langkah = 1);
      }
    } catch (e) {
      if (mounted) _snack(_pesanError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _gantiEmail() {
    setState(() {
      _langkah = 1;
      passwordController.clear();
      confirmController.clear();
    });
  }

  void _dialogBerhasil() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEEF0FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 38,
                    color: Color(0xFF5B67F1),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Password Berhasil Diubah',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172B4D),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Silakan masuk dengan password baru kamu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: Color(0xFF718096),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      if (mounted) Navigator.pop(context); // kembali ke Login
                    },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: const Color(0xFF5B67F1),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Kembali ke Login',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- komponen isian (gaya sama dengan kolom lama)
  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF26364D),
          ),
        ),
      );

  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color c, double w, {bool none = false}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: none ? BorderSide.none : BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: Color(0xFFB0B8C4)),
      prefixIcon: Icon(icon, size: 21, color: const Color(0xFF5B67F1)),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF8F9FC),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: border(Colors.transparent, 0, none: true),
      enabledBorder: border(Colors.transparent, 0, none: true),
      focusedBorder: border(const Color(0xFF5B67F1), 1.4),
      errorBorder: border(Colors.redAccent, 1),
      focusedErrorBorder: border(Colors.redAccent, 1.4),
    );
  }

  Widget _eye(bool shown, VoidCallback onTap) => IconButton(
        onPressed: onTap,
        icon: Icon(
          shown ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: Colors.grey,
          size: 20,
        ),
      );

  // ===== komponen bersama =====
  Widget _tombol(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _saving ? null : onTap,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: const Color(0xFF5B67F1),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _saving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_forward_rounded, size: 19),
                ],
              ),
      ),
    );
  }

  Widget _infoBox(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFEDF0F5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF0FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 18,
              color: Color(0xFF5B67F1),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.55,
                color: Color(0xFF7B8494),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _penanda(int aktif) {
    Widget titik(int n) => Container(
          width: aktif == n ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: aktif == n
                ? const Color(0xFF5B67F1)
                : const Color(0xFFD5DAF5),
            borderRadius: BorderRadius.circular(8),
          ),
        );
    return Row(
      children: [
        titik(1),
        const SizedBox(width: 6),
        titik(2),
        const SizedBox(width: 10),
        Text(
          'Langkah $aktif dari 2',
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF9AA4B2)),
        ),
      ],
    );
  }

  // ===== LANGKAH 1: masukkan email =====
  List<Widget> _langkahEmail() {
    return [
      _penanda(1),
      const SizedBox(height: 16),
      const Text(
        'Masukkan email kamu',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: Color(0xFF26364D),
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Isi email yang dipakai saat mendaftar. Jika email terdaftar, '
        'kamu bisa lanjut membuat password baru.',
        style: TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF9AA4B2)),
      ),
      const SizedBox(height: 22),
      _label('Email'),
      TextFormField(
        controller: emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _lanjut(),
        decoration: _decoration(
          hint: 'nama@email.com',
          icon: Icons.alternate_email_rounded,
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Email wajib diisi';
          }
          if (!value.contains('@')) return 'Format email tidak valid';
          return null;
        },
      ),
      const SizedBox(height: 24),
      _tombol('Lanjut', _lanjut),
      const SizedBox(height: 20),
      _infoBox(
        'Password hanya bisa diubah untuk email yang terdaftar. '
        'Akun admin tidak bisa direset dari sini.',
      ),
    ];
  }

  // ===== LANGKAH 2: masukkan password baru =====
  List<Widget> _langkahSandi() {
    return [
      _penanda(2),
      const SizedBox(height: 16),
      const Text(
        'Buat password baru',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: Color(0xFF26364D),
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 18,
              color: Color(0xFF10B981),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _emailOk,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF047857),
                ),
              ),
            ),
            TextButton(
              onPressed: _saving ? null : _gantiEmail,
              child: const Text(
                'Ganti',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      _label('Password Baru'),
      TextFormField(
        controller: passwordController,
        obscureText: !_showPassword,
        decoration: _decoration(
          hint: 'Minimal 6 karakter',
          icon: Icons.lock_outline_rounded,
          suffix: _eye(
            _showPassword,
            () => setState(() => _showPassword = !_showPassword),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Password baru wajib diisi';
          }
          if (value.length < 6) return 'Password minimal 6 karakter';
          return null;
        },
      ),
      const SizedBox(height: 16),
      _label('Ulangi Password Baru'),
      TextFormField(
        controller: confirmController,
        obscureText: !_showConfirm,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _ubahPassword(),
        decoration: _decoration(
          hint: 'Ketik ulang password baru',
          icon: Icons.lock_reset_rounded,
          suffix: _eye(
            _showConfirm,
            () => setState(() => _showConfirm = !_showConfirm),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) return 'Ulangi password baru';
          if (value != passwordController.text) return 'Password tidak sama';
          return null;
        },
      ),
      const SizedBox(height: 24),
      _tombol('Ubah Password', _ubahPassword),
      const SizedBox(height: 20),
      _infoBox(
        'Gunakan password yang mudah kamu ingat tapi sulit ditebak. '
        'Setelah berhasil, masuk dengan password baru.',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Stack(
        children: [
          // ============================================================
          // PREMIUM BACKGROUND
          // ============================================================

          Positioned(
            top: -120,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF5B67F1).withValues(alpha: 0.07),
              ),
            ),
          ),

          Positioned(
            bottom: -150,
            left: -120,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF9B8AFB).withValues(alpha: 0.06),
              ),
            ),
          ),

          // ============================================================
          // MAIN CONTENT
          // ============================================================

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // ========================================================
                  // HEADER
                  // ========================================================

                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  Colors.black.withValues(alpha: 0.06),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            size: 21,
                            color: Color(0xFF26364D),
                          ),
                        ),
                      ),

                      const Spacer(),

                      const Text(
                        'Academic Assistant',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF718096),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 60),

                  // ========================================================
                  // PREMIUM LOCK ICON
                  // ========================================================

                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 118,
                        height: 118,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF5B67F1)
                              .withValues(alpha: 0.05),
                        ),
                      ),

                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  const Color(0xFF5B67F1)
                                      .withValues(alpha: 0.12),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Container(
                          margin: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF6874FF),
                                Color(0xFF505CE8),
                              ],
                            ),
                          ),
                          child: const Icon(
                            Icons.lock_reset_rounded,
                            size: 32,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 34),

                  // ========================================================
                  // TITLE
                  // ========================================================

                  const Text(
                    'Reset Password',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172B4D),
                      letterSpacing: -0.8,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Pulihkan akses akun kamu dengan mudah.\n'
                    'Kami akan membantu mengatur password baru.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.7,
                      color: Color(0xFF718096),
                    ),
                  ),

                  const SizedBox(height: 38),

                  // ========================================================
                  // PREMIUM CARD
                  // ========================================================

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.055),
                          blurRadius: 35,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ..._langkah == 1 ? _langkahEmail() : _langkahSandi(),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ========================================================
                  // BACK TO LOGIN
                  // ========================================================

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Sudah ingat password?',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF8A94A6),
                        ),
                      ),

                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Kembali Login',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF5B67F1),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    'Academic Assistant • BSI',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFFA5ADBA),
                      letterSpacing: 0.2,
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}