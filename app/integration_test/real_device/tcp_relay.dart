import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:isolate';

/// 在独立 isolate 里把本机随机端口转发到真实 adbd，用来模拟断网。
/// 应用的 UI isolate 繁忙时转发不受影响，接近真实网络。
final class TcpRelay {
  TcpRelay._(this.port, this._commands, this._isolate);

  final int port;
  final SendPort _commands;
  final Isolate _isolate;

  static Future<TcpRelay> start({required int upstreamPort}) async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(_run, (ready.sendPort, upstreamPort));
    final (SendPort commands, int port) = await ready.first as (SendPort, int);
    return TcpRelay._(port, commands, isolate);
  }

  Future<Object?> _send(String command, [Object? argument]) async {
    final reply = ReceivePort();
    _commands.send((command, argument, reply.sendPort));
    final result = await reply.first;
    if (result case ('error', final String message)) throw StateError(message);
    return result;
  }

  /// 断开：关闭监听并销毁现有的全部连接，对端立即看到连接被关闭。
  Future<void> cut() => _send('cut');

  /// 在原端口重新监听。
  Future<void> restore() => _send('restore');

  /// 静默丢包：连接保持打开，但两个方向都不再送达数据，新连接同样收不到数据。
  Future<void> freeze() => _send('freeze');

  /// 结束静默丢包，滞留的数据按顺序送达。
  Future<void> thaw() => _send('thaw');

  /// 限制每个方向的速率；0 表示不限速。
  Future<void> throttle(int bytesPerSecond) =>
      _send('throttle', bytesPerSecond);

  Future<({int open, int accepted, int bytesDown})> stats() async {
    final (int open, int accepted, int bytesDown) =
        await _send('stats') as (int, int, int);
    return (open: open, accepted: accepted, bytesDown: bytesDown);
  }

  Future<void> close() async {
    await _send('close');
    _isolate.kill();
  }
}

Future<void> _run((SendPort, int) args) async {
  final (ready, upstreamPort) = args;
  final relay = _Relay(upstreamPort);
  await relay.listen();
  final commands = ReceivePort();
  ready.send((commands.sendPort, relay.port));
  await for (final message in commands) {
    final (String command, Object? argument, SendPort reply) =
        message as (String, Object?, SendPort);
    try {
      switch (command) {
        case 'cut':
          await relay.cut();
        case 'restore':
          await relay.listen();
        case 'freeze':
          relay.frozen = true;
        case 'thaw':
          relay.thaw();
        case 'throttle':
          relay.rate = argument! as int;
        case 'stats':
          reply.send((relay.pairs.length, relay.accepted, relay.bytesDown));
          continue;
        case 'close':
          await relay.cut();
          reply.send('ok');
          commands.close();
          return;
      }
      reply.send('ok');
    } catch (error) {
      reply.send(('error', '$error'));
    }
  }
}

final class _Relay {
  _Relay(this.upstreamPort);

  final int upstreamPort;
  int port = 0;
  ServerSocket? _server;
  final pairs = <_Pair>{};
  bool frozen = false;
  int rate = 0;
  int accepted = 0;
  int bytesDown = 0;

  Future<void> listen() async {
    if (_server != null) return;
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    port = server.port;
    _server = server;
    server.listen(_accept);
  }

  Future<void> _accept(Socket client) async {
    accepted++;
    final Socket upstream;
    try {
      upstream = await Socket.connect(
        InternetAddress.loopbackIPv4,
        upstreamPort,
      );
    } on SocketException {
      client.destroy();
      return;
    }
    if (_server == null) {
      client.destroy();
      upstream.destroy();
      return;
    }
    final pair = _Pair(client, upstream);
    pairs.add(pair);
    pair.up = _pipe(pair, client, upstream, pair.upBuffer, down: false);
    pair.down = _pipe(pair, upstream, client, pair.downBuffer, down: true);
  }

  StreamSubscription<List<int>> _pipe(
    _Pair pair,
    Socket from,
    Socket to,
    Queue<List<int>> held, {
    required bool down,
  }) {
    late final StreamSubscription<List<int>> subscription;
    subscription = from.listen(
      (data) {
        if (frozen) {
          held.add(data);
          return;
        }
        to.add(data);
        if (down) bytesDown += data.length;
        if (rate > 0) {
          subscription.pause(
            Future<void>.delayed(
              Duration(microseconds: data.length * 1000000 ~/ rate),
            ),
          );
        }
      },
      onError: (Object _) => _drop(pair),
      onDone: () => _drop(pair),
      cancelOnError: true,
    );
    return subscription;
  }

  void thaw() {
    frozen = false;
    for (final pair in pairs) {
      while (pair.upBuffer.isNotEmpty) {
        pair.upstream.add(pair.upBuffer.removeFirst());
      }
      while (pair.downBuffer.isNotEmpty) {
        final data = pair.downBuffer.removeFirst();
        bytesDown += data.length;
        pair.client.add(data);
      }
    }
  }

  void _drop(_Pair pair) {
    if (!pairs.remove(pair)) return;
    pair.client.destroy();
    pair.upstream.destroy();
    unawaited(pair.up?.cancel());
    unawaited(pair.down?.cancel());
  }

  Future<void> cut() async {
    final server = _server;
    _server = null;
    await server?.close();
    frozen = false;
    for (final pair in pairs.toList()) {
      _drop(pair);
    }
  }
}

final class _Pair {
  _Pair(this.client, this.upstream);
  final Socket client, upstream;
  final upBuffer = Queue<List<int>>();
  final downBuffer = Queue<List<int>>();
  StreamSubscription<List<int>>? up, down;
}
