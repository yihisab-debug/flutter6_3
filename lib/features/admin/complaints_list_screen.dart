import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/complaint_model.dart';
import '../../repositories/complaint_repository.dart';
import 'complaint_detail_screen.dart';

class ComplaintsListScreen extends StatefulWidget {
  const ComplaintsListScreen({super.key});

  @override
  State<ComplaintsListScreen> createState() => _ComplaintsListScreenState();
}

class _ComplaintsListScreenState extends State<ComplaintsListScreen>
    with SingleTickerProviderStateMixin {
  final _repo = ComplaintRepository();
  late final TabController _tab;

  List<ComplaintModel> _all = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.getAllComplaints();
      if (!mounted) return;
      setState(() {
        _all = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<ComplaintModel> _byStatus(String? status) {
    if (status == null) return _all;
    return _all.where((c) => c.status == status).toList();
  }

  @override
  Widget build(BuildContext context) {
    final pending = _byStatus(ComplaintStatus.pending);
    final resolved = _byStatus(ComplaintStatus.resolved);
    final rejected = _byStatus(ComplaintStatus.rejected);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Жалобы'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: 'Новые (${pending.length})'),
            Tab(text: 'Решены (${resolved.length})'),
            Tab(text: 'Отклонены (${rejected.length})'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 48, color: Colors.red),
                      const SizedBox(height: 12),
                      Text(_error!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _load,
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tab,
                  children: [
                    _List(items: pending, onChanged: _load),
                    _List(items: resolved, onChanged: _load),
                    _List(items: rejected, onChanged: _load),
                  ],
                ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.items, required this.onChanged});

  final List<ComplaintModel> items;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox, size: 56, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text('Жалоб нет', style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => onChanged(),
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _ComplaintTile(
          complaint: items[i],
          onTap: () async {
            final changed = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => ComplaintDetailScreen(complaint: items[i]),
              ),
            );
            if (changed == true) onChanged();
          },
        ),
      ),
    );
  }
}

class _ComplaintTile extends StatelessWidget {
  const _ComplaintTile({required this.complaint, required this.onTap});

  final ComplaintModel complaint;
  final VoidCallback onTap;

  Color _statusColor(BuildContext context) {
    switch (complaint.status) {
      case ComplaintStatus.pending:
        return Colors.orange;
      case ComplaintStatus.resolved:
        return Colors.green;
      case ComplaintStatus.rejected:
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(context);
    final dateStr = complaint.createdAt == null
        ? '—'
        : DateFormat('dd.MM HH:mm').format(complaint.createdAt!);

    return Card(
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ComplaintStatus.label(complaint.status),
                      style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Spacer(),
                  Text(dateStr,
                      style:
                          TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                complaint.reason,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                complaint.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.person_outline,
                      size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'От: ${complaint.fromUserName} (${complaint.fromUserRole})',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[700]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (complaint.refundAmount > 0) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.payments,
                        size: 16,
                        color: complaint.refundProcessed
                            ? Colors.green
                            : Colors.orange),
                    const SizedBox(width: 4),
                    Text(
                      complaint.refundProcessed
                          ? 'Возвращено ${complaint.refundAmount.toStringAsFixed(0)} ₸'
                          : 'К возврату ${complaint.refundAmount.toStringAsFixed(0)} ₸',
                      style: TextStyle(
                        fontSize: 12,
                        color: complaint.refundProcessed
                            ? Colors.green
                            : Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
