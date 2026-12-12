/// [value] as the Ónix interface writes a number: digits grouped by
/// threes with a space, only from 10 000 up, like the prototype's `fmtN`.
String onixNumber(int value) => value.abs() >= 10000
    ? '$value'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ')
    : '$value';

/// [seconds] as m:ss, the way the HUD and the result write a time.
String onixTime(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
