import 'package:flutter/material.dart';

/// Singleton route observer — registered in GoRouter and subscribed to by
/// VideoBackground so it can pause when another route is pushed on top.
final appRouteObserver = RouteObserver<ModalRoute<void>>();
