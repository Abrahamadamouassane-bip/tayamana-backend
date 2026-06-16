import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../providers/admin_provider.dart';

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(paymentsProvider);
    final fmt   = NumberFormat.decimalPattern('fr');

    return Scaffold(
      appBar: AppBar(title: const Text('Paiements')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        icon: const Icon(Icons.add), label: const Text('Enregistrer'),
      ),
      body: async.when(
        loading: () => const ShimmerList(),
        error:   (e, _) => ErrorRetry(message: e.toString(), onRetry: () => ref.invalidate(paymentsProvider)),
        data:    (list) {
          final total = list.fold<double>(0, (s, p) => s + ((p['amount'] as num?) ?? 0).toDouble());
          return Column(children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(gradient: AppColors.adminGradient, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 32),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Total encaissé', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  Text('${fmt.format(total)} FCFA', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                ]),
              ]),
            ),
            Expanded(
              child: list.isEmpty ? const EmptyState(message: 'Aucun paiement.', icon: Icons.payments_outlined) :
              RefreshIndicator(
                onRefresh: () async => ref.invalidate(paymentsProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final p = list[i];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.payments_rounded, color: AppColors.accent),
                        ),
                        title:    Text(p['student_name'] ?? '', style: Theme.of(context).textTheme.titleSmall),
                        subtitle: Text('Tranche ${p['tranche']} • ${p['class_name']} • ${p['payment_date']}'),
                        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('${fmt.format((p['amount'] as num).toDouble())} FCFA',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accent)),
                          Text(p['payment_method'] ?? '', style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref) async {
    final students    = ref.read(studentsProvider).valueOrNull ?? [];
    final schoolYears = ref.read(schoolYearsProvider).valueOrNull ?? [];
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _PaymentForm(students: students, schoolYears: schoolYears),
    );
    if (result == true) ref.invalidate(paymentsProvider);
  }
}

class _PaymentForm extends StatefulWidget {
  final List students, schoolYears;
  const _PaymentForm({required this.students, required this.schoolYears});

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  final _amount  = TextEditingController();
  final _notes   = TextEditingController();
  int?    _studentId, _yearId, _tranche;
  String  _method  = 'cash';
  bool    _loading = false;

  @override
  void dispose() { _amount.dispose(); _notes.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_studentId == null || _yearId == null || _tranche == null || _amount.text.isEmpty) {
      showSnack(context, 'Remplissez tous les champs.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.recordPayment({
        'studentId': _studentId, 'schoolYearId': _yearId, 'amount': double.parse(_amount.text),
        'tranche': _tranche, 'paymentMethod': _method, 'notes': _notes.text.isEmpty ? null : _notes.text,
      });
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Enregistrer un paiement', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      DropdownButtonFormField<int>(
        decoration: const InputDecoration(labelText: 'Élève *'),
        items: widget.students.map<DropdownMenuItem<int>>((s) => DropdownMenuItem(value: s['id'] as int, child: Text('${s['first_name']} ${s['last_name']}'))).toList(),
        onChanged: (v) => setState(() => _studentId = v),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        decoration: const InputDecoration(labelText: 'Année scolaire *'),
        items: widget.schoolYears.map<DropdownMenuItem<int>>((y) => DropdownMenuItem(value: y['id'] as int, child: Text(y['label'] ?? ''))).toList(),
        onChanged: (v) => setState(() => _yearId = v),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        decoration: const InputDecoration(labelText: 'Tranche *'),
        items: [1, 2, 3].map((t) => DropdownMenuItem(value: t, child: Text('Tranche $t'))).toList(),
        onChanged: (v) => setState(() => _tranche = v),
      ),
      const SizedBox(height: 12),
      TextField(controller: _amount, decoration: const InputDecoration(labelText: 'Montant *', suffixText: 'FCFA'), keyboardType: TextInputType.number),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _method,
        decoration: const InputDecoration(labelText: 'Méthode de paiement'),
        items: const [
          DropdownMenuItem(value: 'cash',         child: Text('Espèces')),
          DropdownMenuItem(value: 'mobile_money', child: Text('Mobile money')),
          DropdownMenuItem(value: 'bank',         child: Text('Virement bancaire')),
        ],
        onChanged: (v) => setState(() => _method = v!),
      ),
      const SizedBox(height: 12),
      TextField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes (optionnel)')),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _loading ? null : _save, child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Enregistrer le paiement')),
    ])),
  );
}
