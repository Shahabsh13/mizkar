import 'package:flutter/material.dart';

import '../../../core/dates.dart';

/// شیت سبک داخلی: جدول کوچک با جمع و میانگین.
///
/// برای بودجه‌بندی و لیست قیمت کافی است و به موتور فرمول کامل نیاز ندارد؛
/// محاسبات روی ستون انتخاب‌شده انجام می‌شود.
class SheetEditor extends StatefulWidget {
  const SheetEditor({
    super.key,
    required this.data,
    required this.onChanged,
    this.readOnly = false,
  });

  final Map<String, dynamic> data;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final bool readOnly;

  @override
  State<SheetEditor> createState() => _SheetEditorState();
}

class _SheetEditorState extends State<SheetEditor> {
  late List<List<String>> _rows;
  int _selectedColumn = 0;

  @override
  void initState() {
    super.initState();
    _rows = _readRows(widget.data);
    _selectedColumn = (widget.data['selectedColumn'] as int?) ?? 0;
    if (_rows.isEmpty) {
      _rows = [
        ['', '', ''],
        ['', '', ''],
        ['', '', ''],
      ];
    }
  }

  List<List<String>> _readRows(Map<String, dynamic> data) {
    final raw = data['rows'];
    if (raw is! List) return <List<String>>[];
    return raw
        .map(
          (row) => row is List
              ? row.map((cell) => '${cell ?? ''}').toList()
              : <String>[],
        )
        .toList();
  }

  void _commit() {
    widget.onChanged({
      ...widget.data,
      'rows': _rows,
      'selectedColumn': _selectedColumn,
    });
  }

  void _setCell(int row, int column, String value) {
    if (row >= _rows.length) return;
    while (_rows[row].length <= column) {
      _rows[row].add('');
    }
    _rows[row][column] = value;
    _commit();
  }

  void _addRow() {
    final columns = _rows.isEmpty ? 3 : _rows.first.length;
    setState(() => _rows.add(List.filled(columns, '')));
    _commit();
  }

  void _addColumn() {
    setState(() {
      for (final row in _rows) {
        row.add('');
      }
      _selectedColumn = (_rows.isEmpty ? 0 : _rows.first.length - 1);
    });
    _commit();
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() => _rows.removeAt(index));
    _commit();
  }

  double? get _columnSum {
    var sum = 0.0;
    var found = false;
    for (final row in _rows) {
      if (_selectedColumn >= row.length) continue;
      final value = _parse(row[_selectedColumn]);
      if (value != null) {
        sum += value;
        found = true;
      }
    }
    return found ? sum : null;
  }

  int get _columnCount {
    var max = 0;
    for (final row in _rows) {
      if (row.length > max) max = row.length;
    }
    return max;
  }

  double? _parse(String text) {
    final normalized = DualDate.persianDigits(text)
        .replaceAll(',', '')
        .replaceAll('٫', '.')
        .trim();
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  String _formatNumber(double value) {
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return DualDate.persianDigits(text);
  }

  @override
  Widget build(BuildContext context) {
    final sum = _columnSum;
    final numbers = _rows
        .where((row) => _selectedColumn < row.length)
        .map((row) => _parse(row[_selectedColumn]))
        .whereType<double>()
        .toList();
    final average = numbers.isEmpty
        ? null
        : numbers.reduce((a, b) => a + b) / numbers.length;
    final minimum = numbers.isEmpty
        ? null
        : numbers.reduce((a, b) => a < b ? a : b);
    final maximum = numbers.isEmpty
        ? null
        : numbers.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEBE5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              children: [
                for (var r = 0; r < _rows.length; r++)
                  Row(
                    children: [
                      for (var c = 0; c < _columnCount; c++)
                        _cell(r, c),
                      if (!widget.readOnly)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          iconSize: 16,
                          onPressed: () => _removeRow(r),
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 14,
                  runSpacing: 2,
                  children: [
                    Text(
                      sum == null ? 'جمع: —' : 'جمع: ${_formatNumber(sum)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      average == null
                          ? 'میانگین: —'
                          : 'میانگین: ${_formatNumber(average)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      minimum == null
                          ? 'کمینه: —'
                          : 'کمینه: ${_formatNumber(minimum)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      maximum == null
                          ? 'بیشینه: —'
                          : 'بیشینه: ${_formatNumber(maximum)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (!widget.readOnly) ...[
                TextButton(
                  onPressed: _addRow,
                  child: const Text('+ ردیف'),
                ),
                TextButton(
                  onPressed: _addColumn,
                  child: const Text('+ ستون'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _cell(int row, int column) {
    final value = column < _rows[row].length ? _rows[row][column] : '';
    final selected = column == _selectedColumn;

    return GestureDetector(
      onTap: () => setState(() => _selectedColumn = column),
      child: Container(
        width: 108,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5)
              : const Color(0xFFFBFAF7),
          borderRadius: BorderRadius.circular(8),
        ),
        child: TextFormField(
          key: ValueKey('sheet-$row-$column'),
          initialValue: value,
          readOnly: widget.readOnly,
          onChanged: (text) => _setCell(row, column, text),
          keyboardType: TextInputType.text,
          style: const TextStyle(fontSize: 12.5),
          decoration: const InputDecoration(
            isDense: true,
            filled: false,
            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ),
    );
  }
}
