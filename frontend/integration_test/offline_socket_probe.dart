import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:top_coffee_pos/core/network/api_client.dart';
import 'package:top_coffee_pos/core/offline/local_store.dart';
import 'package:top_coffee_pos/core/offline/order_outbox.dart';
import 'package:top_coffee_pos/core/offline/order_sync.dart';
import 'package:top_coffee_pos/core/storage/app_database.dart';

void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

// Launch three times in a fresh, dedicated debug package.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Center(
      child: Text('Offline recovery test', textDirection: TextDirection.ltr)));
  final dir = await getApplicationDocumentsDirectory();
  final report = File('${dir.path}/result.txt');
  try {
    final db = AppDatabase();
    final queue = OrderOutbox(SqliteLocalStore(db));
    final client = ApiClient();
    final sync = OrderSync(queue, client, () => (userId: 1, branchId: 2));
    final witness = File('${dir.path}/requests.json');
    final receipt = File('${dir.path}/receipts.json');
    final phase = await receipt.exists()
        ? 3
        : await witness.exists()
            ? 2
            : 1;
    if (phase == 1) {
      check((await queue.list(1, 2)).isEmpty, 'Expected empty queue');
      for (final id in [7, 8]) {
        await queue
            .prepare(userId: 1, branchId: 2, endpoint: '/orders', payload: {
          'branch_id': 2,
          'items': [
            {'product_id': id, 'quantity': 1}
          ],
          'discount_total': 0.5,
          'payment': {'method': 'cash', 'tendered': 5},
        });
      }
      await witness.writeAsString(
          jsonEncode((await queue.list(1, 2)).map((o) => o.payload).toList()));
    }
    final original = await witness.readAsString();
    final before = await queue.list(1, 2);
    check(
        before.length == 2 &&
            before.every((o) => o.status == 'pending') &&
            jsonEncode(before.map((o) => o.payload).toList()) == original,
        'Pending sales changed');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    client.dio.options.baseUrl = 'http://127.0.0.1:${server.port}';
    final ledger = phase == 3
        ? Map<String, int>.from(jsonDecode(await receipt.readAsString()))
        : <String, int>{};
    final sent = <String>[];
    if (phase == 1) {
      await server.close(force: true);
    } else {
      server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        sent.add(body);
        final uuid = jsonDecode(body)['uuid'] as String;
        final id = ledger.putIfAbsent(uuid, () => 42 + ledger.length);
        await receipt.writeAsString(jsonEncode(ledger), flush: true);
        if (phase == 2) {
          (await request.response.detachSocket(writeHeaders: false)).destroy();
          return;
        }
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({
          'data': {
            'id': id,
            'total': 3.5,
            'payment': {'method': 'cash'}
          }
        }));
        await request.response.close();
      });
    }
    await Future.wait([sync.sync(force: false), sync.sync()]);
    await sync.sync(force: false);
    final after = await queue.list(1, 2);
    check(sent.length == phase - 1, 'Unexpected attempts: ${sent.length}');
    for (var i = 0; i < sent.length; i++) {
      check(sent[i] == jsonEncode(before[i].payload), 'Changed request');
    }
    if (phase < 3) {
      check(after.every((o) => o.status == 'pending'),
          'Unexpected status: ${after.first.status} ${after.first.error}');
    } else {
      check(
          ledger.length == 2 &&
              after.every((o) => o.status == 'synced') &&
              after.first.orderId == 42 &&
              after.last.orderId == 43,
          'Bad replay');
    }
    if (phase != 1) await server.close(force: true);
    client.dio.close();
    await queue.close();
    await db.close();
    await report.writeAsString('PASS $phase receipts=${ledger.length} '
        'statuses=${after.map((o) => o.status).join(",")}');
  } catch (error, stack) {
    await report.writeAsString('FAIL $error $stack');
  }
}
