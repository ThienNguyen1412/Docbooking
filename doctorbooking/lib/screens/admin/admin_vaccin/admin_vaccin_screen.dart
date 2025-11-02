import 'dart:async';
import 'package:flutter/material.dart';

// Admin screen with two dashboards:
// - Vaccine Appointments management
// - Vaccine inventory management
class AdminVaccinScreen extends StatelessWidget {
  const AdminVaccinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          toolbarHeight: 0, // Ẩn khu vực tiêu đề
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.event_note), text: 'Lịch hẹn vaccine'),
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Kho vaccine'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            VaccinAppointmentsAdminDashboard(),
            VaccinInventoryAdminDashboard(),
          ],
        ),
      ),
    );
  }
}

/* ==============================
   Models (simple local types)
   ============================== */

enum VacApptStatus { pending, confirmed, completed, cancelled }

String vacApptStatusToString(VacApptStatus s) {
  switch (s) {
    case VacApptStatus.pending:
      return 'Pending';
    case VacApptStatus.confirmed:
      return 'Confirmed';
    case VacApptStatus.completed:
      return 'Completed';
    case VacApptStatus.cancelled:
      return 'Cancelled';
  }
}

VacApptStatus vacApptStatusFromString(String s) {
  final low = s.toLowerCase();
  if (low.contains('confirm')) return VacApptStatus.confirmed;
  if (low.contains('complete')) return VacApptStatus.completed;
  if (low.contains('cancel')) return VacApptStatus.cancelled;
  return VacApptStatus.pending;
}

class Vaccine {
  final String id;
  final String name;
  final String manufacturer;
  final int doseRequired;
  final int stock;
  final int? minAge;
  final String? notes;

  Vaccine({
    required this.id,
    required this.name,
    required this.manufacturer,
    required this.doseRequired,
    required this.stock,
    this.minAge,
    this.notes,
  });

  Vaccine copyWith({
    String? id,
    String? name,
    String? manufacturer,
    int? doseRequired,
    int? stock,
    int? minAge,
    String? notes,
  }) {
    return Vaccine(
      id: id ?? this.id,
      name: name ?? this.name,
      manufacturer: manufacturer ?? this.manufacturer,
      doseRequired: doseRequired ?? this.doseRequired,
      stock: stock ?? this.stock,
      minAge: minAge ?? this.minAge,
      notes: notes ?? this.notes,
    );
  }
}

class VaccineAppointment {
  final String id;
  final String patientFullName;
  final String phone;
  final String vaccineId;
  final String vaccineName;
  final DateTime date; // only date part is used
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

/* ======================================
   Repository abstraction + dummy impl
   Replace DummyVaccineAdminRepo with your API repo.
   ====================================== */

abstract class VaccineAdminRepo {
  // Vaccine inventory
  Future<List<Vaccine>> fetchVaccines({String? search});
  Future<Vaccine> createOrUpdateVaccine(Vaccine vaccine);
  Future<void> deleteVaccine(String id);
  Future<void> adjustVaccineStock(String id, int delta);

  // Vaccine appointments
  Future<List<VaccineAppointment>> fetchAppointments({
    String? search,
    VacApptStatus? status,
  });
  Future<void> updateAppointmentStatus({
    required String id,
    required VacApptStatus status,
    String? cancelReason,
  });
}

// Simple in-memory dummy repo for UI wiring.
// Replace by real API integration later.
class DummyVaccineAdminRepo implements VaccineAdminRepo {
  final List<Vaccine> _vaccines = [];
  final List<VaccineAppointment> _appointments = [];

  String _id() => DateTime.now().millisecondsSinceEpoch.toString();

  @override
  Future<List<Vaccine>> fetchVaccines({String? search}) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (search == null || search.trim().isEmpty) return List.unmodifiable(_vaccines);
    final s = search.toLowerCase();
    return _vaccines
        .where((v) => v.name.toLowerCase().contains(s) || v.manufacturer.toLowerCase().contains(s))
        .toList(growable: false);
  }

  @override
  Future<Vaccine> createOrUpdateVaccine(Vaccine vaccine) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final idx = _vaccines.indexWhere((v) => v.id == vaccine.id);
    if (idx >= 0) {
      _vaccines[idx] = vaccine;
      return vaccine;
    } else {
      final newV = vaccine.copyWith(id: _id());
      _vaccines.add(newV);
      return newV;
    }
  }

  @override
  Future<void> deleteVaccine(String id) async {
    await Future.delayed(const Duration(milliseconds: 150));
    _vaccines.removeWhere((v) => v.id == id);
  }

  @override
  Future<void> adjustVaccineStock(String id, int delta) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final i = _vaccines.indexWhere((v) => v.id == id);
    if (i >= 0) {
      final newStock = (_vaccines[i].stock + delta).clamp(0, 1 << 31);
      _vaccines[i] = _vaccines[i].copyWith(stock: newStock);
    }
  }

  @override
  Future<List<VaccineAppointment>> fetchAppointments({
    String? search,
    VacApptStatus? status,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    Iterable<VaccineAppointment> it = _appointments;
    if (status != null) it = it.where((a) => a.status == status);
    if (search != null && search.trim().isNotEmpty) {
      final s = search.toLowerCase();
      it = it.where((a) =>
          a.patientFullName.toLowerCase().contains(s) ||
          a.phone.toLowerCase().contains(s) ||
          a.vaccineName.toLowerCase().contains(s));
    }
    return it.toList(growable: false);
  }

  @override
  Future<void> updateAppointmentStatus({
    required String id,
    required VacApptStatus status,
    String? cancelReason,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final i = _appointments.indexWhere((a) => a.id == id);
    if (i >= 0) {
      _appointments[i] = _appointments[i].copyWith(
        status: status,
        cancelReason: cancelReason,
      );
    }
  }
}

// Use a global instance for simplicity.
// Swap this to a real implementation later.
final VaccineAdminRepo _repo = DummyVaccineAdminRepo();

/* ======================================
   Vaccin Appointments Admin Dashboard
   ====================================== */

class VaccinAppointmentsAdminDashboard extends StatefulWidget {
  const VaccinAppointmentsAdminDashboard({super.key});

  @override
  State<VaccinAppointmentsAdminDashboard> createState() => _VaccinAppointmentsAdminDashboardState();
}

class _VaccinAppointmentsAdminDashboardState extends State<VaccinAppointmentsAdminDashboard> {
  bool _loading = true;
  String? _error;
  List<VaccineAppointment> _items = [];
  String _search = '';
  VacApptStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _repo.fetchAppointments(search: _search, status: _statusFilter);
      setState(() {
        _items = res;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _confirm(VaccineAppointment a) async {
    await _repo.updateAppointmentStatus(id: a.id, status: VacApptStatus.confirmed);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xác nhận lịch hẹn')));
    }
  }

  Future<void> _complete(VaccineAppointment a) async {
    await _repo.updateAppointmentStatus(id: a.id, status: VacApptStatus.completed);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã đánh dấu hoàn thành')));
    }
  }

  Future<void> _cancel(VaccineAppointment a) async {
    final reason = await _askCancelReason();
    if (reason == null) return;
    await _repo.updateAppointmentStatus(id: a.id, status: VacApptStatus.cancelled, cancelReason: reason);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã hủy lịch hẹn')));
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

  Widget _statusChip(String label, VacApptStatus? status) {
    final selected = _statusFilter == status;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _statusFilter = status;
        });
        _load();
      },
    );
  }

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
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Lỗi: $_error', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _load, child: const Text('Thử lại')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm theo tên bệnh nhân / SĐT / vaccine...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) {
              _search = v.trim();
              _load();
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statusChip('Tất cả', null),
              _statusChip('Chờ xử lý', VacApptStatus.pending),
              _statusChip('Đã xác nhận', VacApptStatus.confirmed),
              _statusChip('Đã hoàn thành', VacApptStatus.completed),
              _statusChip('Đã hủy', VacApptStatus.cancelled),
            ],
          ),
          const SizedBox(height: 12),
          if (_items.isEmpty)
            const _EmptyBox(message: 'Không có lịch hẹn nào')
          else
            ..._items.map((a) {
              final color = _statusColor(a.status);
              final icon = _statusIcon(a.status);
              final dateStr = '${a.date.day.toString().padLeft(2, '0')}/${a.date.month.toString().padLeft(2, '0')}/${a.date.year}';
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withOpacity(0.12),
                    child: Icon(icon, color: color),
                  ),
                  title: Text(a.patientFullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${a.vaccineName}\n$dateStr lúc ${a.time}'
                      '${a.status == VacApptStatus.cancelled && (a.cancelReason ?? '').isNotEmpty ? '\nLý do hủy: ${a.cancelReason}' : ''}'),
                  isThreeLine: true,
                  trailing: _AppointmentActions(
                    status: a.status,
                    onConfirm: () => _confirm(a),
                    onComplete: () => _complete(a),
                    onCancel: () => _cancel(a),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AppointmentActions extends StatelessWidget {
  final VacApptStatus status;
  final VoidCallback onConfirm;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  const _AppointmentActions({
    required this.status,
    required this.onConfirm,
    required this.onComplete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    if (status == VacApptStatus.pending) {
      return Wrap(
        spacing: 4,
        children: [
          IconButton(icon: const Icon(Icons.check_circle, color: Colors.blue), tooltip: 'Xác nhận', onPressed: onConfirm),
          IconButton(icon: const Icon(Icons.cancel, color: Colors.red), tooltip: 'Hủy', onPressed: onCancel),
        ],
      );
    } else if (status == VacApptStatus.confirmed) {
      return Wrap(
        spacing: 4,
        children: [
          IconButton(icon: const Icon(Icons.verified, color: Colors.green), tooltip: 'Hoàn thành', onPressed: onComplete),
          IconButton(icon: const Icon(Icons.cancel, color: Colors.red), tooltip: 'Hủy', onPressed: onCancel),
        ],
      );
    } else {
      return const SizedBox.shrink();
    }
  }
}

/* ======================================
   Vaccine Inventory Admin Dashboard
   ====================================== */

class VaccinInventoryAdminDashboard extends StatefulWidget {
  const VaccinInventoryAdminDashboard({super.key});

  @override
  State<VaccinInventoryAdminDashboard> createState() => _VaccinInventoryAdminDashboardState();
}

class _VaccinInventoryAdminDashboardState extends State<VaccinInventoryAdminDashboard> {
  bool _loading = true;
  String? _error;
  List<Vaccine> _items = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _repo.fetchVaccines(search: _search);
      setState(() {
        _items = res;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openForm({Vaccine? initial}) async {
    final result = await showModalBottomSheet<Vaccine>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _VaccineForm(initial: initial),
      ),
    );
    if (result != null) {
      await _repo.createOrUpdateVaccine(result);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lưu vaccine thành công')));
      }
    }
  }

  Future<void> _adjustStock(Vaccine v, int deltaSign) async {
    final ctrl = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(deltaSign > 0 ? 'Nhập số lượng nhập kho' : 'Nhập số lượng xuất kho'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Số lượng'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
          TextButton(
            onPressed: () {
              final n = int.tryParse(ctrl.text) ?? 0;
              Navigator.pop(ctx, n > 0 ? n : null);
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (amount == null) return;
    await _repo.adjustVaccineStock(v.id, deltaSign * amount);
    await _load();
  }

  Future<void> _delete(Vaccine v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa vaccine'),
        content: Text('Bạn có chắc muốn xóa "${v.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xóa', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    await _repo.deleteVaccine(v.id);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa vaccine')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        label: const Text('Thêm vaccine'),
        icon: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Lỗi: $_error', style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 8),
                      ElevatedButton(onPressed: _load, child: const Text('Thử lại')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Tìm theo tên / hãng sản xuất...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (v) {
                          _search = v.trim();
                          _load();
                        },
                      ),
                      const SizedBox(height: 12),
                      if (_items.isEmpty)
                        const _EmptyBox(message: 'Chưa có vaccine trong kho')
                      else
                        ..._items.map((v) {
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.teal.withOpacity(0.12),
                                child: const Icon(Icons.vaccines, color: Colors.teal),
                              ),
                              title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                'Hãng: ${v.manufacturer}'
                                '${v.doseRequired > 0 ? '\nSố mũi: ${v.doseRequired}' : ''}'
                                '\nTồn kho: ${v.stock}'
                                '${v.minAge != null ? '  •  Tối thiểu: ${v.minAge}+' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  switch (value) {
                                    case 'edit':
                                      _openForm(initial: v);
                                      break;
                                    case 'in':
                                      _adjustStock(v, 1);
                                      break;
                                    case 'out':
                                      _adjustStock(v, -1);
                                      break;
                                    case 'delete':
                                      _delete(v);
                                      break;
                                  }
                                },
                                itemBuilder: (ctx) => const [
                                  PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit), title: Text('Chỉnh sửa'))),
                                  PopupMenuItem(value: 'in', child: ListTile(leading: Icon(Icons.call_received), title: Text('Nhập kho'))),
                                  PopupMenuItem(value: 'out', child: ListTile(leading: Icon(Icons.call_made), title: Text('Xuất kho'))),
                                  PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete, color: Colors.red), title: Text('Xóa'))),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}

/* ======================================
   Reusable widgets/forms
   ====================================== */

class _EmptyBox extends StatelessWidget {
  final String message;
  const _EmptyBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(message, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _VaccineForm extends StatefulWidget {
  final Vaccine? initial;
  const _VaccineForm({this.initial});

  @override
  State<_VaccineForm> createState() => _VaccineFormState();
}

class _VaccineFormState extends State<_VaccineForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _manu;
  // Removed doseRequired and stock from the form as requested
  late TextEditingController _minAge;
  late TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final v = widget.initial;
    _name = TextEditingController(text: v?.name ?? '');
    _manu = TextEditingController(text: v?.manufacturer ?? '');
    _minAge = TextEditingController(text: v?.minAge?.toString() ?? '');
    _notes = TextEditingController(text: v?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _manu.dispose();
    _minAge.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final v = widget.initial;
    final vaccine = Vaccine(
      id: v?.id ?? '', // repo will assign id if empty (dummy implementation)
      name: _name.text.trim(),
      manufacturer: _manu.text.trim(),
      // Keep existing values when editing; default when creating
      doseRequired: v?.doseRequired ?? 1,
      stock: v?.stock ?? 0,
      minAge: _minAge.text.trim().isEmpty ? v?.minAge : int.tryParse(_minAge.text.trim()),
      notes: _notes.text.trim().isEmpty ? v?.notes : _notes.text.trim(),
    );
    Navigator.pop(context, vaccine);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(isEdit ? 'Chỉnh sửa vaccine' : 'Thêm vaccine mới', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Tên vaccine', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _manu,
              decoration: const InputDecoration(labelText: 'Hãng sản xuất', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _minAge,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Tuổi tối thiểu (tùy chọn)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Ghi chú (tùy chọn)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.save),
                label: Text(isEdit ? 'Lưu thay đổi' : 'Tạo vaccine'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}