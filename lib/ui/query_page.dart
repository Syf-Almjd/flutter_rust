import 'package:flutter/material.dart';

import '../src/rust/api/db.dart';

/// SQL editor with a result table.
class QueryPage extends StatefulWidget {
  const QueryPage({super.key, required this.tables});

  final List<TableInfo> tables;

  @override
  State<QueryPage> createState() => _QueryPageState();
}

class _QueryPageState extends State<QueryPage> {
  late final _sql = TextEditingController(
    text: widget.tables.isEmpty
        ? 'SELECT 42 AS answer;'
        : 'SELECT * FROM "${widget.tables.first.name}" LIMIT 100;',
  );
  QueryResult? _result;
  String? _error;
  bool _busy = false;

  Future<void> _execute() async {
    setState(() => _busy = true);
    try {
      _result = await runQuery(query: _sql.text);
      _error = null;
    } catch (e) {
      _result = null;
      _error = '$e';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  void dispose() {
    _sql.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('SQL')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _sql,
              maxLines: 5,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _execute,
              child: const Text('Execute'),
            ),
            const SizedBox(height: 12),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (result != null) ...[
              Text(
                '${result.rowCount} rows in '
                '${result.executionTimeMs.toStringAsFixed(2)} ms',
              ),
              if (result.columns.isNotEmpty)
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        columns: [
                          for (final name in result.columns)
                            DataColumn(label: Text(name)),
                        ],
                        rows: [
                          for (final row in result.rows)
                            DataRow(
                              cells: [
                                for (final cell in row) DataCell(Text(cell)),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
