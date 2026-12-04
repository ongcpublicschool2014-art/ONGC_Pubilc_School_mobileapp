import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/labels.dart';
import '../../widgets/trip_widgets.dart';

/// An expense of the trip (tr_crew_expense_save): what for, how much, how
/// it was paid, the bill. The office approves it (or the school's limit does
/// at once); its state shows on the trip.
class ExpenseScreen extends ConsumerStatefulWidget {
  final int tripId;
  const ExpenseScreen({super.key, required this.tripId});

  @override
  ConsumerState<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends ConsumerState<ExpenseScreen> {
  TripExpenseType? _type;
  TripExpensePaymentMode _mode = TripExpensePaymentMode.cash;
  final _amount = TextEditingController(), _billNo = TextEditingController(), _remarks = TextEditingController();
  String? _photoId, _typeError, _amountError, _remarksError;

  @override
  void dispose() {
    _amount.dispose();
    _billNo.dispose();
    _remarks.dispose();
    super.dispose();
  }

  double? get _value {
    final v = double.tryParse(_amount.text.trim());
    return v == null || v <= 0 || v > 100000 ? null : (v * 100).roundToDouble() / 100;
  }

  void _save() {
    final l = AppLocalizations.of(context);
    final trip = ref.read(tripProvider(widget.tripId));
    if (trip == null) return;
    setState(() {
      _typeError = _type == null ? l.chooseExpenseType : null;
      _amountError = _value == null ? l.amountInvalid : null;
      _remarksError = _type == TripExpenseType.other && _remarks.text.trim().isEmpty ? l.otherNeedsRemarks : null;
    });
    if (_typeError != null || _amountError != null || _remarksError != null) return;
    ref.read(tripActionsProvider).addExpense(trip,
        type: _type!,
        amount: _value!,
        mode: _mode,
        billNo: _billNo.text,
        remarks: _remarks.text,
        photoId: _photoId,
        label: l.labelExpense(l.expenseType(_type), fmtRupees(_value!).substring(1), TripActions.tripName(trip)));
    ref.sendSoon();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.expenseSaved)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.expenseTitle)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        SectionTitle(l.expenseFor),
        ChoiceWrap<TripExpenseType>(
          keyPrefix: 'expense',
          values: TripExpenseType.values,
          selected: _type,
          label: l.expenseType,
          onSelected: (t) => setState(() {
            _type = t;
            _typeError = null;
          }),
        ),
        FieldError(_typeError),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('expense-amount'),
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(9)],
          style: AppFonts.body(size: 24, weight: FontWeight.w800),
          decoration: InputDecoration(labelText: l.amountLabel, errorText: _amountError, prefixIcon: const Icon(Icons.currency_rupee)),
          onChanged: (_) => _amountError == null ? null : setState(() => _amountError = null),
        ),
        SectionTitle(l.paidBy),
        ChoiceWrap<TripExpensePaymentMode>(
          keyPrefix: 'pay',
          values: TripExpensePaymentMode.values,
          selected: _mode,
          label: l.payMode,
          onSelected: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('expense-bill-no'),
          controller: _billNo,
          maxLength: 40,
          decoration: InputDecoration(labelText: l.billNo, counterText: ''),
        ),
        const SizedBox(height: 8),
        PhotoField(
          buttonKey: const ValueKey('expense-photo'),
          kind: 'bill',
          label: l.billPhoto,
          photoId: _photoId,
          onChanged: (id) => setState(() => _photoId = id),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('expense-remarks'),
          controller: _remarks,
          maxLength: 300,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: l.remarksLabel, errorText: _remarksError, counterText: ''),
        ),
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('save-expense'), label: l.saveExpense, onPressed: _save),
      ]),
    );
  }
}
