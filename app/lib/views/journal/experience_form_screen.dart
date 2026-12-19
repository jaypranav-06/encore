import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/experience.dart';
import '../../models/plan.dart';
import '../../viewmodels/experience_view_model.dart';
import '../../viewmodels/plan_view_model.dart';
import '../../widgets/mood_picker.dart';
import '../../widgets/common.dart';

/// Create / edit form for an experience.
/// When opened with [fromPlan], it pre-fills from the plan and, on save,
/// removes that plan ("mark as attended").
class ExperienceFormScreen extends StatefulWidget {
  const ExperienceFormScreen({super.key, this.existing, this.fromPlan});
  final Experience? existing;
  final Plan? fromPlan;

  @override
  State<ExperienceFormScreen> createState() => _ExperienceFormScreenState();
}

class _ExperienceFormScreenState extends State<ExperienceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _venue;
  late final TextEditingController _spend;
  late final TextEditingController _companions;
  late final TextEditingController _notes;
  late EventCategory _category;
  late DateTime _date;
  late int _rating;
  late Mood _mood;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final p = widget.fromPlan;
    _title = TextEditingController(text: e?.title ?? p?.title ?? '');
    _venue = TextEditingController(text: e?.venue ?? p?.venue ?? '');
    final spend = e?.spend ?? p?.budget ?? 0;
    _spend = TextEditingController(text: spend > 0 ? spend.toStringAsFixed(0) : '');
    _companions = TextEditingController(text: e?.companions ?? '');
    _notes = TextEditingController(text: e?.notes ?? p?.notes ?? '');
    _category = e?.category ?? p?.category ?? EventCategory.concert;
    _date = (e?.date ?? p?.eventDate ?? DateTime.now()).toLocal();
    _rating = e?.rating ?? 0;
    _mood = e?.mood ?? Mood.happy;
  }

  @override
  void dispose() {
    for (final c in [_title, _venue, _spend, _companions, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'When did you go?',
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    setState(() => _date = DateTime(d.year, d.month, d.day, t?.hour ?? _date.hour, t?.minute ?? _date.minute));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final vm = context.read<ExperienceViewModel>();
    final spend = double.tryParse(_spend.text.replaceAll(',', '').trim()) ?? 0;

    if (_isEdit) {
      await vm.edit(widget.existing!.copyWith(
        title: _title.text.trim(),
        category: _category,
        venue: _venue.text.trim(),
        date: _date,
        rating: _rating,
        mood: _mood,
        spend: spend,
        companions: _companions.text.trim(),
        notes: _notes.text.trim(),
      ));
    } else {
      await vm.add(
        title: _title.text,
        category: _category,
        venue: _venue.text,
        date: _date,
        rating: _rating,
        mood: _mood,
        spend: spend,
        companions: _companions.text,
        notes: _notes.text,
      );
      if (widget.fromPlan != null && mounted) {
        await context.read<PlanViewModel>().remove(widget.fromPlan!.id);
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Changes saved' : 'Added to your journal')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit experience' : (widget.fromPlan != null ? 'How was it?' : 'Log experience')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            Text('Your rating', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            RatingField(
              key: const Key('form_rating'),
              initialValue: _rating,
              onChanged: (v) => _rating = v,
            ),
            const SizedBox(height: 16),
            Text('Mood afterwards', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            MoodPicker(value: _mood, onChanged: (m) => setState(() => _mood = m)),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('form_title'),
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What was it?', hintText: 'e.g. Wasthi Live in Concert'),
              validator: (v) => Validators.requiredText(v, field: 'Title'),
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
              key: const Key('form_venue'),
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
                decoration: const InputDecoration(labelText: 'Date & time', prefixIcon: Icon(Icons.calendar_month_outlined)),
                child: Text('${Fmt.day(_date)} · ${Fmt.time(_date)}'),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('form_spend'),
              controller: _spend,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Total spent (Rs.)', prefixIcon: Icon(Icons.payments_outlined)),
              validator: Validators.amount,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _companions,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Went with (optional)', prefixIcon: Icon(Icons.group_outlined)),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notes,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Notes & highlights (optional)', alignLabelWithHint: true),
              validator: Validators.notes,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            key: const Key('form_save'),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(_isEdit ? 'Save changes' : 'Save to journal'),
          ),
        ),
      ),
    );
  }
}
