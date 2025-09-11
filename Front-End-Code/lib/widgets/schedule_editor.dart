
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ScheduleEditor extends StatefulWidget {
  final Map<String, dynamic>? initial;
  final ValueChanged<Map<String, dynamic>> onChanged;

  const ScheduleEditor({super.key, this.initial, required this.onChanged});

  @override
  State<ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends State<ScheduleEditor> {
  String _type = 'daily';
  DateTime _monthlyVisible = DateTime.now();

  // Once
  final _runAtCtrl = TextEditingController();

  // Daily/Weekly/Monthly
  final _atCtrl = TextEditingController(text: '09:00');

  // Weekly (multi-select)
  final List<String> _weekdayCodes = const ['MON','TUE','WED','THU','FRI','SAT','SUN'];
  final List<bool> _weekdaySelected = List<bool>.filled(7, false);

  // Monthly
  final _dayCtrl = TextEditingController(text: '1');

  // Cron
  final _cronCtrl = TextEditingController(text: '*/5 * * * *');

  // Interval
  final _weeksCtrl = TextEditingController(text: '0');
  final _daysCtrl = TextEditingController(text: '0');
  final _hoursCtrl = TextEditingController(text: '0');
  final _minutesCtrl = TextEditingController(text: '5');
  final _secondsCtrl = TextEditingController(text: '0');
  final _startAtCtrl = TextEditingController();

  final DateFormat _dateIso = DateFormat("yyyy-MM-dd'T'HH:mm:ss");

  @override
  void initState() {
    super.initState();
    if (widget.initial != null && widget.initial!.isNotEmpty) {
      final t = widget.initial!['type']?.toString() ?? 'daily';
      _type = t;

      _runAtCtrl.text = widget.initial!['run_at']?.toString() ?? '';

      _atCtrl.text = widget.initial!['at']?.toString() ?? _atCtrl.text;

      // weekly: accept 'dow' as single or comma list, or 'dows' as array
      final initialDow = widget.initial!['dow'];
      final initialDows = widget.initial!['dows'];
      List<String> selected = [];
      if (initialDows is List) {
        selected = initialDows.map((e) => e.toString().toUpperCase()).toList();
      } else if (initialDow is String && initialDow.trim().isNotEmpty) {
        selected = initialDow.split(RegExp(r'[\s,]+')).map((e)=>e.toUpperCase()).toList();
      }
      for (int i = 0; i < _weekdayCodes.length; i++) {
        _weekdaySelected[i] = selected.contains(_weekdayCodes[i]);
      }

      _dayCtrl.text = widget.initial!['day']?.toString() ?? _dayCtrl.text;
      _cronCtrl.text = widget.initial!['cron']?.toString() ?? _cronCtrl.text;
      _weeksCtrl.text = widget.initial!['weeks']?.toString() ?? _weeksCtrl.text;
      _daysCtrl.text = widget.initial!['days']?.toString() ?? _daysCtrl.text;
      _hoursCtrl.text = widget.initial!['hours']?.toString() ?? _hoursCtrl.text;
      _minutesCtrl.text = widget.initial!['minutes']?.toString() ?? _minutesCtrl.text;
      _secondsCtrl.text = widget.initial!['seconds']?.toString() ?? _secondsCtrl.text;
      _startAtCtrl.text = widget.initial!['start_at']?.toString() ?? '';
    }
    final parsedDay = int.tryParse(_dayCtrl.text);
    if (parsedDay != null && parsedDay >= 1 && parsedDay <= 31) {
      _monthlyVisible = DateTime(DateTime.now().year, DateTime.now().month, parsedDay);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _emit());
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _pickOnlyTime(TextEditingController target) async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: now);
    if (picked != null) {
      target.text = _formatTimeOfDay(picked);
      _emit();
    }
  }

  Future<void> _pickDateTime(TextEditingController target) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(now));
    if (time == null) return;
    final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    target.text = _dateIso.format(dt); // local ISO without 'Z'
    _emit();
  }

  Map<String, dynamic> _build() {
    switch (_type) {
      case 'once':
        return {'type': 'once', 'run_at': _runAtCtrl.text.trim()};
      case 'interval':
        return {
          'type': 'interval',
          'weeks': int.tryParse(_weeksCtrl.text) ?? 0,
          'days': int.tryParse(_daysCtrl.text) ?? 0,
          'hours': int.tryParse(_hoursCtrl.text) ?? 0,
          'minutes': int.tryParse(_minutesCtrl.text) ?? 0,
          'seconds': int.tryParse(_secondsCtrl.text) ?? 0,
          if (_startAtCtrl.text.trim().isNotEmpty) 'start_at': _startAtCtrl.text.trim(),
        };
      case 'cron':
        return {'type': 'cron', 'cron': _cronCtrl.text.trim()};
      case 'weekly':
        final dows = <String>[];
        for (int i = 0; i < _weekdayCodes.length; i++) {
          if (_weekdaySelected[i]) dows.add(_weekdayCodes[i]);
        }
        return {
          'type': 'weekly',
          // keep backward compatibility via 'dow' as comma-separated string
          'dow': dows.join(','),
          // also include array for newer backends
          'dows': dows,
          'at': _atCtrl.text.trim(),
        };
      case 'monthly':
        return {'type': 'monthly', 'day': int.tryParse(_dayCtrl.text) ?? 1, 'at': _atCtrl.text.trim()};
      case 'daily':
      default:
        return {'type': 'daily', 'at': _atCtrl.text.trim()};
    }
  }

  void _emit() => widget.onChanged(_build());

  @override
  Widget build(BuildContext context) {
    final items = const <ButtonSegment<String>>[
      ButtonSegment(value: 'once', label: Text('Once'), icon: Icon(Icons.flash_on_outlined)),
      ButtonSegment(value: 'interval', label: Text('Interval'), icon: Icon(Icons.repeat_outlined)),
      ButtonSegment(value: 'cron', label: Text('Cron'), icon: Icon(Icons.timer_outlined)),
      ButtonSegment(value: 'daily', label: Text('Daily'), icon: Icon(Icons.today_outlined)),
      ButtonSegment(value: 'weekly', label: Text('Weekly'), icon: Icon(Icons.date_range_outlined)),
      ButtonSegment(value: 'monthly', label: Text('Monthly'), icon: Icon(Icons.calendar_month_outlined)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<String>(
          segments: items,
          selected: {_type},
          showSelectedIcon: false,
          onSelectionChanged: (s) {
            setState(() => _type = s.first);
            _emit();
          },
        ),
        const SizedBox(height: 16),

        if (_type == 'once')
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _runAtCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Run at (ISO 8601)',
                    prefixIcon: Icon(Icons.event_available_outlined),
                    helperText: 'Pick date & time (stored as local ISO)',
                  ),
                  readOnly: true,
                  onTap: () => _pickDateTime(_runAtCtrl),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _pickDateTime(_runAtCtrl),
                icon: const Icon(Icons.calendar_month_outlined),
                tooltip: 'Pick date & time',
              ),
            ],
          ),

        if (_type == 'interval') ...[
          Wrap(spacing: 12, runSpacing: 12, children: [
            SizedBox(width: 120, child: TextFormField(controller: _weeksCtrl, decoration: const InputDecoration(labelText: 'Weeks', prefixIcon: Icon(Icons.filter_1)), keyboardType: TextInputType.number, onChanged: (_) => _emit())),
            SizedBox(width: 120, child: TextFormField(controller: _daysCtrl, decoration: const InputDecoration(labelText: 'Days', prefixIcon: Icon(Icons.filter_2)), keyboardType: TextInputType.number, onChanged: (_) => _emit())),
            SizedBox(width: 120, child: TextFormField(controller: _hoursCtrl, decoration: const InputDecoration(labelText: 'Hours', prefixIcon: Icon(Icons.filter_3)), keyboardType: TextInputType.number, onChanged: (_) => _emit())),
            SizedBox(width: 140, child: TextFormField(controller: _minutesCtrl, decoration: const InputDecoration(labelText: 'Minutes', prefixIcon: Icon(Icons.filter_4)), keyboardType: TextInputType.number, onChanged: (_) => _emit())),
            SizedBox(width: 140, child: TextFormField(controller: _secondsCtrl, decoration: const InputDecoration(labelText: 'Seconds', prefixIcon: Icon(Icons.filter_5)), keyboardType: TextInputType.number, onChanged: (_) => _emit())),
          ]),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _startAtCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Start at (optional, ISO 8601)',
                    prefixIcon: Icon(Icons.play_circle_outline),
                  ),
                  readOnly: true,
                  onTap: () => _pickDateTime(_startAtCtrl),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _pickDateTime(_startAtCtrl),
                icon: const Icon(Icons.calendar_month_outlined),
                tooltip: 'Pick start date & time',
              ),
            ],
          ),
        ],

        if (_type == 'cron')
          TextFormField(
            controller: _cronCtrl,
            decoration: const InputDecoration(
              labelText: 'Cron (5 fields)',
              prefixIcon: Icon(Icons.code_outlined),
              helperText: 'Example: */5 * * * *',
            ),
            onChanged: (_) => _emit(),
          ),

        if (_type == 'daily' || _type == 'weekly' || _type == 'monthly') ...[
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _atCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'At (time)',
                    prefixIcon: Icon(Icons.access_time_outlined),
                    helperText: 'Use time picker (HH:mm)',
                  ),
                  onTap: () => _pickOnlyTime(_atCtrl),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _pickOnlyTime(_atCtrl),
                icon: const Icon(Icons.schedule),
                tooltip: 'Pick time',
              ),
            ],
          ),
        ],

        if (_type == 'weekly') ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(_weekdayCodes.length, (i) {
              final code = _weekdayCodes[i];
              final labelMap = {
                'MON':'Mon',
                'TUE':'Tue',
                'WED':'Wed',
                'THU':'Thu',
                'FRI':'Fri',
                'SAT':'Sat',
                'SUN':'Sun',
              };
              return FilterChip(
                selected: _weekdaySelected[i],
                label: Text(labelMap[code] ?? code),
                onSelected: (sel) {
                  setState(() => _weekdaySelected[i] = sel);
                  _emit();
                },
              );
            }),
          ),
        ],

        if (_type == 'monthly') ...[
          const SizedBox(height: 8),
          Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined),
                      const SizedBox(width: 8),
                      Text(
                        'Pick day of month',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      // Show currently selected day
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Theme.of(context).colorScheme.surfaceVariant,
                        ),
                        child: Text('Selected: ${_dayCtrl.text.isEmpty ? '-' : _dayCtrl.text}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // CalendarDatePicker lets the user tap a date; we save only the day number.
                  CalendarDatePicker(
                    initialDate: _monthlyVisible,
                    firstDate: DateTime(2000, 1, 1),
                    lastDate: DateTime(2100, 12, 31),
                    currentDate: DateTime.now(),
                    onDateChanged: (picked) {
                      // Keep track of month shown (purely visual)
                      setState(() => _monthlyVisible = DateTime(picked.year, picked.month, picked.day));
                      // Save only the day-of-month for the schedule JSON
                      _dayCtrl.text = picked.day.toString();
                      _emit();
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tip: Only the day number is stored (1–31). The time is taken from "At (time)".',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],

      ],
    );
  }
}
