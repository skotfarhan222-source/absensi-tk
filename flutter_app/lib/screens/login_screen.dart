
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_animations.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final api = ApiService();

  bool loading = false;
  bool hide = true;

  static const Color primaryBlue = Color(0xFF2874D0);
  static const Color darkBlue = Color(0xFF173B78);
  static const Color lightBlue = Color(0xFFEAF3FF);

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan isi email dan password.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final result = await api.login(
        email.text.trim(),
        password.text,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final user = Map<String, dynamic>.from(result['data']);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(user: user),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ?? 'Login gagal.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terjadi kesalahan saat menghubungi server.'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      debugPrint('LOGIN ERROR: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Widget buildInput({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: lightBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD8E5FA),
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && hide,
        keyboardType: keyboardType,
        textInputAction:
            isPassword ? TextInputAction.done : TextInputAction.next,
        onSubmitted: isPassword ? (_) => submit() : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            icon,
            color: darkBlue,
          ),
          suffixIcon: isPassword
              ? IconButton(
                  onPressed: () {
                    setState(() => hide = !hide);
                  },
                  icon: Icon(
                    hide ? Icons.visibility_off : Icons.visibility,
                    color: darkBlue,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 20,
          ),
        ),
      ),
    );
  }

  Widget buildSchoolIllustration() {
    return Column(
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.school_rounded,
            size: 76,
            color: primaryBlue,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'E-ABSENSI TK',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: darkBlue,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'RA. Darussaadah',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: primaryBlue,
              letterSpacing: 0.4,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Aplikasi Pencatatan Absensi &\nLaporan Kegiatan Harian Siswa',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.45,
            fontWeight: FontWeight.w600,
            color: darkBlue,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF78B8FA),
              Color(0xFFDCEEFF),
              Color(0xFFF5F8FF),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 20,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 12),

                            StaggeredFadeSlide(
                              duration: const Duration(milliseconds: 440),
                              offsetY: 18,
                              child: buildSchoolIllustration(),
                            ),

                            const SizedBox(height: 24),

                        // Kartu login.
                        StaggeredFadeSlide(
                          duration: const Duration(milliseconds: 580),
                          offsetY: 26,
                          child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: darkBlue.withValues(alpha: 0.12),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Selamat Datang!',
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.bold,
                                  color: darkBlue,
                                ),
                              ),

                              const SizedBox(height: 6),

                              const Text(
                                'Silakan masuk untuk melanjutkan.',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 14,
                                ),
                              ),

                              const SizedBox(height: 26),

                              buildInput(
                                label: 'Email',
                                icon: Icons.email_outlined,
                                controller: email,
                                keyboardType: TextInputType.emailAddress,
                              ),

                              const SizedBox(height: 18),

                              buildInput(
                                label: 'Password',
                                icon: Icons.lock_outline,
                                controller: password,
                                isPassword: true,
                              ),

                              const SizedBox(height: 26),

                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: FilledButton(
                                  onPressed: loading ? null : submit,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: primaryBlue,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 3,
                                  ),
                                  child: loading
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.login_rounded),
                                            SizedBox(width: 10),
                                            Text(
                                              'LOGIN',
                                              style: TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 1,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ),

                        const SizedBox(height: 28),

                        const Text(
                          '© 2026 E-Absensi TK • RA. Darussaadah',
                          style: TextStyle(
                            color: darkBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
