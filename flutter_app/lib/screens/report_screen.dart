
import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../services/api_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final ApiService api = ApiService();

  late Future<Map<String, dynamic>> future;

  static const Color primaryBlue = Color(0xFF3478C8);
  static const Color darkBlue = Color(0xFF205493);
  static const Color backgroundColor = Color(0xFFF5F7FB);

  String filterPeriode = 'Bulanan';
  DateTime selectedDate = DateTime.now();
  String selectedClassId = '';

  List<Map<String, dynamic>> classes = [];
  List<Map<String, dynamic>> activities = [];
  bool loadingActivities = false;

  @override
  void initState() {
    super.initState();
    loadClasses();
    future = fetchReport();
    loadActivities();
  }

  String _formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String get awalDate {
    if (filterPeriode == 'Harian') {
      return _formatDate(selectedDate);
    }
    return _formatDate(DateTime(selectedDate.year, selectedDate.month, 1));
  }

  String get akhirDate {
    if (filterPeriode == 'Harian') {
      return _formatDate(selectedDate);
    }
    final lastDay = DateTime(selectedDate.year, selectedDate.month + 1, 0);
    return _formatDate(lastDay);
  }

  Future<void> loadClasses() async {
    try {
      final res = await api.request('api/kelas/index.php');
      if (res['success'] == true && mounted) {
        setState(() {
          classes = parseRows(res['data']);
        });
      }
    } catch (_) {}
  }

  Future<void> loadActivities() async {
    if (mounted) setState(() => loadingActivities = true);
    try {
      final res = await api.request('api/kegiatan/index.php');
      if (res['success'] == true && mounted) {
        setState(() {
          activities = parseRows(res['data']);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => loadingActivities = false);
    }
  }

  Future<Map<String, dynamic>> fetchReport() async {
    try {
      final result = await api.request(
        'api/laporan/rekap.php?awal=$awalDate&akhir=$akhirDate',
      );

      debugPrint('========== DATA REKAP ==========');
      debugPrint('RESPONSE: $result');

      if (result['success'] != true) {
        throw Exception(
          result['message']?.toString() ??
              'Gagal mengambil data rekap.',
        );
      }

      return result;
    } catch (e) {
      debugPrint('ERROR REKAP: $e');
      rethrow;
    }
  }

  Future<void> reload() async {
    final newFuture = fetchReport();

    setState(() {
      future = newFuture;
    });

    await Future.wait([
      newFuture.catchError((_) => <String, dynamic>{}),
      loadActivities(),
    ]);
  }

  int toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();

    return int.tryParse(value.toString()) ??
        double.tryParse(value.toString())?.round() ??
        0;
  }

  List<Map<String, dynamic>> parseRows(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (value is Map) {
      final nested = value['data'] ??
          value['rows'] ??
          value['rekap'];

      if (nested != null) {
        return parseRows(nested);
      }
    }

    return [];
  }

  int getTotal(List<Map<String, dynamic>> rows, String key) {
    return rows.fold(
      0,
      (sum, row) => sum + toInt(row[key]),
    );
  }

  String getClassName(Map<String, dynamic> row) {
    return row['nama_kelas']?.toString() ??
        row['kelas']?.toString() ??
        'Tanpa nama kelas';
  }

  Widget buildHeader() {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primaryBlue, darkBlue],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withValues(alpha: 0.20),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 53,
            height: 53,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.assessment_outlined,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rekap Absensi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Ringkasan kehadiran siswa berdasarkan kelas.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSummaryCard(
    String title,
    int count,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 6,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: color.withValues(alpha: 0.16),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF243247),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget buildStatusBox(
    String label,
    int count,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 11,
        horizontal: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 6),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildClassCard(Map<String, dynamic> row) {
    final hadir = toInt(row['hadir']);
    final izin = toInt(row['izin']);
    final sakit = toInt(row['sakit']);
    final alpha = toInt(row['alpha']);

    final calculatedTotal = hadir + izin + sakit + alpha;
    final total = toInt(row['total']);
    final effectiveTotal =
        total > 0 ? total : calculatedTotal;

    final percentage = effectiveTotal > 0
        ? (hadir / effectiveTotal).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: primaryBlue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.class_outlined,
                  color: primaryBlue,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  getClassName(row),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF243247),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: primaryBlue.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$effectiveTotal catatan',
                  style: const TextStyle(
                    color: primaryBlue,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: buildStatusBox(
                  'Hadir',
                  hadir,
                  Colors.green,
                  Icons.check_circle_outline,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: buildStatusBox(
                  'Izin',
                  izin,
                  Colors.orange,
                  Icons.info_outline,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: buildStatusBox(
                  'Sakit',
                  sakit,
                  Colors.blue,
                  Icons.local_hospital_outlined,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: buildStatusBox(
                  'Tanpa Keterangan',
                  alpha,
                  Colors.red,
                  Icons.cancel_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Persentase Kehadiran',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
              Text(
                '${(percentage * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 9,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Colors.green,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Total catatan absensi: $effectiveTotal',
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.insert_chart_outlined,
            size: 48,
            color: Colors.grey,
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada data absensi pada periode ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 45,
            ),
            const SizedBox(height: 12),
            const Text(
              'Rekap absensi gagal dimuat',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> pickFilterDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
      reload();
    }
  }

  Widget buildFilterCard() {
    final dateLabel = filterPeriode == 'Harian'
        ? _formatDate(selectedDate)
        : '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E8F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filter Laporan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: darkBlue,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: filterPeriode,
                  decoration: const InputDecoration(
                    labelText: 'Periode',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Harian', child: Text('Harian')),
                    DropdownMenuItem(value: 'Bulanan', child: Text('Bulanan')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => filterPeriode = val);
                      reload();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: pickFilterDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(dateLabel),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    foregroundColor: darkBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: selectedClassId,
            decoration: const InputDecoration(
              labelText: 'Kelas',
              isDense: true,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Semua Kelas')),
              ...classes.map((c) {
                final id = c['id_kelas']?.toString() ?? '';
                final nama = c['nama_kelas']?.toString() ?? 'Kelas';
                return DropdownMenuItem(value: id, child: Text(nama));
              }),
            ],
            onChanged: (val) {
              setState(() => selectedClassId = val ?? '');
            },
          ),
        ],
      ),
    );
  }

  Widget buildDataUnavailableState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.inbox_outlined, size: 46, color: Colors.black38),
          SizedBox(height: 10),
          Text(
            'Data belum tersedia',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildActivitiesTab() {
    final filtered = activities.where((item) {
      final tgl = item['tanggal']?.toString() ?? '';
      final inDate = tgl.compareTo(awalDate) >= 0 && tgl.compareTo(akhirDate) <= 0;
      final inClass = selectedClassId.isEmpty ||
          item['id_kelas']?.toString() == selectedClassId;
      return inDate && inClass;
    }).toList();

    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          buildFilterCard(),
          const SizedBox(height: 16),
          if (loadingActivities)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: primaryBlue),
              ),
            )
          else if (filtered.isEmpty)
            buildDataUnavailableState()
          else
            ...filtered.map((item) {
              final judul = item['judul_kegiatan']?.toString() ?? '-';
              final kelas = item['nama_kelas']?.toString() ?? '-';
              final tanggal = item['tanggal']?.toString() ?? '-';
              final guru = item['nama_guru']?.toString() ?? '-';
              final deskripsi = item['deskripsi']?.toString() ?? '-';
              final foto = item['foto']?.toString() ??
                  item['nama_file']?.toString() ??
                  '';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE1E8F5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            judul,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: darkBlue,
                            ),
                          ),
                        ),
                        Text(
                          tanggal,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelas: $kelas • Guru: $guru',
                      style: const TextStyle(
                        fontSize: 12,
                        color: primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(deskripsi),
                    if (foto.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          '${ApiConfig.baseUrl}/uploads/kegiatan/$foto',
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 80,
                            color: Colors.grey.shade100,
                            alignment: Alignment.center,
                            child: const Text(
                              'Foto dokumentasi tidak dapat dimuat',
                              style: TextStyle(color: Colors.black45),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget buildReport(List<Map<String, dynamic>> allRows) {
    final rows = selectedClassId.isEmpty
        ? allRows
        : allRows
            .where((r) => r['id_kelas']?.toString() == selectedClassId)
            .toList();

    final totalHadir = getTotal(rows, 'hadir');
    final totalIzin = getTotal(rows, 'izin');
    final totalSakit = getTotal(rows, 'sakit');
    final totalAlpha = getTotal(rows, 'alpha');
    final totalRecords = getTotal(rows, 'total');

    final calculatedTotal =
        totalHadir + totalIzin + totalSakit + totalAlpha;

    final effectiveTotal = totalRecords > 0
        ? totalRecords
        : calculatedTotal;

    final attendancePercentage = effectiveTotal > 0
        ? totalHadir / effectiveTotal
        : 0.0;

    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          buildHeader(),
          const SizedBox(height: 16),
          buildFilterCard(),
          const SizedBox(height: 18),

          buildSectionTitle(
            'Ringkasan Keseluruhan',
            'Akumulasi data absensi dari seluruh kelas.',
          ),
          const SizedBox(height: 13),

          Row(
            children: [
              buildSummaryCard(
                'Hadir',
                totalHadir,
                Colors.green,
                Icons.check_circle_outline,
              ),
              const SizedBox(width: 8),
              buildSummaryCard(
                'Izin',
                totalIzin,
                Colors.orange,
                Icons.info_outline,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              buildSummaryCard(
                'Sakit',
                totalSakit,
                Colors.blue,
                Icons.local_hospital_outlined,
              ),
              const SizedBox(width: 8),
              buildSummaryCard(
                'Tanpa Keterangan',
                totalAlpha,
                Colors.red,
                Icons.cancel_outlined,
              ),
            ],
          ),

          const SizedBox(height: 17),

          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tingkat Kehadiran',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(attendancePercentage * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    Text(
                      '$totalHadir dari $effectiveTotal catatan',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: attendancePercentage,
                    minHeight: 10,
                    backgroundColor: Colors.grey.shade200,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(
                      Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          buildSectionTitle(
            'Rekap Per Kelas',
            '${rows.length} kelas dalam laporan',
          ),
          const SizedBox(height: 14),

          if (rows.isEmpty)
            buildDataUnavailableState()
          else
            ...rows.map(buildClassCard),

          const SizedBox(height: 20),
          Center(
            child: TextButton.icon(
              onPressed: reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Perbarui Rekap'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'Rekap & Pemantauan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              onPressed: reload,
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh),
            ),
            const SizedBox(width: 5),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Rekap Absensi'),
              Tab(text: 'Kegiatan & Foto'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
          children: [
            FutureBuilder<Map<String, dynamic>>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: primaryBlue,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return buildError(snapshot.error.toString());
                }

                final result = snapshot.data;

                if (result == null || result['success'] != true) {
                  return buildError(
                    result?['message']?.toString() ??
                        'Respons API tidak valid.',
                  );
                }

                final rows = parseRows(result['data']);

                debugPrint('JUMLAH DATA REKAP: ${rows.length}');

                return buildReport(rows);
              },
            ),
            buildActivitiesTab(),
          ],
        ),
        ),
      ),
    );
  }
}
