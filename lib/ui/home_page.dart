import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../src/rust/api/db.dart';
import 'query_page.dart';

/// Opens the database, imports Parquet files and lists tables.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _tableName = TextEditingController();
  List<TableInfo> _tables = [];
  String _status = 'Opening database…';
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _run(() async {
      final dir = await getApplicationSupportDirectory();
      await initDatabase(dbPath: p.join(dir.path, 'flutter_rust.duckdb'));
      return 'Database ready';
    });
  }

  /// Runs a database action, then refreshes the table list.
  Future<void> _run(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      _status = await action();
      _tables = await getAllTables();
    } catch (e) {
      _status = '$e';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<String> _import() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['parquet'],
    );
    final path = file?.path;
    if (path == null) return 'No file selected';
    final typed = _tableName.text.trim();
    final name = typed.isEmpty ? p.basenameWithoutExtension(path) : typed;
    final rows = await importParquetFile(filePath: path, tableName: name);
    return 'Imported $rows rows into $name';
  }

  @override
  void dispose() {
    _tableName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DuckDB Flutter')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _tableName,
              decoration: const InputDecoration(
                labelText: 'Table name (defaults to the file name)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton(
                  onPressed: _busy ? null : () => _run(_import),
                  child: const Text('Import Parquet file'),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => QueryPage(tables: _tables),
                            ),
                          );
                          await _run(() async => _status);
                        },
                  child: const Text('Run SQL'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(_status),
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: ListView(
                children: [
                  for (final table in _tables)
                    ExpansionTile(
                      title: Text(table.name),
                      subtitle: Text('${table.rowCount} rows'),
                      children: [
                        for (final column in table.columns)
                          ListTile(
                            dense: true,
                            title: Text(column.name),
                            subtitle: Text(column.dataType),
                            trailing: IconButton(
                              tooltip: 'Create index',
                              icon: const Icon(Icons.bolt),
                              onPressed: () => _run(() async {
                                await createTableIndex(
                                  tableName: table.name,
                                  columnName: column.name,
                                );
                                return 'Indexed ${table.name}.${column.name}';
                              }),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
