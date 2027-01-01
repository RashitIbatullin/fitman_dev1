import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_static/shelf_static.dart';

/// Локальный просмотр собранного сайта. Только для разработки.
Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('dir', defaultsTo: 'build', help: 'Каталог собранного сайта')
    ..addOption('port', defaultsTo: '8090')
    ..addOption('host', defaultsTo: 'localhost');
  final args = parser.parse(arguments);
  final directory = p.absolute(args.option('dir')!);
  if (!Directory(directory).existsSync()) {
    stderr.writeln(
      'Каталог сборки не найден: $directory. Сначала выполните dart run bin/build.dart',
    );
    exitCode = 2;
    return;
  }
  final notFoundFile = File(p.join(directory, '404.html'));
  final staticHandler = createStaticHandler(
    directory,
    defaultDocument: 'index.html',
    listDirectories: false,
  );
  Future<Response> handler(Request request) async {
    final response = await staticHandler(request);
    if (response.statusCode != 404) return response;
    final body = notFoundFile.existsSync()
        ? await notFoundFile.readAsString()
        : 'Страница не найдена';
    return Response.notFound(
      body,
      headers: {'Content-Type': 'text/html; charset=utf-8'},
    );
  }

  final port = int.parse(args.option('port')!);
  final server = await io.serve(handler, args.option('host')!, port);
  stdout.writeln(
    'Просмотр сайта: http://${server.address.host}:${server.port}',
  );
}
