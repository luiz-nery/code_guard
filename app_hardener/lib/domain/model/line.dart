class Line {
  const Line({required this.file, required this.number, required this.text});

  final String file;
  final int number;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is Line &&
      other.file == file &&
      other.number == number &&
      other.text == text;

  @override
  int get hashCode => Object.hash(file, number, text);

  @override
  String toString() => 'Line(file: $file, number: $number, text: $text)';
}
