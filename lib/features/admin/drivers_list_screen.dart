import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../repositories/user_repository.dart';

class AdminDriversListScreen extends StatefulWidget {
  const AdminDriversListScreen({super.key});

  @override
  State<AdminDriversListScreen> createState() => _AdminDriversListScreenState();
}

class _AdminDriversListScreenState extends State<AdminDriversListScreen> {
  final _userRepo = UserRepository();
  List<UserModel> _drivers = [];
  bool _loading = true;
  String? _error;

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
      final drivers = await _userRepo.getDrivers();
      if (!mounted) return;
      setState(() {
        _drivers = drivers;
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

  Future<void> _toggleBlock(UserModel driver) async {
    final makeBlocked = !driver.isBlocked;
    final actionLabel = makeBlocked ? 'Заблокировать' : 'Разблокировать';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$actionLabel водителя'),
        content: Text(
          makeBlocked
              ? 'Заблокировать водителя ${driver.name}? Он не сможет войти в приложение.'
              : 'Разблокировать водителя ${driver.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: makeBlocked ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _userRepo.setBlocked(driver.id, makeBlocked);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            makeBlocked
                ? 'Водитель ${driver.name} заблокирован'
                : 'Водитель ${driver.name} разблокирован',
          ),
          backgroundColor: Colors.green,
        ),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Водители'),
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
              : _drivers.isEmpty
                  ? const Center(
                      child: Text('Водителей пока нет'),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _drivers.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (_, i) => _DriverCard(
                          driver: _drivers[i],
                          onToggleBlock: () => _toggleBlock(_drivers[i]),
                        ),
                      ),
                    ),
    );
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.driver, required this.onToggleBlock});

  final UserModel driver;
  final VoidCallback onToggleBlock;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: driver.isBlocked
                      ? Colors.red[100]
                      : Colors.green[100],
                  child: Icon(
                    Icons.person,
                    color: driver.isBlocked ? Colors.red : Colors.green[700],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              driver.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (driver.isBlocked)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.red[100],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Заблокирован',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.red),
                              ),
                            ),
                        ],
                      ),
                      Text(driver.email,
                          style: TextStyle(
                              color: Colors.grey[600], fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: _Info(
                    icon: Icons.directions_car,
                    label: 'Машина',
                    value: driver.carModel.isEmpty ? '—' : driver.carModel,
                  ),
                ),
                Expanded(
                  child: _Info(
                    icon: Icons.confirmation_number,
                    label: 'Номер',
                    value: driver.carNumber.isEmpty ? '—' : driver.carNumber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _Info(
                    icon: Icons.star,
                    label: 'Рейтинг',
                    value:
                        '${driver.rating.toStringAsFixed(1)} (${driver.ratingCount})',
                  ),
                ),
                Expanded(
                  child: _Info(
                    icon: Icons.account_balance_wallet,
                    label: 'Баланс',
                    value: '${driver.balance.toStringAsFixed(0)} ₸',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onToggleBlock,
                icon: Icon(driver.isBlocked ? Icons.lock_open : Icons.block),
                label: Text(
                    driver.isBlocked ? 'Разблокировать' : 'Заблокировать'),
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      driver.isBlocked ? Colors.green : Colors.red,
                  side: BorderSide(
                      color: driver.isBlocked ? Colors.green : Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}
