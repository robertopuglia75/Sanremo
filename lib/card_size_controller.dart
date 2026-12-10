import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CardSizeController extends ChangeNotifier {
  CardSizeController._();

  static final CardSizeController instance = CardSizeController._();

  /// Scala slider: 0 = card più piccole (max colonne), 1 = card a tutta larghezza.
  static const double defaultScale = 0.5;

  static const _keyScale = 'card_size_scale';

  double _scale = defaultScale;

  double get scale => _scale;

  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> load({bool notify = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final storedScale = prefs.getDouble(_keyScale);
    _scale = storedScale == null ? defaultScale : storedScale.clamp(0.0, 1.0);
    _loaded = true;
    if (notify) notifyListeners();
  }

  Future<void> setScale(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    if (clamped == _scale) return;
    _scale = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyScale, _scale);
  }
}
