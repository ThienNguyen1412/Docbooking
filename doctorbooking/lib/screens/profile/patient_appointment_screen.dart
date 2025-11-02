import 'package:flutter/material.dart';


class PatientVaccinAppointmentsPage extends StatefulWidget {
  const PatientVaccinAppointmentsPage({
    super.key,
    this.repo, // truyền repo API thực tế vào đây, nếu null dùng dummy
    this.onTapBookNew, // callback khi nhấn "Đặt lịch mới"
  });

  final VaccinePatientRepo? repo;
  final VoidCallback? onTapBookNew;

  @override
  State<PatientVaccinAppointmentsPage> createState() => _PatientVaccinAppointmentsPageState();
}

class _PatientVaccinAppointmentsPageState extends State<PatientVaccinAppointmentsPage> {
  late final VaccinePatientRepo _repo;

  bool _loading = true;
  String? _error;
  List<VaccineAppointment> _all = [];

  @override
  void initState() {
    super.initState();
    _repo = widget.repo ?? DummyVaccinePatientRepo();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _repo.fetchMyAppointments();
      if (!mounted) return;
      setState(() {
        _all = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _cancel(VaccineAppointment a) async {
    final reason = await _askCancelReason();
    if (reason == null) return;
    try {
      await _repo.cancelMyAppointment(id: a.id, reason: reason);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã hủy lịch hẹn'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hủy thất bại: $e'), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _reschedule(VaccineAppointment a) async {
    final picked = await _pickDateTime(initialDate: a.date, initialTime: a.time);
    if (picked == null) return;
    try {
      await _repo.rescheduleMyAppointment(id: a.id, newDate: picked.$1, newTime: picked.$2);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đổi lịch thành công'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đổi lịch thất bại: $e'), backgroundColor: Colors.redAccent));
    }
  }

  Future<String?> _askCancelReason() async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nhập lý do hủy'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Lý do'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim().isEmpty ? null : ctrl.text.trim()),
            child: const Text('Xác nhận', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<(DateTime, String)?> _pickDateTime({required DateTime initialDate, required String initialTime}) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(DateTime.now()) ? initialDate : DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 2, 12, 31),
    );
    if (date == null) return null;

    final parts = initialTime.split(':');
    final initTime = TimeOfDay(
      hour: int.tryParse(parts.firstOrNull ?? '9') ?? 9,
      minute: int.tryParse(parts.elementAtOrNull(1) ?? '0') ?? 0,
    );
    final time = await showTimePicker(context: context, initialTime: initTime);
    if (time == null) return null;

    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return (date, '$hh:$mm');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        // appBar: AppBar(title: Text('Lịch hẹn tiêm vaccine')),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lịch hẹn tiêm vaccine')),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Lỗi: $_error', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _load, child: const Text('Thử lại')),
          ]),
        ),
      );
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Lịch hẹn tiêm vaccine'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Chờ xử lý'),
              Tab(text: 'Đã xác nhận'),
              Tab(text: 'Đã hoàn thành'),
              Tab(text: 'Đã hủy'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AppointmentsList(
              items: _filterByStatus(_all, VacApptStatus.pending),
              onCancel: _cancel,
              onReschedule: _reschedule,
            ),
            _AppointmentsList(
              items: _filterByStatus(_all, VacApptStatus.confirmed),
              onCancel: _cancel,
              onReschedule: _reschedule,
            ),
            _AppointmentsList(
              items: _filterByStatus(_all, VacApptStatus.completed),
              onCancel: null,
              onReschedule: null,
            ),
            _AppointmentsList(
              items: _filterByStatus(_all, VacApptStatus.cancelled),
              onCancel: null,
              onReschedule: null,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: widget.onTapBookNew,
          label: const Text('Đặt lịch mới'),
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }

  List<VaccineAppointment> _filterByStatus(List<VaccineAppointment> src, VacApptStatus s) =>
      src.where((e) => e.status == s).toList(growable: false);
}

/* ===========================
   LIST WIDGET
   =========================== */

class _AppointmentsList extends StatelessWidget {
  const _AppointmentsList({
    required this.items,
    required this.onCancel,
    required this.onReschedule,
  });

  final List<VaccineAppointment> items;
  final Future<void> Function(VaccineAppointment a)? onCancel;
  final Future<void> Function(VaccineAppointment a)? onReschedule;

  Color _statusColor(VacApptStatus s) {
    switch (s) {
      case VacApptStatus.pending:
        return Colors.orange;
      case VacApptStatus.confirmed:
        return Colors.blue;
      case VacApptStatus.completed:
        return Colors.green;
      case VacApptStatus.cancelled:
        return Colors.red;
    }
  }

  IconData _statusIcon(VacApptStatus s) {
    switch (s) {
      case VacApptStatus.pending:
        return Icons.hourglass_top_rounded;
      case VacApptStatus.confirmed:
        return Icons.check_circle_outline;
      case VacApptStatus.completed:
        return Icons.verified_rounded;
      case VacApptStatus.cancelled:
        return Icons.cancel;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text('Không có lịch hẹn nào', style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        // trigger parent refresh via pop-repush pattern or provide a callback if needed
        // here we simply end quickly; parent page has its own pull-to-refresh on top-level
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final a = items[index];
          final color = _statusColor(a.status);
          final icon = _statusIcon(a.status);
          final dateStr = '${a.date.day.toString().padLeft(2, '0')}/${a.date.month.toString().padLeft(2, '0')}/${a.date.year}';

          final canManage = a.status == VacApptStatus.pending || a.status == VacApptStatus.confirmed;

          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withOpacity(0.12),
                child: Icon(icon, color: color),
              ),
              title: Text(a.vaccineName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${a.patientFullName} • ${a.phone}\n$dateStr lúc ${a.time}'
                '${a.status == VacApptStatus.cancelled && (a.cancelReason ?? '').isNotEmpty ? '\nLý do hủy: ${a.cancelReason}' : ''}',
              ),
              isThreeLine: true,
              trailing: canManage
                  ? Wrap(
                      spacing: 4,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_calendar, color: Colors.orange),
                          tooltip: 'Đổi lịch',
                          onPressed: onReschedule == null ? null : () => onReschedule!(a),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          tooltip: 'Hủy lịch',
                          onPressed: onCancel == null ? null : () => onCancel!(a),
                        ),
                      ],
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

/* ===========================
   MODELS + REPO (patient)
   =========================== */

enum VacApptStatus { pending, confirmed, completed, cancelled }

class VaccineAppointment {
  final String id;
  final String patientFullName;
  final String phone;
  final String vaccineId;
  final String vaccineName;
  final DateTime date; // ngày (yyyy-MM-dd)
  final String time; // "HH:mm"
  final VacApptStatus status;
  final String? cancelReason;

  VaccineAppointment({
    required this.id,
    required this.patientFullName,
    required this.phone,
    required this.vaccineId,
    required this.vaccineName,
    required this.date,
    required this.time,
    required this.status,
    this.cancelReason,
  });

  VaccineAppointment copyWith({
    String? id,
    String? patientFullName,
    String? phone,
    String? vaccineId,
    String? vaccineName,
    DateTime? date,
    String? time,
    VacApptStatus? status,
    String? cancelReason,
  }) {
    return VaccineAppointment(
      id: id ?? this.id,
      patientFullName: patientFullName ?? this.patientFullName,
      phone: phone ?? this.phone,
      vaccineId: vaccineId ?? this.vaccineId,
      vaccineName: vaccineName ?? this.vaccineName,
      date: date ?? this.date,
      time: time ?? this.time,
      status: status ?? this.status,
      cancelReason: cancelReason ?? this.cancelReason,
    );
  }
}

abstract class VaccinePatientRepo {
  Future<List<VaccineAppointment>> fetchMyAppointments();
  Future<void> cancelMyAppointment({required String id, String? reason});
  Future<void> rescheduleMyAppointment({required String id, required DateTime newDate, required String newTime});
}

/// Dummy repo để chạy UI; thay bằng repo gọi API thực tế của bạn.
class DummyVaccinePatientRepo implements VaccinePatientRepo {
  final List<VaccineAppointment> _items = [
    VaccineAppointment(
      id: 'a1',
      patientFullName: 'Nguyễn Văn A',
      phone: '0900000001',
      vaccineId: 'v1',
      vaccineName: 'Vaccine Cúm',
      date: DateTime.now().add(const Duration(days: 3)),
      time: '09:00',
      status: VacApptStatus.pending,
    ),
    VaccineAppointment(
      id: 'a2',
      patientFullName: 'Nguyễn Văn A',
      phone: '0900000001',
      vaccineId: 'v2',
      vaccineName: 'Vaccine Viêm gan B',
      date: DateTime.now().add(const Duration(days: 7)),
      time: '10:30',
      status: VacApptStatus.confirmed,
    ),
    VaccineAppointment(
      id: 'a3',
      patientFullName: 'Nguyễn Văn A',
      phone: '0900000001',
      vaccineId: 'v3',
      vaccineName: 'Vaccine Uốn ván',
      date: DateTime.now().subtract(const Duration(days: 5)),
      time: '14:00',
      status: VacApptStatus.completed,
    ),
    VaccineAppointment(
      id: 'a4',
      patientFullName: 'Nguyễn Văn A',
      phone: '0900000001',
      vaccineId: 'v4',
      vaccineName: 'Vaccine Sởi',
      date: DateTime.now().add(const Duration(days: 2)),
      time: '08:00',
      status: VacApptStatus.cancelled,
      cancelReason: 'Bận công việc',
    ),
  ];

  @override
  Future<List<VaccineAppointment>> fetchMyAppointments() async {
    await Future.delayed(const Duration(milliseconds: 250));
    // In real API, filter by current patientId (token)
    return _items.toList(growable: false);
  }

  @override
  Future<void> cancelMyAppointment({required String id, String? reason}) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final i = _items.indexWhere((e) => e.id == id);
    if (i >= 0) {
      _items[i] = _items[i].copyWith(status: VacApptStatus.cancelled, cancelReason: reason);
    }
  }

  @override
  Future<void> rescheduleMyAppointment({required String id, required DateTime newDate, required String newTime}) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final i = _items.indexWhere((e) => e.id == id);
    if (i >= 0) {
      _items[i] = _items[i].copyWith(date: newDate, time: newTime, status: VacApptStatus.confirmed);
    }
  }
}

/* ===========================
   Small extension helpers
   =========================== */
extension _SafeElementAt<T> on List<T> {
  T? elementAtOrNull(int index) => (index >= 0 && index < length) ? this[index] : null;
}
extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}