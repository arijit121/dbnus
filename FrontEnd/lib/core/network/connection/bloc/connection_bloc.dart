import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import 'package:dbnus/core/services/value_handler.dart';
import 'package:dbnus/core/network/connection/connection_status.dart';
import 'package:dbnus/core/network/connection/utils/connection_utils.dart';

part 'connection_event.dart';

part 'connection_state.dart';

class ConnectionBloc extends Bloc<ConnectionEvent, ConnectionState> {
  ConnectionBloc() : super(ConnectionInitial()) {
    ConnectionStatus connectionStatus = ConnectionStatus.getInstance;
    on<ConnectionEvent>((event, emit) async {
      if (event is InitConnection) {
        connectionStatus.connectionChange.listen((onlineStatus) {
          if (onlineStatus) {
            add(OnConnectionChange());
          }
        });
        add(OnConnectionChange());
      } else if (event is OnConnectionChange) {
        String? ipV4 = await ConnectionUtils().fetchWifiIpV4();
        if (ValueHandler.isTextNotEmptyOrNull(ipV4)) {
          ConnectionUtils().setIpV4(ipV4 ?? '');
        }
        String? ipV6 = await ConnectionUtils().fetchWifiIpV6();
        if (ValueHandler.isTextNotEmptyOrNull(ipV6)) {
          ConnectionUtils().setIpV6(ipV6 ?? '');
        }
        String? ip = await ConnectionUtils().fetchWifiIp();
        if (ValueHandler.isTextNotEmptyOrNull(ip)) {
          ConnectionUtils().setIp(ip ?? '');
        }
      }
    });
  }
}
