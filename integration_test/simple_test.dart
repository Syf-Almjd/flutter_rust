import 'package:flutter_rust/main.dart';
import 'package:flutter_rust/src/rust/api/db.dart';
import 'package:flutter_rust/src/rust/frb_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => RustLib.init());

  testWidgets('queries DuckDB through the Rust bridge', (tester) async {
    await initDatabase(dbPath: '');
    await runQuery(query: 'CREATE TABLE t AS SELECT 42 AS answer');
    final result = await runQuery(query: 'SELECT * FROM t');
    expect(result.columns, ['answer']);
    expect(result.rows, [
      ['42'],
    ]);
  });

  testWidgets('app opens its database', (tester) async {
    await tester.pumpWidget(const DuckDbApp());
    await tester.pumpAndSettle();
    expect(find.text('Database ready'), findsOneWidget);
  });
}
