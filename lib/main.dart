import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';

import 'app/app.dart';
import 'core/config/api_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final configurationError = ApiConfig.current.validationError(release: kReleaseMode);
  runApp(configurationError == null ? const TopicosCiudadanoApp() : ApiConfigurationErrorApp(message: configurationError));
}
