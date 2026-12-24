import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

/// Lets the real `sqflite` run on a computer: answers its messages with the
/// SQLite that is part of the system. Returns the folder with the databases.
Directory useSystemSqlite() {
  databaseFactory = databaseFactorySqflitePlugin;
  final folder = Directory.systemTemp.createTempSync('bunk_planner_test');
  // sqflite would otherwise remember the folder of the test before.
  unawaited(databaseFactory.setDatabasesPath(folder.path));
  final open = <int, _Connection>{};
  var nextId = 1;

  Object? answer(String method, Map<Object?, Object?> args) {
    final path = args['path'] as String?;
    switch (method) {
      case 'getDatabasesPath':
        return folder.path;
      case 'openDatabase':
        open[nextId] = _Connection(path!);
        return {'id': nextId++};
      case 'closeDatabase':
        open.remove(args['id'])?.close();
        return null;
      case 'databaseExists':
        return File(path!).existsSync();
      case 'deleteDatabase':
        if (File(path!).existsSync()) File(path).deleteSync();
        return null;
      case 'options':
        return null;
      case 'batch':
        for (final operation in args['operations']! as List) {
          final step = operation as Map<Object?, Object?>;
          open[args['id']]!.run(step['sql']! as String, step['arguments']);
        }
        return null;
      case 'query' || 'execute' || 'insert' || 'update':
        final connection = open[args['id']]!;
        final rows = connection.run(
          args['sql']! as String,
          args['arguments'],
          wantsRows: method == 'query',
        );
        // Like on a phone: an update answers with the number of rows.
        return method == 'update' ? connection.changes : rows;
      default:
        throw MissingPluginException(method);
    }
  }

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.tekartik.sqflite'),
        (call) async => answer(call.method, call.arguments as Map? ?? const {}),
      );
  addTearDown(() {
    for (final connection in open.values) {
      connection.close();
    }
    folder.deleteSync(recursive: true);
  });
  return folder;
}

typedef _Ptr = Pointer<Void>;

final _library = DynamicLibrary.open(
  Platform.isWindows
      ? 'winsqlite3.dll'
      : Platform.isMacOS
      ? 'libsqlite3.dylib'
      : 'libsqlite3.so.0',
);
final _malloc = _library
    .lookupFunction<_Ptr Function(Int32), _Ptr Function(int)>('sqlite3_malloc');
final _free = _library.lookupFunction<Void Function(_Ptr), void Function(_Ptr)>(
  'sqlite3_free',
);
final _open = _library
    .lookupFunction<
      Int32 Function(_Ptr, Pointer<_Ptr>),
      int Function(_Ptr, Pointer<_Ptr>)
    >('sqlite3_open');
final _close = _library
    .lookupFunction<Int32 Function(_Ptr), int Function(_Ptr)>('sqlite3_close');
final _prepare = _library
    .lookupFunction<
      Int32 Function(_Ptr, _Ptr, Int32, Pointer<_Ptr>, _Ptr),
      int Function(_Ptr, _Ptr, int, Pointer<_Ptr>, _Ptr)
    >('sqlite3_prepare_v2');
final _step = _library.lookupFunction<Int32 Function(_Ptr), int Function(_Ptr)>(
  'sqlite3_step',
);
final _finalize = _library
    .lookupFunction<Int32 Function(_Ptr), int Function(_Ptr)>(
      'sqlite3_finalize',
    );
final _error = _library
    .lookupFunction<_Ptr Function(_Ptr), _Ptr Function(_Ptr)>('sqlite3_errmsg');
final _bindInt = _library
    .lookupFunction<
      Int32 Function(_Ptr, Int32, Int64),
      int Function(_Ptr, int, int)
    >('sqlite3_bind_int64');
final _bindText = _library
    .lookupFunction<
      Int32 Function(_Ptr, Int32, _Ptr, Int32, IntPtr),
      int Function(_Ptr, int, _Ptr, int, int)
    >('sqlite3_bind_text');
final _changes = _library
    .lookupFunction<Int32 Function(_Ptr), int Function(_Ptr)>(
      'sqlite3_changes',
    );
final _columnCount = _library
    .lookupFunction<Int32 Function(_Ptr), int Function(_Ptr)>(
      'sqlite3_column_count',
    );
final _columnName = _library
    .lookupFunction<_Ptr Function(_Ptr, Int32), _Ptr Function(_Ptr, int)>(
      'sqlite3_column_name',
    );
final _columnType = _library
    .lookupFunction<Int32 Function(_Ptr, Int32), int Function(_Ptr, int)>(
      'sqlite3_column_type',
    );
final _columnInt = _library
    .lookupFunction<Int64 Function(_Ptr, Int32), int Function(_Ptr, int)>(
      'sqlite3_column_int64',
    );
final _columnText = _library
    .lookupFunction<_Ptr Function(_Ptr, Int32), _Ptr Function(_Ptr, int)>(
      'sqlite3_column_text',
    );

_Ptr _toC(String text) {
  final bytes = [...utf8.encode(text), 0];
  final memory = _malloc(bytes.length);
  memory.cast<Uint8>().asTypedList(bytes.length).setAll(0, bytes);
  return memory;
}

String _fromC(_Ptr text) {
  final bytes = text.cast<Uint8>();
  var length = 0;
  while (bytes[length] != 0) {
    length++;
  }
  return utf8.decode(bytes.asTypedList(length));
}

class _Connection {
  _Connection(String path) {
    final name = _toC(path), out = _malloc(8).cast<_Ptr>();
    final code = _open(name, out);
    _db = out.value;
    _free(name);
    _free(out.cast());
    if (code != 0) _fail();
  }

  late final _Ptr _db;

  Never _fail() => throw PlatformException(
    code: 'sqlite_error',
    message: _fromC(_error(_db)),
  );

  int get changes => _changes(_db);

  void close() => _close(_db);

  Object? run(String sql, Object? arguments, {bool wantsRows = false}) {
    final text = _toC(sql), out = _malloc(8).cast<_Ptr>();
    final code = _prepare(_db, text, -1, out, nullptr);
    final statement = out.value;
    _free(text);
    _free(out.cast());
    if (code != 0) _fail();
    try {
      for (final (i, value) in ((arguments as List?) ?? const []).indexed) {
        switch (value) {
          case final int number:
            _bindInt(statement, i + 1, number);
          case final String string:
            final memory = _toC(string);
            _bindText(statement, i + 1, memory, -1, -1); // SQLite copies it.
            _free(memory);
          case null:
            break;
          default:
            throw UnsupportedError('$value');
        }
      }
      final width = _columnCount(statement);
      final rows = <List<Object?>>[];
      while (true) {
        final result = _step(statement);
        if (result == 101) break; // Done
        if (result != 100) _fail(); // Not a row
        rows.add([
          for (var i = 0; i < width; i++)
            switch (_columnType(statement, i)) {
              1 => _columnInt(statement, i),
              5 => null,
              _ => _fromC(_columnText(statement, i)),
            },
        ]);
      }
      if (!wantsRows) return null;
      return {
        'columns': [
          for (var i = 0; i < width; i++) _fromC(_columnName(statement, i)),
        ],
        'rows': rows,
      };
    } finally {
      _finalize(statement);
    }
  }
}
