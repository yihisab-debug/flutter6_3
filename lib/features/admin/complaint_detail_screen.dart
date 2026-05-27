import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/complaint_model.dart';
import '../../repositories/complaint_repository.dart';
import '../../repositories/user_repository.dart';

class ComplaintDetailScreen extends StatefulWidget {
  const ComplaintDetailScreen({super.key, required this.complaint});

  final ComplaintModel complaint;

  @override
  State<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends State<ComplaintDetailScreen> {
  final _responseCtrl = TextEditingController();
  final _refundCtrl = TextEditingController();
  final _repo = ComplaintRepository();
  final _userRepo = UserRepository();
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _responseCtrl.text = widget.complaint.adminResponse;
    if (widget.complaint.refundAmount > 0) {
      _refundCtrl.text = widget.complaint.refundAmount.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _responseCtrl.dispose();
    _refundCtrl.dispose();
    super.dispose();
  }

  Future<void> _resolve(bool approved) async {
    final response = _responseCtrl.text.trim();
    if (response.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Введите ответ для пользователя'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final refundText = _refundCtrl.text.trim();
    final refundAmount = double.tryParse(refundText) ?? 0;

    if (approved && refundAmount < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сумма возврата не может быть отрицательной'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _processing = true);

    try {
      bool refundProcessed = false;

      
      if (approved && refundAmount > 0) {
        try {
          final passenger =
              await _userRepo.getUserById(widget.complaint.fromUserId);
          await _userRepo.updateBalance(
            passenger.id,
            passenger.balance + refundAmount,
          );
          refundProcessed = true;
        } catch (e) {

          
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Не удалось вернуть деньги автоматически: $e',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }

      await _repo.resolveComplaint(
        complaintId: widget.complaint.id,
        adminResponse: response,
        approved: approved,
        refundAmount: approved ? refundAmount : 0,
        refundProcessed: refundProcessed,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approved
                ? (refundAmount > 0
                    ? 'Жалоба удовлетворена, возвращено ${refundAmount.toStringAsFixed(0)} ₸'
                    : 'Жалоба удовлетворена')
                : 'Жалоба отклонена',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.complaint;
    final isPending = c.isPending;

    return Scaffold(
      appBar: AppBar(title: const Text('Жалоба')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          _StatusBanner(complaint: c),
          const SizedBox(height: 16),

          _Section(
            title: 'Информация о жалобе',
            children: [
              _InfoRow(
                  icon: Icons.label,
                  label: 'Тема',
                  value: c.reason),
              _InfoRow(
                icon: Icons.access_time,
                label: 'Дата',
                value: c.createdAt == null
                    ? '—'
                    : DateFormat('dd.MM.yyyy HH:mm').format(c.createdAt!),
              ),
              _InfoRow(
                icon: Icons.person,
                label: 'От кого',
                value: '${c.fromUserName} (${c.fromUserRole})',
              ),
              if (c.againstUserName.isNotEmpty)
                _InfoRow(
                  icon: Icons.person_off,
                  label: 'На кого',
                  value: c.againstUserName,
                ),
              if (c.rideId.isNotEmpty)
                _InfoRow(
                  icon: Icons.directions_car,
                  label: 'ID поездки',
                  value: c.rideId,
                ),
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Описание',
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: Text(c.description.isEmpty ? '—' : c.description),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Text(
            isPending ? 'Ваш ответ' : 'Ответ администратора',
            style:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _responseCtrl,
            enabled: isPending && !_processing,
            maxLines: 5,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Опишите решение по жалобе...',
            ),
          ),

          if (isPending) ...[
            const SizedBox(height: 16),
            const Text(
              'Сумма возврата (₸)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Если оставить 0 — деньги не возвращаются. '
              'Если указать сумму — будет автоматически добавлена на баланс пассажира при одобрении жалобы.',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _refundCtrl,
              enabled: !_processing,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.payments),
                hintText: '0',
                suffixText: '₸',
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _processing ? null : () => _resolve(false),
                    icon: const Icon(Icons.close),
                    label: const Text('Отклонить'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _processing ? null : () => _resolve(true),
                    icon: _processing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: const Text('Удовлетворить'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (!isPending) ...[
            const SizedBox(height: 16),
            if (c.refundAmount > 0)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.refundProcessed
                      ? Colors.green[50]
                      : Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: c.refundProcessed
                        ? Colors.green[200]!
                        : Colors.orange[200]!,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      c.refundProcessed
                          ? Icons.check_circle
                          : Icons.error_outline,
                      color: c.refundProcessed
                          ? Colors.green
                          : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        c.refundProcessed
                            ? 'Возвращено ${c.refundAmount.toStringAsFixed(0)} ₸ на баланс пассажира'
                            : 'Возврат ${c.refundAmount.toStringAsFixed(0)} ₸ не был обработан автоматически',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.complaint});

  final ComplaintModel complaint;

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (complaint.status) {
      case ComplaintStatus.pending:
        color = Colors.orange;
        icon = Icons.hourglass_top;
        break;
      case ComplaintStatus.resolved:
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case ComplaintStatus.rejected:
        color = Colors.grey;
        icon = Icons.cancel;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(
            ComplaintStatus.label(complaint.status),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            child: Text(label,
                style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
