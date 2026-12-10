/// Calcolo colonne griglia da scala slider (0 = più colonne, 1 = una colonna).
class CardSizeLayout {
  CardSizeLayout._();

  static const double spacing = 14;
  static const double minTileWidth = 110;

  /// Larghezza effettiva di ogni cella con [columns] colonne.
  static double tileWidthForColumns(double contentWidth, int columns) {
    if (columns <= 1) return contentWidth;
    return (contentWidth - (columns - 1) * spacing) / columns;
  }

  /// Numero massimo di colonne rispettando [minTileWidth].
  static int maxColumns(double contentWidth) {
    if (contentWidth <= minTileWidth) return 1;
    var columns = 1;
    while (true) {
      final next = columns + 1;
      if (tileWidthForColumns(contentWidth, next) < minTileWidth) break;
      columns = next;
    }
    return columns;
  }

  /// [scale] 0→max colonne, 1→1 colonna. Ogni step cambia il layout.
  static int crossAxisCountForScale(double contentWidth, double scale) {
    final maxCols = maxColumns(contentWidth);
    if (maxCols <= 1) return 1;
    final s = scale.clamp(0.0, 1.0);
    final floatCols = maxCols - s * (maxCols - 1);
    return floatCols.round().clamp(1, maxCols);
  }

  /// Scala normalizzata per un dato numero di colonne (inverso di sopra).
  static double scaleForCrossAxisCount(double contentWidth, int columns) {
    final maxCols = maxColumns(contentWidth);
    if (maxCols <= 1) return 1.0;
    final clamped = columns.clamp(1, maxCols);
    return (maxCols - clamped) / (maxCols - 1);
  }
}
