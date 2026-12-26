/// Rupee formatting for the library's samples and apps: Indian digit grouping, ₹ attached to the
/// number so both are set in one face (never an icon).
abstract final class TvcMoney {
  /// `inr(124380)` -> `₹1,24,380`; with [decimals] `₹1,24,380.50`. Negative values get a real minus.
  static String inr(num amount, {bool decimals = false}) {
    final neg = amount < 0;
    final fixed = amount.abs().toStringAsFixed(decimals ? 2 : 0);
    final parts = fixed.split('.');
    final d = parts[0];
    final g = StringBuffer();
    if (d.length <= 3) {
      g.write(d);
    } else {
      final head = d.substring(0, d.length - 3);
      for (var i = 0; i < head.length; i++) {
        if (i > 0 && (head.length - i).isEven) g.write(',');
        g.write(head[i]);
      }
      g.write(',${d.substring(d.length - 3)}');
    }
    return '${neg ? '−' : ''}₹$g${parts.length > 1 ? '.${parts[1]}' : ''}';
  }
}
