import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/plan.dart';
import '../../viewmodels/plan_view_model.dart';

class PlanFormScreen extends StatefulWidget {
  const PlanFormScreen({super.key, this.existing});
  final Plan? existing;

  @override
  State<PlanFormScreen> createState() => _PlanFormScreenState();
}

class _PlanFormScreenState extends State<PlanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _venue;
  late final TextEditingController _budget;
  late final TextEditingController _notes;
  late EventCategory _category;
  late TicketStatus _status;
  late DateTime _date;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _title = TextEditingController(text: p?.title ?? '');
    _venue = TextEditingController(text: p?.venue ?? '');
    _budget = TextEditingController(text: (p?.budget ?? 0) > 0 ? p!.budget.toStringAsFixed(0) : '');
    _notes = TextEditingController(text: p?.notes ?? '');
    _category = p?.category ?? EventCategory.concert;
    _status = p?.ticketStatus ?? TicketStatus.wishlist;
    final now = DateTime.now();
    _date = p?.eventDate.toLocal() ?? DateTime(now.year, now.month, now.day + 7, 19);
  }

  @override
  void dispose() {
    for (final c in [_title, _venue, _budget, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: _isEdit ? DateTime(2000) : DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
      helpText: 'When is it?',
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    setState(() => _date = DateTime(d.year, d.month, d.day, t?.hour ?? _date.hour, t?.minute ?? _date.minute));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isEdit && _date.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a future date - use the Journal for past events')),
      );
      return;
    }
    setState(() => _saving = true);
    final vm = context.read<PlanViewModel>();
    final budget = double.tryParse(_budget.text.replaceAll(',', '').trim()) ?? 0;
    if (_isEdit) {
      await vm.edit(widget.existing!.copyWith(
        title: _title.text.trim(),
        category: _category,
        venue: _venue.text.trim(),
        eventDate: _date,
        budget: budget,
        ticketStatus: _status,
        notes: _notes.text.trim(),
      ));
    } else {
      await vm.add(
        title: _title.text,
        category: _category,
        venue: _venue.text,
        eventDate: _date,
        budget: budget,
        ticketStatus: _status,
        notes: _notes.text,
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isEdit ? 'Plan updated' : 'Added to your plans')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit plan' : 'Plan an event')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            SegmentedButton<TicketStatus>(
              segments: [
                for (final s in TicketStatus.values) ButtonSegment(value: s, label: Text(s.label), icon: Icon(s.icon)),
              ],
              selected: {_status},
              onSelectionChanged: (s) => setState(() => _status = s.first),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Event', hintText: 'e.g. Colombo Jazz Festival'),
              validator: (v) => Validators.requiredText(v, field: 'Event name'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<EventCategory>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in EventCategory.values)
                  DropdownMenuItem(
                    value: c,
                    child: Row(children: [Icon(c.icon, color: c.color, size: 20), const SizedBox(width: 10), Text(c.label)]),
                  ),
              ],
              onChanged: (c) => setState(() => _category = c ?? _category),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _venue,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Venue', prefixIcon: Icon(Icons.place_outlined)),
              validator: (v) => Validators.requiredText(v, field: 'Venue'),
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Date & time', prefixIcon: Icon(Icons.event_outlined)),
                child: Text('${Fmt.day(_date)} · ${Fmt.time(_date)}  (${Fmt.relativeDays(_date)})'),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _budget,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Budget (Rs.)', prefixIcon: Icon(Icons.account_balance_wallet_outlined)),
              validator: Validators.amount,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Notes (optional)', hintText: 'Ticket link, gate times, who is coming…', alignLabelWithHint: true),
              validator: Validators.notes,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(_isEdit ? 'Save changes' : 'Save plan'),
          ),
        ),
      ),
    );
  }
}
