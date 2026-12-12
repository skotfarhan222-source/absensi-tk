import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_animations.dart';
import 'activities_screen.dart';
import 'attendance_screen.dart';
import 'classes_screen.dart';
import 'login_screen.dart';
import 'report_screen.dart';
import 'students_screen.dart';
import 'teachers_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const HomeScreen({
    super.key,
    required this.user,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const Color primaryBlue = AppColors.royalBlue;
  static const Color darkBlue = AppColors.darkBlue;
  static const Color backgroundColor = AppColors.background;

  final ApiService _api = ApiService();

  int currentIndex = 0;

  late final AnimationController _frameController;
  late final Animation<double> _frameFade;
  late final Animation<Offset> _frameSlide;

  bool _loadingStats = true;
  String? _statsError;
  int _totalSiswa = 0;
  int _hadirHariIni = 0;
  int _izinSakitHariIni = 0;
  int _belumDiabsen = 0;
  bool _adaRekamanHariIni = false;

  @override
  void initState() {
    super.initState();
    _frameController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: 1.0,
    );
    final curved = CurvedAnimation(
      parent: _frameController,
      curve: Curves.easeOutCubic,
    );
    _frameFade = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _frameSlide = Tween<Offset>(
      begin: const Offset(0.025, 0),
      end: Offset.zero,
    ).animate(curved);

    _loadDashboardStats();
  }

  @override
  void dispose() {
    _frameController.dispose();
    super.dispose();
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    return int.tryParse(value.toString()) ??
        double.tryParse(value.toString())?.round() ??
        0;
  }

  String _todayApiDate() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _todayIndonesianLabel() {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final now = DateTime.now();
    final dayName = days[now.weekday - 1];
    final monthName = months[now.month - 1];
    return '$dayName, ${now.day} $monthName ${now.year}';
  }

  Future<void> _loadDashboardStats() async {
    if (mounted) {
      setState(() {
        _loadingStats = true;
        _statsError = null;
      });
    }

    try {
      final today = _todayApiDate();
      final results = await Future.wait([
        _api.request('api/siswa/index.php'),
        _api.request('api/absensi/index.php?tanggal=$today'),
      ]);

      final siswaRes = results[0];
      final absensiRes = results[1];

      final siswaList = (siswaRes['success'] == true &&
              siswaRes['data'] is List)
          ? List<dynamic>.from(siswaRes['data'] as List)
          : <dynamic>[];

      final absensiList = (absensiRes['success'] == true &&
              absensiRes['data'] is List)
          ? List<dynamic>.from(absensiRes['data'] as List)
          : <dynamic>[];

      int hadir = 0;
      int izinSakit = 0;
      int alpha = 0;

      for (final item in absensiList) {
        if (item is Map) {
          hadir += _toInt(item['hadir']);
          izinSakit += _toInt(item['izin']) + _toInt(item['sakit']);
          alpha += _toInt(item['alpha']);
        }
      }

      final total = siswaList.length;
      final tercatat = hadir + izinSakit + alpha;
      final belum = total > tercatat ? (total - tercatat) : 0;

      if (mounted) {
        setState(() {
          _totalSiswa = total;
          _hadirHariIni = hadir;
          _izinSakitHariIni = izinSakit;
          _belumDiabsen = belum;
          _adaRekamanHariIni = absensiList.isNotEmpty;
          _loadingStats = false;
        });
      }
    } catch (e) {
      debugPrint('DASHBOARD STATS ERROR: $e');
      if (mounted) {
        setState(() {
          _statsError = 'Data statistik belum dapat dimuat.';
          _loadingStats = false;
        });
      }
    }
  }

  Future<void> _openPage(BuildContext context, Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) {
      _loadDashboardStats();
    }
  }

  Future<void> logout(BuildContext context) async {
    try {
      await ApiService().logout();
    } catch (e) {
      debugPrint('LOGOUT ERROR: $e');
    }

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  Future<void> showLogoutDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Keluar Aplikasi'),
          content: const Text(
            'Apakah Anda yakin ingin keluar?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (result == true && context.mounted) {
      await logout(context);
    }
  }

  List<MenuItemData> _buildMenus(bool admin) {
    if (admin) {
      return const [
        MenuItemData(
          title: 'Data Guru',
          subtitle: 'Kelola data pengajar sekolah',
          icon: Icons.person_outline_rounded,
          page: TeachersScreen(),
          color: Color(0xFFE6F0FF),
        ),
        MenuItemData(
          title: 'Data Kelas',
          subtitle: 'Atur kelompok & wali kelas',
          icon: Icons.class_outlined,
          page: ClassesScreen(),
          color: Color(0xFFFFF1DB),
        ),
        MenuItemData(
          title: 'Data Siswa',
          subtitle: 'Kelola biodata siswa aktif',
          icon: Icons.people_alt_outlined,
          page: StudentsScreen(),
          color: Color(0xFFE5F7ED),
        ),
        MenuItemData(
          title: 'Absensi Siswa',
          subtitle: 'Input kehadiran harian kelas',
          icon: Icons.fact_check_outlined,
          page: AttendanceScreen(),
          color: Color(0xFFE6F0FF),
        ),
        MenuItemData(
          title: 'Kegiatan Harian',
          subtitle: 'Catatan & foto kegiatan belajar',
          icon: Icons.menu_book_outlined,
          page: ActivitiesScreen(),
          color: Color(0xFFFFF1DB),
        ),
        MenuItemData(
          title: 'Rekap Absensi',
          subtitle: 'Pantau rekap & laporan harian',
          icon: Icons.assessment_outlined,
          page: ReportScreen(),
          color: Color(0xFFF1EBFF),
        ),
      ];
    }

    return const [
      MenuItemData(
        title: 'Data Siswa',
        subtitle: 'Lihat daftar siswa di kelas',
        icon: Icons.people_alt_outlined,
        page: StudentsScreen(readOnly: true),
        color: Color(0xFFE5F7ED),
      ),
      MenuItemData(
        title: 'Absensi Siswa',
        subtitle: 'Catat kehadiran siswa harian',
        icon: Icons.fact_check_outlined,
        page: AttendanceScreen(),
        color: Color(0xFFE6F0FF),
      ),
      MenuItemData(
        title: 'Riwayat Absensi',
        subtitle: 'Pantau rekap kehadiran kelas',
        icon: Icons.history_rounded,
        page: ReportScreen(),
        color: Color(0xFFF1EBFF),
      ),
      MenuItemData(
        title: 'Kegiatan Harian',
        subtitle: 'Tulis laporan & foto kegiatan',
        icon: Icons.menu_book_outlined,
        page: ActivitiesScreen(),
        color: Color(0xFFFFF1DB),
      ),
    ];
  }

  Widget _buildCardSurface({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    double radius = 18,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: darkBlue.withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildTodayDateSection() {
    return _buildCardSurface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      radius: 16,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              size: 19,
              color: primaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tanggal Hari Ini',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _todayIndonesianLabel(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _adaRekamanHariIni
                  ? const Color(0xFFDCFCE7)
                  : AppColors.softBlue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _loadingStats
                  ? 'Memuat...'
                  : (_adaRekamanHariIni ? 'Terabsen' : 'Aktif'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _adaRekamanHariIni
                    ? const Color(0xFF15803D)
                    : primaryBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color accent,
    required Color tint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: darkBlue.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: accent,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceSummarySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Ringkasan Kehadiran Hari Ini',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: darkBlue,
                ),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _loadingStats ? null : _loadDashboardStats,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, size: 16, color: primaryBlue),
                    SizedBox(width: 4),
                    Text(
                      'Segarkan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_statsError != null)
          _buildCardSurface(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            radius: 16,
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _statsError!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadDashboardStats,
                  child: const Text('Muat Ulang'),
                ),
              ],
            ),
          )
        else ...[
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: 72,
            ),
            children: [
              _buildMiniStatCard(
                label: 'Total Siswa',
                value: _loadingStats ? '...' : '$_totalSiswa',
                icon: Icons.groups_rounded,
                accent: darkBlue,
                tint: AppColors.softBlue,
              ),
              _buildMiniStatCard(
                label: 'Hadir',
                value: _loadingStats ? '...' : '$_hadirHariIni',
                icon: Icons.check_circle_outline_rounded,
                accent: const Color(0xFF16A34A),
                tint: const Color(0xFFDCFCE7),
              ),
              _buildMiniStatCard(
                label: 'Izin / Sakit',
                value: _loadingStats ? '...' : '$_izinSakitHariIni',
                icon: Icons.medical_information_outlined,
                accent: const Color(0xFFD97706),
                tint: const Color(0xFFFEF3C7),
              ),
              _buildMiniStatCard(
                label: 'Belum Diabsen',
                value: _loadingStats ? '...' : '$_belumDiabsen',
                icon: Icons.pending_actions_rounded,
                accent: const Color(0xFF64748B),
                tint: const Color(0xFFF1F5F9),
              ),
            ],
          ),
          if (!_loadingStats && _totalSiswa == 0) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Data siswa belum tersedia. Statistik akan terisi otomatis setelah data siswa ditambahkan.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildPrimaryAttendanceAction(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openPage(context, const AttendanceScreen()),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF2563EB),
                Color(0xFF1D4ED8),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: primaryBlue.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.fact_check_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mulai Absensi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      !_loadingStats && _belumDiabsen > 0
                          ? '$_belumDiabsen siswa belum dicatat kehadirannya hari ini'
                          : 'Catat kehadiran harian siswa dengan cepat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardBody(
    BuildContext context,
    String nama,
    bool admin,
    List<MenuItemData> menus,
  ) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'E-ABSENSI TK',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              'RA. Darussaadah',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => showLogoutDialog(context),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: primaryBlue,
          onRefresh: _loadDashboardStats,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. WELCOME CARD
                StaggeredFadeSlide(
                  duration: const Duration(milliseconds: 360),
                  offsetY: 14,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF2874D0),
                          Color(0xFF173B78),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: primaryBlue.withValues(alpha: 0.20),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.school_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Selamat Datang,',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                nama,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  admin ? 'Kepala Sekolah (Admin)' : 'Guru Kelas',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 2. TANGGAL HARI INI
                StaggeredFadeSlide(
                  duration: const Duration(milliseconds: 430),
                  offsetY: 16,
                  child: _buildTodayDateSection(),
                ),

                const SizedBox(height: 18),

                // 3. RINGKASAN STATISTIK ABSENSI
                StaggeredFadeSlide(
                  duration: const Duration(milliseconds: 500),
                  offsetY: 18,
                  child: _buildAttendanceSummarySection(),
                ),

                const SizedBox(height: 16),

                // 4. TOMBOL AKSI UTAMA "MULAI ABSENSI"
                StaggeredFadeSlide(
                  duration: const Duration(milliseconds: 560),
                  offsetY: 20,
                  child: _buildPrimaryAttendanceAction(context),
                ),

                const SizedBox(height: 22),

                // 5. HEADER MENU UTAMA
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Menu Utama',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: darkBlue,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${menus.length} Menu',
                        style: const TextStyle(
                          color: primaryBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 6. GRID MENU 2x2 RESPONSIF (AMAN 360px - 430px)
                StaggeredFadeSlide(
                  duration: const Duration(milliseconds: 620),
                  offsetY: 22,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount =
                          constraints.maxWidth >= 650 ? 3 : 2;

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: menus.length,
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 148,
                        ),
                        itemBuilder: (context, index) {
                          return buildMenuCard(context, menus[index]);
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // 7. BANNER INFORMASI BAWAH RINGKAS & TIDAK DOMINAN
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF4FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderBlue),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: primaryBlue,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'RA. Darussaadah • Administrasi kehadiran & kegiatan harian digital.',
                          style: TextStyle(
                            color: Color(0xFF334155),
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                const Center(
                  child: Text(
                    '© 2026 E-Absensi TK • RA. Darussaadah',
                    style: TextStyle(
                      color: Colors.black38,
                      fontSize: 11.5,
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

  void _onSelectTab(int index) {
    if (index == currentIndex) return;
    setState(() => currentIndex = index);
    _frameController.forward(from: 0.0);
    if (index == 0) {
      _loadDashboardStats();
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = (widget.user['role'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final admin = role == 'admin';

    final nama = widget.user['nama']?.toString() ??
        widget.user['nama_guru']?.toString() ??
        'Pengguna';

    final menus = _buildMenus(admin);

    final pages = <Widget>[
      _buildDashboardBody(context, nama, admin, menus),
      const AttendanceScreen(),
      const ActivitiesScreen(),
      const ReportScreen(),
    ];

    return Scaffold(
      body: FadeTransition(
        opacity: _frameFade,
        child: SlideTransition(
          position: _frameSlide,
          child: IndexedStack(
            index: currentIndex,
            children: pages,
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: _onSelectTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: 'Absensi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Kegiatan',
          ),
          NavigationDestination(
            icon: Icon(
              admin ? Icons.assessment_outlined : Icons.history_rounded,
            ),
            selectedIcon: Icon(
              admin ? Icons.assessment_rounded : Icons.history_rounded,
            ),
            label: admin ? 'Rekap' : 'Riwayat',
          ),
        ],
      ),
    );
  }

  Widget buildMenuCard(
    BuildContext context,
    MenuItemData menu,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: darkBlue.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openPage(context, menu.page),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: menu.color,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    menu.icon,
                    color: primaryBlue,
                    size: 27,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  menu.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: darkBlue,
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: Text(
                    menu.subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF475569),
                      fontWeight: FontWeight.w500,
                      height: 1.28,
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

class MenuItemData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget page;
  final Color color;

  const MenuItemData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.page,
    required this.color,
  });
}
