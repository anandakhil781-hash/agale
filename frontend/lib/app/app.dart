import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/router/app_router.dart';
import '../core/theme/nikkoo_theme.dart';

/// Root MaterialApp.router configured with Nikkoo's theme and Riverpod GoRouter.
class NikkooApp extends ConsumerWidget {
  const NikkooApp({
    super.key,
    this.useGoogleFonts = true,
  });

  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.brandName,
      debugShowCheckedModeBanner: false,
      theme: NikkooTheme.light(useGoogleFonts: useGoogleFonts),
      routerConfig: router,
    );
  }
}
