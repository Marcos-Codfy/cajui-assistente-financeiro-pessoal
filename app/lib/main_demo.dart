import 'dart:io';

import 'package:cajui/notification_main.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/app/composition.dart';
import 'package:cajui/src/core/storage/event_store_opener_file.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// A raiz do app de demonstração: o app de uso do Android, com o servidor
/// do Cajui rodando dentro dele e um mês inventado já lançado.
///
/// Feito para quem avalia o projeto: instalar o APK e usar, sem conta,
/// chave nem servidor na nuvem. O registro do servidor fica numa pasta
/// própria, separada da do app, como ficaria numa máquina de verdade.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BackgroundRun.waitIdle();
  final support = await getApplicationSupportDirectory();
  final serverStore = await openEventStoreAt(
    Directory(p.join(support.path, 'demo-server')),
  );
  final overrides = await Composition.demo(
    store: await openEventStore(),
    serverStore: serverStore,
  );
  runApp(ProviderScope(overrides: overrides, child: const CajuiApp()));
}

/// A mesma porta do motor sem janela do app de uso (ver `main.dart`): o
/// lado nativo a procura pelo nome quando chega notificação de banco.
@pragma('vm:entry-point')
Future<void> notificationMain() => BackgroundRun.run();
