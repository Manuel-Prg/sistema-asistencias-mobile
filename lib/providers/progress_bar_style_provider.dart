import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/widgets/progress_bar_style.dart';
import 'shared_preferences_provider.dart';

final progressBarStyleProvider =
    NotifierProvider<ProgressBarStyleNotifier, ProgressBarStyle>(
      ProgressBarStyleNotifier.new,
    );

class ProgressBarStyleNotifier extends Notifier<ProgressBarStyle> {
  static const _styleKey = 'progress_bar_style';

  @override
  ProgressBarStyle build() {
    // Resolución síncrona con preferencias precargadas.
    final preloaded = ref.read(sharedPreferencesProvider);
    if (preloaded != null) return _parse(preloaded.getInt(_styleKey));

    _loadStyle();
    return ProgressBarStyle.defaultStyle;
  }

  static ProgressBarStyle _parse(int? savedIndex) {
    if (savedIndex != null &&
        savedIndex >= 0 &&
        savedIndex < ProgressBarStyle.values.length) {
      return ProgressBarStyle.values[savedIndex];
    }
    return ProgressBarStyle.defaultStyle;
  }

  Future<void> _loadStyle() async {
    final prefs = await SharedPreferences.getInstance();
    state = _parse(prefs.getInt(_styleKey));
  }

  Future<void> setStyle(ProgressBarStyle style) async {
    state = style;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_styleKey, style.index);
  }
}
