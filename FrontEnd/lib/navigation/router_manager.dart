import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:dbnus/core/models/route_model.dart';
import 'package:dbnus/features/bio_data/presentation/pages/bio_data.dart'
    deferred as flutter_bio_data;
import 'package:dbnus/features/landing/presentation/pages/landing.dart'
    deferred as landing;
import 'package:dbnus/features/dashboard/presentation/pages/dashboard.dart'
    deferred as dashboard;
import 'package:dbnus/features/leader_board/presentation/pages/leader_board.dart'
    deferred as leaderboard;
import 'package:dbnus/features/order/presentation/pages/order.dart'
    deferred as order;
import 'package:dbnus/features/game/presentation/pages/game_dashboard.dart'
    deferred as games;
import 'package:dbnus/features/order_details/presentation/pages/order_details.dart'
    deferred as order_details;
import 'package:dbnus/features/payment_gateway/presentation/pages/web_view_payment_gateway_status/web_view_payment_gateway_status.dart'
    deferred as web_view_payment_gateway_status;
import 'package:dbnus/features/game/presentation/pages/games/tic_tac_toe_game.dart'
    deferred as tic_tac_toe;
import 'package:dbnus/features/game/presentation/pages/games/color_match_game.dart'
    deferred as color_match;
import 'package:dbnus/features/game/presentation/pages/games/snake_game.dart'
    deferred as snake_game;
import 'package:dbnus/features/game/presentation/pages/games/reaction_time_game.dart'
    deferred as reaction_time;
import 'package:dbnus/features/game/presentation/pages/games/space_shooter_game.dart'
    deferred as space_shooter;
import 'package:dbnus/features/game/presentation/pages/games/brick_breaker_game.dart'
    deferred as brick_breaker;
import 'package:dbnus/features/game/presentation/pages/games/gravity_orbit_game.dart'
    deferred as gravity_orbit;
import 'package:dbnus/features/game/presentation/pages/games/ludo_game.dart'
    deferred as ludo_game;
import 'package:dbnus/features/game/presentation/pages/game_flutter_scene/orbital_collector_page.dart'
    deferred as orbital_collector;
import 'package:dbnus/features/llama_chat/presentation/pages/llama_chat_page.dart'
    deferred as llama_chat;
import 'package:dbnus/features/llm_playground/presentation/pages/llm_playground_page.dart'
    deferred as llm_playground;
import 'package:dbnus/features/open_street_map/presentation/pages/open_street_map_page.dart'
    deferred as open_street_map;
import 'package:dbnus/features/gods_eye_view/presentation/pages/gods_eye_view_page.dart'
    deferred as gods_eye_view;
import 'package:dbnus/core/services/crash/ui/crash_ui.dart' deferred as crash;
import 'package:dbnus/core/services/value_handler.dart'
    deferred as value_handler;
import 'package:dbnus/shared/ui/molecules/error/error_route_widget.dart'
    deferred as error_route_widget;
import 'package:dbnus/shared/ui/organisms/deferred_loader/deferred_loader_widget.dart';
import 'package:dbnus/navigation/router_name.dart';

class RouterManager {
  //This creates the single instance by calling the `_internal` constructor specified below
  static final RouterManager _singleton = RouterManager._internal();

  RouterManager._internal();

  //This is what's used to retrieve the instance through the app
  static RouterManager getInstance = _singleton;

  static FirebaseAnalytics analytics = FirebaseAnalytics.instance;
  static FirebaseAnalyticsObserver observer =
      FirebaseAnalyticsObserver(analytics: analytics);

  List<RouteModel> routeHistory = [];
  int maxHistorySize = 20;
  static GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();

  /// Add route to history
  Future<void> _addRoute(GoRouterState route) async {
    await value_handler.loadLibrary();
    RouteModel data = RouteModel(
        name: route.name,
        path: route.path,
        uri: route.uri,
        pathParameters: route.pathParameters,
        queryParameters: route.uri.queryParameters,
        extra: route.extra);
    // Avoid duplicates if the same route is pushed consecutively
    if ((routeHistory.isEmpty || routeHistory.last.uri != data.uri) &&
        value_handler.ValueHandler.isTextNotEmptyOrNull(data.uri)) {
      routeHistory.add(data);

      // Maintain max history size
      if (routeHistory.length > maxHistorySize) {
        routeHistory.removeAt(0);
      }
    }
  }

  GoRouter get router => _router;
  final GoRouter _router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: RouteName.initialView,
    observers: <NavigatorObserver>[observer, if (kIsWeb) RouteObserver()],
    routes: <RouteBase>[
      GoRoute(
        name: RouteName.initialView,
        path: RouteName.initialView,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slideTransition(
            DeferredLoaderWidget(
              loader: dashboard.loadLibrary,
              builder: () => dashboard.DashBoardPage(key: const Key("0")),
            ),
          );
        },
      ),
      GoRoute(
        name: RouteName.leaderBoard,
        path: RouteName.leaderBoard,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slideTransition(
            DeferredLoaderWidget(
              loader: leaderboard.loadLibrary,
              builder: () => leaderboard.LeaderBoard(key: const Key("1")),
            ),
          );
        },
      ),
      GoRoute(
        name: RouteName.order,
        path: RouteName.order,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slideTransition(
            DeferredLoaderWidget(
              loader: order.loadLibrary,
              builder: () => order.Order(key: const Key("2")),
            ),
          );
        },
      ),
      GoRoute(
        name: RouteName.games,
        path: RouteName.games,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slideTransition(
            DeferredLoaderWidget(
              loader: games.loadLibrary,
              builder: () => games.GameDashboard(key: const Key("3")),
            ),
          );
        },
      ),
      GoRoute(
        name: RouteName.massage,
        path: RouteName.massage,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slideTransition(
            DeferredLoaderWidget(
              loader: landing.loadLibrary,
              builder: () => landing.LandingUi(
                key: const Key("-1"),
                index: -1,
                ui: const SizedBox.shrink(),
              ),
            ),
          );
        },
      ),
      GoRoute(
        name: RouteName.orderDetails,
        path: "${RouteName.orderDetails}/:order_id",
        builder: (BuildContext context, GoRouterState state) {
          if (state.pathParameters["order_id"]?.isNotEmpty == true) {
            return DeferredLoaderWidget(
              loader: order_details.loadLibrary,
              builder: () => order_details.OrderDetails(
                orderId: state.pathParameters["order_id"] ?? "",
              ),
            );
          } else {
            return DeferredLoaderWidget(
              loader: error_route_widget.loadLibrary,
              builder: () => error_route_widget.ErrorRouteWidget(),
            );
          }
        },
      ),
      GoRoute(
        name: RouteName.webViewPaymentStatusWeb,
        path: "${RouteName.webViewPaymentStatusWeb}/:pg_type",
        builder: (BuildContext context, GoRouterState state) {
          if (kIsWeb) {
            return DeferredLoaderWidget(
              loader: web_view_payment_gateway_status.loadLibrary,
              builder: () => web_view_payment_gateway_status
                  .WebViewPaymentGatewayStatus(),
            );
          } else {
            return DeferredLoaderWidget(
              loader: error_route_widget.loadLibrary,
              builder: () => error_route_widget.ErrorRouteWidget(),
            );
          }
        },
      ),
      GoRoute(
        name: RouteName.bioData,
        path: RouteName.bioData,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: flutter_bio_data.loadLibrary,
            builder: () => flutter_bio_data.BioData(),
          );
        },
      ),
      GoRoute(
        name: RouteName.ticTacToe,
        path: RouteName.ticTacToe,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: tic_tac_toe.loadLibrary,
            builder: () => tic_tac_toe.TicTacToePage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.colorMatch,
        path: RouteName.colorMatch,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: color_match.loadLibrary,
            builder: () => color_match.ColorMatchPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.snakeGame,
        path: RouteName.snakeGame,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: snake_game.loadLibrary,
            builder: () => snake_game.SnakeGamePage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.reactionTime,
        path: RouteName.reactionTime,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: reaction_time.loadLibrary,
            builder: () => reaction_time.ReactionTimePage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.spaceShooter,
        path: RouteName.spaceShooter,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: space_shooter.loadLibrary,
            builder: () => space_shooter.SpaceShooterPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.brickBreaker,
        path: RouteName.brickBreaker,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: brick_breaker.loadLibrary,
            builder: () => brick_breaker.BrickBreakerPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.openStreetMap,
        path: RouteName.openStreetMap,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: open_street_map.loadLibrary,
            builder: () => open_street_map.OpenStreetMapPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.gravityOrbit,
        path: RouteName.gravityOrbit,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: gravity_orbit.loadLibrary,
            builder: () => gravity_orbit.GravityOrbitPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.ludoGame,
        path: RouteName.ludoGame,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: ludo_game.loadLibrary,
            builder: () => ludo_game.LudoGamePage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.orbitalCollector,
        path: RouteName.orbitalCollector,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: orbital_collector.loadLibrary,
            builder: () => orbital_collector.OrbitalCollectorPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.llamaChat,
        path: RouteName.llamaChat,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: llama_chat.loadLibrary,
            builder: () => llama_chat.LlamaChatPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.llmPlayground,
        path: RouteName.llmPlayground,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: llm_playground.loadLibrary,
            builder: () => llm_playground.LlmPlaygroundPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.godsEyeView,
        path: RouteName.godsEyeView,
        builder: (BuildContext context, GoRouterState state) {
          return DeferredLoaderWidget(
            loader: gods_eye_view.loadLibrary,
            builder: () => gods_eye_view.GodsEyeViewPage(),
          );
        },
      ),
      GoRoute(
        name: RouteName.error,
        path: RouteName.error,
        builder: (BuildContext context, GoRouterState state) {
          if (state.extra is Map<String, dynamic>) {
            return DeferredLoaderWidget(
              loader: crash.loadLibrary,
              builder: () => crash.CrashUi(
                errorDetails: state.extra as Map<String, dynamic>,
              ),
            );
          } else {
            return DeferredLoaderWidget(
              loader: error_route_widget.loadLibrary,
              builder: () => error_route_widget.ErrorRouteWidget(),
            );
          }
        },
      ),

      // GoRoute(
      //   name: RouteName.bookingReschedule,
      //   path: "${RouteName.bookingReschedule}/:booking_no",
      //   builder: (BuildContext context, GoRouterState state) {
      //     if (state.pathParameters["booking_no"]?.isNotEmpty == true) {
      //       return BookingReschedule(
      //         key: ValueKey(state.pathParameters["booking_no"] ?? ""),
      //         bookingNo: state.pathParameters["booking_no"] ?? "",
      //       );
      //     } else {
      //       return ErrorRouteWidget();
      //     }
      //   },
      // ),
      // GoRoute(
      //   name: RouteName.consultationSuccess,
      //   path: RouteName.consultationSuccess,
      //   builder: (BuildContext context, GoRouterState state) {
      //     if (state.extra != null && state.extra is FreeFollowUpResponse) {
      //       return FreeFollowUpSuccess(
      //         freeFollowUpResponse: state.extra as FreeFollowUpResponse,
      //       );
      //     } else {
      //       return FreeFollowUpSuccess();
      //     }
      //   },
      // ),
      // GoRoute(
      //   name: RouteName.consultationPatientInfo,
      //   path: "${RouteName.consultationPatientInfo}/:booking_id/:patient_id",
      //   builder: (BuildContext context, GoRouterState state) {
      //     Map<String, String> queryParameters = state.uri.queryParameters;
      //     if (state.pathParameters["booking_id"]?.isNotEmpty == true &&
      //         state.pathParameters["patient_id"]?.isNotEmpty == true) {
      //       return ConsultationPatientInfo(
      //         key: ValueKey("${state.pathParameters["booking_id"] ?? ""}${state.pathParameters["patient_id"] ?? ""}"),
      //         bookingId: state.pathParameters["booking_id"] ?? "",
      //         patientId: state.pathParameters["patient_id"] ?? "",
      //         isPayment: queryParameters["isPayment"] == "true",
      //       );
      //     } else {
      //       return ErrorRouteWidget();
      //     }
      //   },
      // ),
    ],
    errorBuilder: (context, state) => DeferredLoaderWidget(
      loader: error_route_widget.loadLibrary,
      builder: () => error_route_widget.ErrorRouteWidget(),
    ),
    redirect: (BuildContext context, GoRouterState state) async {
      await getInstance._addRoute(state);
      return null;
    },
  );

  static CustomTransitionPage<void> _slideTransition(Widget screen) {
    return CustomTransitionPage<void>(
      child: screen,
      transitionDuration: const Duration(milliseconds: 800), // Adjust as needed
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (kIsWeb) {
          return child; // No transition on web
        }

        const begin = Offset(1.0, 0.0); // Start offscreen (right)
        const end = Offset(0.0, 0.0); // End at the center (screen)
        final tween = Tween(begin: begin, end: end);
        final curveTween =
            CurveTween(curve: Curves.easeOutExpo); // Fast to slow

        return SlideTransition(
          position: tween.animate(CurvedAnimation(
            parent: animation,
            curve: curveTween.curve,
          )),
          child: child,
        );
      },
    );
  }

  static CustomTransitionPage<void> _fadeTransition(Widget screen) {
    return CustomTransitionPage<void>(
        child: screen,
        transitionDuration: const Duration(milliseconds: 200),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (kIsWeb) {
            return child; // No transition on web
          }
          return FadeTransition(
            opacity: CurveTween(curve: Curves.easeIn).animate(animation),
            child: child,
          );
        });
  }
}

class RouteObserver extends NavigatorObserver {
  Future<void> _sendScreenView(PageRoute<dynamic> route) async {
    var screenName = route.settings.name;
    if (screenName != null) {
      // your code goes here
    }
  }

  Future<void> _seoObserver(PageRoute<dynamic> route) async {
    // await web_meta_handler.loadLibrary();
    // web_meta_handler.WebSeoHandler.setCanonicalLink(html.window.location.href);
    // if (route.settings.name == RouteName.initialView) {
    //   web_meta_handler.WebSeoHandler.homeFooterSeo();
    // } else {
    //   web_meta_handler.WebSeoHandler.removeFooterSeoContainer();
    // }
  }

  /// Remove the last route from history
  void _removeLastRoute() {
    if (RouterManager.getInstance.routeHistory.isNotEmpty) {
      RouterManager.getInstance.routeHistory.removeLast();
    }
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    super.didPush(route, previousRoute);
    if (route is PageRoute) {
      _sendScreenView(route);
    }
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    super.didPop(route, previousRoute);
    if (previousRoute is PageRoute && route is PageRoute) {
      _sendScreenView(previousRoute);
    }
    _removeLastRoute();
  }
}
