String formatRupee(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer('₹');
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    if (i > 0 && fromEnd > 3 && (fromEnd - 3) % 2 == 0) buffer.write(',');
    if (i > 0 && fromEnd == 3) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}