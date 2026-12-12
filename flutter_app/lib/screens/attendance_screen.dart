
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_animations.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final api = ApiService();

  List<Map<String, dynamic>> students = [];
  final Map<int, String> statuses = {};

  bool loading = true;
  bool saving = false;
  String? error;
  int? classId;

  DateTime selectedDate = DateTime.now();
  bool alreadyRecorded = false;

  static const Color primaryBlue = Color(0xFF3478C8);
  static const Color darkBlue = Color(0xFF205493);
  static const Color backgroundColor = Color(0xFFF5F7FB);

  String get date =>
      '${selectedDate.year}-'
      '${selectedDate.month.toString().padLeft(2, '0')}-'
      '${selectedDate.day.toString().padLeft(2, '0')}';

  String get formattedDate =>
      '${selectedDate.day.toString().padLeft(2, '0')}/'
      '${selectedDate.month.toString().padLeft(2, '0')}/'
      '${selectedDate.year}';

  int? getId(dynamic value) {
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  List<Map<String, dynamic>> get classes {
    final Map<int, String> result = {};

    for (final student in students) {
      final id = getId(student['id_kelas']);

      if (id != null) {
        result[id] =
            student['nama_kelas']?.toString() ?? 'Kelas $id';
      }
    }

    return result.entries.map((entry) {
      return {
        'id_kelas': entry.key,
        'nama_kelas': entry.value,
      };
    }).toList();
  }

  List<Map<String, dynamic>> get filteredStudents {
    return students.where((student) {
      return getId(student['id_kelas']) == classId;
    }).toList();
  }

  int get countStatusHadir =>
      filteredStudents.where((s) {
        final id = getId(s['id_siswa']);
        return id != null && statuses[id] == 'Hadir';
      }).length;

  int get countStatusIzin =>
      filteredStudents.where((s) {
        final id = getId(s['id_siswa']);
        return id != null && statuses[id] == 'Izin';
      }).length;

  int get countStatusSakit =>
      filteredStudents.where((s) {
        final id = getId(s['id_siswa']);
        return id != null && statuses[id] == 'Sakit';
      }).length;

  int get countStatusAlpha =>
      filteredStudents.where((s) {
        final id = getId(s['id_siswa']);
        return id != null && statuses[id] == 'Alpha';
      }).length;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result =
          await api.request('api/siswa/index.php');

      if (!mounted) return;

      if (result['success'] == true) {
        students = List<Map<String, dynamic>>.from(
          result['data'] ?? [],
        );

        statuses.clear();

        for (final student in students) {
          final id = getId(student['id_siswa']);

          if (id != null) {
            statuses[id] = 'Hadir';
          }
        }

        final availableClasses = classes;

        if (availableClasses.isNotEmpty) {
          final selectedExists = availableClasses.any(
            (item) => item['id_kelas'] == classId,
          );

          if (!selectedExists) {
            classId = availableClasses.first['id_kelas'] as int;
          }
        } else {
          classId = null;
        }
      } else {
        error = result['message'] ??
            'Gagal mengambil data siswa';
      }
    } catch (e) {
      if (!mounted) return;
      error = 'Tidak dapat mengambil data: $e';
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
      await checkExistingAttendance();
    }
  }

  void changeClass(int? value) {
    if (value == null) return;

    setState(() {
      classId = value;
    });
    checkExistingAttendance();
  }

  Future<void> checkExistingAttendance() async {
    if (classId == null) {
      if (mounted) setState(() => alreadyRecorded = false);
      return;
    }
    try {
      final res = await api.request(
        'api/absensi/index.php?id_kelas=$classId&tanggal=$date',
      );
      final data = res['data'];
      final exists = res['success'] == true &&
          ((data is List && data.isNotEmpty) ||
              (data is Map && data.isNotEmpty));
      if (mounted) {
        setState(() => alreadyRecorded = exists);
      }
    } catch (_) {}
  }

  DateTime get _todayDateOnly {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get _minAllowedDate => DateTime(
        _todayDateOnly.year - 1,
        _todayDateOnly.month,
        _todayDateOnly.day,
      );

  bool get _isSelectedDateAllowed {
    final chosen = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    return !chosen.isBefore(_minAllowedDate) &&
        !chosen.isAfter(_todayDateOnly);
  }

  Future<void> selectDate() async {
    final minDate = _minAllowedDate;
    final maxDate = _todayDateOnly;
    final initial = selectedDate.isBefore(minDate)
        ? minDate
        : (selectedDate.isAfter(maxDate) ? maxDate : selectedDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: maxDate,
      helpText: 'Pilih Tanggal (Maks. 1 tahun lalu)',
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = picked;
      });
      await checkExistingAttendance();
    }
  }

  Future<void> save() async {
    final selectedStudents = filteredStudents;

    if (!_isSelectedDateAllowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tanggal absensi hanya diperbolehkan maksimal 1 tahun ke belakang hingga hari ini.',
          ),
        ),
      );
      return;
    }

    if (classId == null || selectedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kelas yang memiliki siswa.'),
        ),
      );
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      final result = await api.request(
        'api/absensi/index.php',
        method: 'POST',
        body: {
          'id_kelas': classId,
          'tanggal': date,
          'siswa': selectedStudents.map((student) {
            final id = getId(student['id_siswa'])!;

            return {
              'id_siswa': id,
              'status': statuses[id] ?? 'Hadir',
            };
          }).toList(),
        },
      );

      if (!mounted) return;

      if (result['success'] == true) {
        await checkExistingAttendance();
        if (!mounted) return;
        await showAttendanceSuccessDialog(
          context,
          tanggalLabel: formattedDate,
          hadir: countStatusHadir,
          izin: countStatusIzin,
          sakit: countStatusSakit,
          alpha: countStatusAlpha,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ?? 'Gagal menyimpan absensi',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Color statusColor(String status) {
    switch (status) {
      case 'Hadir':
        return Colors.green;
      case 'Izin':
        return Colors.orange;
      case 'Sakit':
        return Colors.blue;
      case 'Alpha':
        return Colors.red;
      default:
        return Colors.grey;
    }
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
          vertical: 13,
          horizontal: 7,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

  Widget buildStatusDropdown(int studentId) {
    final currentStatus = statuses[studentId] ?? 'Hadir';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: statusColor(currentStatus).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: statusColor(currentStatus).withValues(alpha: 0.35),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          itemHeight: 48,
          value: currentStatus,
          icon: const Icon(Icons.keyboard_arrow_down),
          items: [
            'Hadir',
            'Izin',
            'Sakit',
            'Alpha',
          ].map((status) {
            return DropdownMenuItem(
              value: status,
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    color: statusColor(status),
                    size: 11,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    status == 'Alpha' ? 'Tanpa Keterangan' : status,
                    style: TextStyle(
                      color: statusColor(status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: saving
              ? null
              : (value) {
                  if (value == null) return;

                  setState(() {
                    statuses[studentId] = value;
                  });
                },
        ),
      ),
    );
  }

  Widget buildStudentCard(Map<String, dynamic> student) {
    final id = getId(student['id_siswa']);

    if (id == null) return const SizedBox.shrink();

    final nama =
        student['nama_siswa']?.toString() ?? 'Tanpa nama';
    final nis = student['nis']?.toString() ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: primaryBlue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.child_care,
                  color: primaryBlue,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF243247),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'NIS: $nis',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor(
                    statuses[id] ?? 'Hadir',
                  ).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statuses[id] ?? 'Hadir',
                  style: TextStyle(
                    color: statusColor(
                      statuses[id] ?? 'Hadir',
                    ),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Status Kehadiran',
            style: TextStyle(
              fontSize: 12,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          buildStatusDropdown(id),
        ],
      ),
    );
  }

  Widget buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(18),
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
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.fact_check_outlined,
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
                  'Absensi Harian',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Kelola kehadiran siswa dengan mudah.',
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

  Widget buildDatePickerCard() {
    return InkWell(
      onTap: selectDate,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              color: primaryBlue,
              size: 26,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tanggal Absensi',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit_calendar_outlined,
              color: primaryBlue,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedStudents = filteredStudents;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Absensi Siswa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loading || saving ? null : load,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: primaryBlue,
              ),
            )
          : error != null
              ? Center(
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
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : students.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada siswa. Tambahkan data siswa terlebih dahulu.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(
                              16,
                              18,
                              16,
                              12,
                            ),
                            children: [
                              buildHeaderCard(),
                              const SizedBox(height: 18),

                              buildDatePickerCard(),
                              const SizedBox(height: 16),

                              DropdownButtonFormField<int>(
                                initialValue: classId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Pilih Kelas',
                                  prefixIcon: const Icon(
                                    Icons.class_outlined,
                                    color: primaryBlue,
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(14),
                                  ),
                                ),
                                hint: const Text('Pilih kelas'),
                                items: classes.map((item) {
                                  final id =
                                      item['id_kelas'] as int;

                                  return DropdownMenuItem<int>(
                                    value: id,
                                    child: Text(
                                      item['nama_kelas'].toString(),
                                    ),
                                  );
                                }).toList(),
                                onChanged: saving ? null : changeClass,
                              ),
                              const SizedBox(height: 20),

                              const Text(
                                'Ringkasan Kehadiran',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF243247),
                                ),
                              ),
                              const SizedBox(height: 12),

                              if (alreadyRecorded) ...[
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 14),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.orange.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.warning_amber_rounded,
                                        color: Colors.orange.shade800,
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Text(
                                          'Peringatan: Absensi untuk kelas dan tanggal ini sudah tercatat di database.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF9A3412),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              Row(
                                children: [
                                  buildSummaryCard(
                                    'Hadir',
                                    countStatusHadir,
                                    Colors.green,
                                    Icons.check_circle_outline,
                                  ),
                                  const SizedBox(width: 8),
                                  buildSummaryCard(
                                    'Izin',
                                    countStatusIzin,
                                    Colors.orange,
                                    Icons.info_outline,
                                  ),
                                  const SizedBox(width: 8),
                                  buildSummaryCard(
                                    'Sakit',
                                    countStatusSakit,
                                    Colors.blue,
                                    Icons.local_hospital_outlined,
                                  ),
                                  const SizedBox(width: 8),
                                  buildSummaryCard(
                                    'Tanpa Keterangan',
                                    countStatusAlpha,
                                    Colors.red,
                                    Icons.cancel_outlined,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Daftar Siswa',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF243247),
                                    ),
                                  ),
                                  Text(
                                    '${selectedStudents.length} siswa',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              if (selectedStudents.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(25),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(16),
                                  ),
                                  child: const Column(
                                    children: [
                                      Icon(
                                        Icons.people_outline,
                                        size: 45,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'Tidak ada siswa di kelas ini.',
                                        style: TextStyle(
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ...selectedStudents.map(
                                  buildStudentCard,
                                ),
                            ],
                          ),
                        ),

                        SafeArea(
                          top: false,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(
                              16,
                              12,
                              16,
                              16,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.06,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, -3),
                                ),
                              ],
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: primaryBlue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(13),
                                  ),
                                ),
                                onPressed: saving ||
                                        selectedStudents.isEmpty
                                    ? null
                                    : save,
                                icon: saving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child:
                                            CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.save_outlined),
                                label: Text(
                                  saving
                                      ? 'Menyimpan...'
                                      : 'Simpan Absensi',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
    );
  }
}
