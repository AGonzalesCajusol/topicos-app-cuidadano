import 'dart:async';

import 'package:flutter/material.dart';

import '../../application/programming_controller.dart';

class ProgrammingView extends StatefulWidget {
  const ProgrammingView({
    super.key,
    required this.createController,
    required this.builder,
    this.daily = false,
    this.upcoming = false,
    this.active = true,
  });

  final ProgrammingController Function() createController;

  final Widget Function(BuildContext context, ProgrammingController controller)
  builder;

  final bool daily;
  final bool upcoming;
  final bool active;

  @override
  State<ProgrammingView> createState() => _ProgrammingViewState();
}

class _ProgrammingViewState extends State<ProgrammingView> {
  late final ProgrammingController _controller;

  bool _scheduled = false;
  bool _refreshOnActivate = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.createController();
  }

  @override
  void didUpdateWidget(covariant ProgrammingView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.active &&
        !oldWidget.active &&
        _controller.status != ProgrammingLoadStatus.initial) {
      _refreshOnActivate = true;
    }
  }

  void _scheduleInitialLoad() {
    if (_scheduled) return;

    _scheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;

      if (!mounted ||
          !widget.active ||
          ModalRoute.of(context)?.isCurrent == false ||
          !_controller.canRequest ||
          _controller.status != ProgrammingLoadStatus.initial) {
        return;
      }

      if (widget.upcoming) {
        unawaited(_controller.loadUpcoming());
      } else if (widget.daily) {
        unawaited(_controller.loadToday());
      } else {
        unawaited(_controller.loadMonth(_controller.month));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = ModalRoute.of(context)?.isCurrent != false;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (visible && widget.active && _controller.canRequest) {
          if (_controller.status == ProgrammingLoadStatus.initial) {
            _scheduleInitialLoad();
          } else if (_refreshOnActivate && ! _controller.isBusy) {
            _refreshOnActivate = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && widget.active && _controller.canRequest) {
                unawaited(_controller.refresh());
              }
            });
          }
        }

        return widget.builder(context, _controller);
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
