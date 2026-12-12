import 'facts.dart';

/// One point where the model and the code do not agree.
class Difference implements Comparable<Difference> {
  const Difference({
    required this.kind,
    required this.subject,
    required this.message,
    required this.place,
  });

  /// A short stable name, for example `missing-in-code`.
  final String kind;

  /// The class, or the class and the member.
  final String subject;
  final String message;

  /// Where to look first: the side that has what the other one lacks.
  final Place place;

  @override
  int compareTo(Difference other) {
    final bySubject = subject.compareTo(other.subject);
    return bySubject != 0 ? bySubject : message.compareTo(other.message);
  }

  @override
  String toString() => '$place  [$kind] $subject: $message';
}
