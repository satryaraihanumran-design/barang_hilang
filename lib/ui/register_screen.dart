import 'package:flutter/material.dart';

import '../services/auth_service.dart';


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controller Input Data Mahasiswa
  final TextEditingController nameController = TextEditingController();
  final TextEditingController nimController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  // State
  String? selectedProdi;
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  bool agreeToTerms = false;
  bool isLoading = false;
  final AuthService _auth = AuthService();

  // Daftar Program Studi (Contoh)
  final List<String> prodiList = [
    'S1 Informatika',
    'S1 Sistem Informasi',
    'S1 Ilmu Komputer',
    'D3 Rekayasa Perangkat Lunak',
    'D3 Teknologi Informasi',
  ];

  @override
  void dispose() {
    nameController.dispose();
    nimController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> register() async {
    if (_formKey.currentState!.validate()) {
      if (!agreeToTerms) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Harap menyetujui Syarat & Ketentuan untuk melanjutkan.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      // Simpan akun ke Supabase (cek NIM / email dobel ditangani database)
      setState(() => isLoading = true);
      try {
        await _auth.daftar(
          nim: nimController.text,
          nama: nameController.text,
          email: emailController.text,
          prodi: selectedProdi!,
          sandi: passwordController.text,
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => isLoading = false);
        var pesan = e.toString();
        if (pesan.contains('sudah terdaftar')) {
          pesan = 'NIM atau email sudah terdaftar.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesan),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => isLoading = false);

      // Dialog Berhasil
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
                    'Pendaftaran Berhasil!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172B4D),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Selamat datang, ${nameController.text}.\n'
                    'Akun mahasiswa kamu telah aktif dan siap digunakan.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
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
                        Navigator.pop(dialogContext); // Tutup dialog
                        // Kembali ke Login sambil membawa NIM (diisi otomatis)
                        Navigator.pop(context, nimController.text.trim());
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
                        'Masuk Sekarang',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Stack(
        children: [
          // Background Gradient Orbs
          Positioned(
            top: -100,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF5B67F1).withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF9B8AFB).withValues(alpha: 0.06),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // Header Navbar
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            size: 20,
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
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Title Text
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Buat Akun Mahasiswa',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172B4D),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Lengkapi data akademik kamu untuk mulai bertransformasi.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF718096),
                        height: 1.5,
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Form Container
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Nama Lengkap
                          _buildLabel('Nama Lengkap Mahasiswa'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: _buildInputDecoration(
                              hint: 'Masukkan nama sesuai KTM',
                              icon: Icons.person_outline_rounded,
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Nama lengkap wajib diisi'
                                : null,
                          ),

                          const SizedBox(height: 18),

                          // 2. NIM
                          _buildLabel('NIM (Nomor Induk Mahasiswa)'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: nimController,
                            keyboardType: TextInputType.number,
                            decoration: _buildInputDecoration(
                              hint: 'Contoh: 12220192',
                              icon: Icons.badge_outlined,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'NIM wajib diisi';
                              }
                              if (v.length < 8) {
                                return 'NIM tidak valid';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 18),

                          // 3. Program Studi (Dropdown)
                          _buildLabel('Program Studi'),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: selectedProdi,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF5B67F1)),
                            decoration: _buildInputDecoration(
                              hint: 'Pilih Program Studi',
                              icon: Icons.school_outlined,
                            ),
                            items: prodiList.map((prodi) {
                              return DropdownMenuItem(
                                value: prodi,
                                child: Text(prodi,
                                    style: const TextStyle(fontSize: 14)),
                              );
                            }).toList(),
                            onChanged: (value) =>
                                setState(() => selectedProdi = value),
                            validator: (v) => v == null
                                ? 'Silakan pilih Program Studi'
                                : null,
                          ),

                          const SizedBox(height: 18),

                          // 4. Email Campus / Personal
                          _buildLabel('Email Mahasiswa'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _buildInputDecoration(
                              hint: 'nama@bsi.ac.id / email kamu',
                              icon: Icons.alternate_email_rounded,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Email wajib diisi';
                              }
                              if (!v.contains('@')) {
                                return 'Format email tidak valid';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 18),

                          // 5. Password
                          _buildLabel('Password'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: passwordController,
                            obscureText: !isPasswordVisible,
                            decoration: _buildInputDecoration(
                              hint: 'Minimal 6 karakter',
                              icon: Icons.lock_outline_rounded,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  isPasswordVisible
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() =>
                                      isPasswordVisible = !isPasswordVisible);
                                },
                              ),
                            ),
                            validator: (v) => v == null || v.length < 6
                                ? 'Password minimal 6 karakter'
                                : null,
                          ),

                          const SizedBox(height: 18),

                          // 6. Konfirmasi Password
                          _buildLabel('Konfirmasi Password'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: confirmPasswordController,
                            obscureText: !isConfirmPasswordVisible,
                            decoration: _buildInputDecoration(
                              hint: 'Ulangi password kamu',
                              icon: Icons.lock_clock_outlined,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  isConfirmPasswordVisible
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() => isConfirmPasswordVisible =
                                      !isConfirmPasswordVisible);
                                },
                              ),
                            ),
                            validator: (v) {
                              if (v != passwordController.text) {
                                return 'Konfirmasi password tidak cocok';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 20),

                          // Terms & Conditions Checkbox
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: agreeToTerms,
                                  activeColor: const Color(0xFF5B67F1),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  onChanged: (val) {
                                    setState(() => agreeToTerms = val ?? false);
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Saya menyetujui Syarat & Ketentuan Layanan Academic Assistant.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF718096),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 26),

                          // Submit Button
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: isLoading ? null : register,
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: const Color(0xFF5B67F1),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Daftar Akun',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Icon(Icons.arrow_forward_rounded, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Login Redirection
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Sudah punya akun?',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF718096),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Masuk Sekarang',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF5B67F1),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    'Academic Assistant • BSI',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF9AA4B2),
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

  // Helper Widget Label
  Widget _buildLabel(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF26364D),
      ),
    );
  }

  // Helper Custom Input Style
  InputDecoration _buildInputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: Color(0xFFA0AEC0),
      ),
      prefixIcon: Icon(icon, color: const Color(0xFF5B67F1), size: 21),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF7F8FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFF5B67F1),
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),
    );
  }
}