import 'package:material_ui/material_ui.dart';

typedef LeafletPinCallback = void Function(double lat, double lng);
typedef LeafletControllerSetter = void Function(
  void Function(double lat, double lng) flyToFn,
);

Widget buildLeafletWebView({
  required String htmlContent,
  required String viewKey,
  required LeafletPinCallback onPinMoved,
  required LeafletControllerSetter onControllerReady,
}) {
  return const SizedBox.shrink();
}
