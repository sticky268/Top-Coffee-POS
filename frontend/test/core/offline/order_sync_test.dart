import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:top_coffee_pos/core/network/api_client.dart';
import 'package:top_coffee_pos/core/network/api_exceptions.dart';
import 'package:top_coffee_pos/core/offline/order_outbox.dart';
import 'package:top_coffee_pos/core/offline/order_sync.dart';

import '../../support/memory_local_store.dart';

class MockApi extends Mock implements ApiClient {}

Response<dynamic> accepted(int id) =>
    Response(requestOptions: RequestOptions(path: '/orders'), data: {
      'data': {
        'id': id,
        'total': 3.5,
        'payment': {'method': 'cash'}
      }
    });

void main() {
  late OrderOutbox outbox;
  late MockApi api;
  OrderScope? scope;
  late OrderSync sync;
  setUp(() {
    var sequence = 0;
    outbox = OrderOutbox(MemoryLocalStore(), newUuid: () => '${sequence++}');
    api = MockApi();
    scope = (userId: 1, branchId: 2);
    sync = OrderSync(outbox, api, () => scope);
  });
  tearDown(() => outbox.close());
  Future<PendingOrder> prepare(int quantity) =>
      outbox.prepare(userId: 1, branchId: 2, endpoint: '/orders', payload: {
        'items': [
          {'quantity': quantity}
        ],
        'branch_id': 2
      });

  test('automatic retries back off while manual sync remains available', () async {
    await prepare(1);
    when(() => api.request<Response<dynamic>>(any())).thenThrow(const NetworkException());
    await sync.sync(force: false);
    await sync.sync(force: false);
    verify(() => api.request<Response<dynamic>>(any())).called(1);
    await sync.sync();
    verify(() => api.request<Response<dynamic>>(any())).called(1);
    expect((await outbox.list(1, 2)).single.status, 'pending');
  });

  test('reconnect acknowledges a saved order, concurrent syncs send only once',
      () async {
    await prepare(1);
    when(() => api.request<Response<dynamic>>(any()))
        .thenAnswer((_) async => accepted(42));
    await Future.wait([sync.sync(), sync.sync()]);
    final records = await outbox.list(1, 2);
    expect(records.single.status, 'synced');
    expect(records.single.orderId, 42);
    await sync.sync();
    verify(() => api.request<Response<dynamic>>(any())).called(1);
  });

  test('network failure stops the batch and preserves both requests', () async {
    await prepare(1);
    await prepare(2);
    when(() => api.request<Response<dynamic>>(any()))
        .thenThrow(const NetworkException());
    await sync.sync();
    expect((await outbox.list(1, 2)).map((order) => order.status),
        ['pending', 'pending']);
    verify(() => api.request<Response<dynamic>>(any())).called(1);
  });

  for (final failure in [
    DioExceptionType.connectionError,
    DioExceptionType.receiveTimeout,
  ]) {
    test('restart after $failure replays the original sale then drains the queue',
        () async {
      final first = await outbox.prepare(
        userId: 1,
        branchId: 2,
        endpoint: '/orders',
        payload: {
          'branch_id': 2,
          'items': [
            {'product_id': 7, 'quantity': 1}
          ],
          'discount_total': 0.5,
          'payment': {'method': 'cash', 'tendered': 5},
        },
      );
      final second = await prepare(2);
      final client = ApiClient();
      addTearDown(() => client.dio.close());
      final requests = <RequestOptions>[];
      final receipts = <String, int>{};
      client.dio.interceptors
        ..clear()
        ..add(InterceptorsWrapper(onRequest: (options, handler) {
          requests.add(options);
          final uuid = options.data['uuid'] as String;
          // A receive timeout loses the reply after the server commits.
          if (requests.length > 1 || failure == DioExceptionType.receiveTimeout) {
            receipts.putIfAbsent(uuid, () => 42 + receipts.length);
          }
          if (requests.length == 1) {
            handler.reject(DioException(requestOptions: options, type: failure));
          } else {
            handler.resolve(accepted(receipts[uuid]!));
          }
        }));

      final worker = OrderSync(outbox, client, () => scope);
      await worker.sync(force: false);
      await worker.sync(force: false);
      expect(requests, hasLength(1));
      expect((await outbox.list(1, 2)).map((o) => o.status),
          ['pending', 'pending']);

      await outbox.close();
      outbox = OrderOutbox(outbox.store);
      final restarted = OrderSync(outbox, client, () => scope);
      await Future.wait([restarted.sync(force: false), restarted.sync()]);
      await restarted.sync();
      expect(requests.map((r) => r.path), everyElement('/orders'));
      expect(requests.map((r) => r.method), everyElement('POST'));
      expect(requests.map((r) => r.data),
          [first.payload, first.payload, second.payload]);
      final saved = await outbox.list(1, 2);
      expect(saved.map((o) => o.status), ['synced', 'synced']);
      expect(saved.map((o) => o.orderId), [42, 43]);
      expect(receipts, {first.uuid: 42, second.uuid: 43});
    });
  }

  test('business rejection remains for review and does not block another sale',
      () async {
    await prepare(1);
    await prepare(2);
    var sends = 0;
    when(() => api.request<Response<dynamic>>(any())).thenAnswer((_) async {
      if (sends++ == 0) throw const ValidationException({}, 'Not enough stock');
      return accepted(43);
    });
    await sync.sync();
    final records = await outbox.list(1, 2);
    expect(records.map((order) => order.status), ['review', 'synced']);
    await sync.sync();
    expect(sends, 2);
  });

  test('stock shortage waits for explicit retry and preserves the sale ID',
      () async {
    final original = await prepare(2);
    const message = 'Insufficient stock for Milk. '
        'Check the recipe or replenish stock before retrying.';
    final options = RequestOptions(path: '/orders');
    final rejection = ApiExceptionMapper.fromDioException(DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: options,
        statusCode: 422,
        data: {'success': false, 'message': message},
      ),
    ));
    var attempts = 0;
    when(() => api.request<Response<dynamic>>(any())).thenAnswer((_) async {
      if (++attempts == 1) throw rejection;
      return accepted(44);
    });
    await sync.sync();
    await sync.sync(force: false);
    await sync.sync();
    final blocked = (await outbox.list(1, 2)).single;
    expect(blocked.status, 'review');
    expect(blocked.error, message);
    expect(attempts, 1);
    await outbox.retry(blocked);
    await sync.sync();
    final confirmed = (await outbox.list(1, 2)).single;
    expect(confirmed.uuid, original.uuid);
    expect(confirmed.payload, original.payload);
    expect(confirmed.orderId, 44);
    expect(confirmed.status, 'synced');
    expect(attempts, 2);
  });

  test('logout or branch change stops processing the previous scope', () async {
    await prepare(1);
    await prepare(2);
    final response = Completer<Response<dynamic>>();
    when(() => api.request<Response<dynamic>>(any()))
        .thenAnswer((_) => response.future);
    final running = sync.sync();
    await Future<void>.delayed(Duration.zero);
    scope = (userId: 2, branchId: 3);
    response.complete(accepted(42));
    await running;
    expect((await outbox.list(1, 2)).map((order) => order.status),
        ['synced', 'pending']);
    await sync.sync();
    verify(() => api.request<Response<dynamic>>(any())).called(1);
    scope = null;
    await sync.sync();
    verifyNoMoreInteractions(api);
  });
}
