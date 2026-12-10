class PullRequestRef {
  const PullRequestRef({
    required this.owner,
    required this.repo,
    required this.number,
  });

  final String owner;
  final String repo;
  final int number;

  @override
  bool operator ==(Object other) =>
      other is PullRequestRef &&
      other.owner == owner &&
      other.repo == repo &&
      other.number == number;

  @override
  int get hashCode => Object.hash(owner, repo, number);

  @override
  String toString() => '$owner/$repo#$number';
}
