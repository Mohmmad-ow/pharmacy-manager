import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';

/// Makes [AppServices] available to every screen.
class ServicesScope extends InheritedWidget {
  const ServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ServicesScope>()!.services;

  @override
  bool updateShouldNotify(ServicesScope old) => old.services != services;
}

extension ServicesContext on BuildContext {
  AppServices get services => ServicesScope.of(this);
}
