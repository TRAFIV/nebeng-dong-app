import 'package:flutter/widgets.dart';
import 'package:praktikum_mobile/shared/viewmodels/passenger_shell_view_model.dart';

class PassengerShellProvider extends StatefulWidget {
  const PassengerShellProvider({super.key, required this.child});
  final Widget child;
  @override
  State<PassengerShellProvider> createState() => _PassengerShellProviderState();
}

class _PassengerShellProviderState extends State<PassengerShellProvider> {
  final PassengerShellViewModel _viewModel = PassengerShellViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PassengerShellScope(viewModel: _viewModel, child: widget.child);
}

class PassengerShellScope extends InheritedWidget {
  const PassengerShellScope({
    super.key,
    required this.viewModel,
    required super.child,
  });
  final PassengerShellViewModel viewModel;

  static PassengerShellViewModel? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PassengerShellScope>()?.viewModel;

  static bool openTab(
    BuildContext context,
    PassengerTab tab, {
    bool refresh = false,
  }) {
    final viewModel = maybeOf(context);
    if (viewModel == null) return false;
    Navigator.of(context).popUntil((route) => route.isFirst);
    viewModel.select(tab);
    if (refresh) viewModel.refresh([tab]);
    return true;
  }

  @override
  bool updateShouldNotify(PassengerShellScope oldWidget) =>
      !identical(viewModel, oldWidget.viewModel);
}
