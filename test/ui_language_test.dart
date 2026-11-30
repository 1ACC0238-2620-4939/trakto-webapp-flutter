import 'package:flutter_test/flutter_test.dart';
import 'package:trakto_route_flutter/core/i18n/ui_language.dart';
void main() {
  test('UI labels and incident codes respect the chosen language', () {
    final previous = UiLanguage.language;
    addTearDown(() => UiLanguage.language = previous);
    UiLanguage.language = 'en_US';
    expect(ui('Mis envíos'), 'My shipments');
    expect(ui('DELAY'), 'Delay');
    expect(ui('Puerto del Callao, Lima'), 'Puerto del Callao, Lima');
    UiLanguage.language = 'es_419';
    expect(ui('Mis envíos'), 'Mis envíos');
    expect(ui('OPEN'), 'Abierta');
    expect(UiLanguage.date('invalid'), 'invalid');
  });
}
