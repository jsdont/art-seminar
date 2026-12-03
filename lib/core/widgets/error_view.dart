import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/error_message.dart';
import 'empty_view.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final ApiException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final gone = error is NotFoundException && Navigator.canPop(context);
    return EmptyView(
      icon: error is NoConnectionException
          ? Icons.wifi_off_rounded
          : Icons.error_outline,
      message: errorMessage(error),
      label: gone ? 'Назад' : 'Повторить',
      onAction: gone ? () => Navigator.pop(context) : onRetry,
    );
  }
}
