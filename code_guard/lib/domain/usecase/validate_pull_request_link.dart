import '../model/analysis_failure.dart';
import '../model/pull_request_ref.dart';
import '../model/result.dart';

class ValidatePullRequestLink {
  const ValidatePullRequestLink();

  static const Set<String> _allowedHosts = {'github.com', 'www.github.com'};
  static const Set<String> _allowedSuffixes = {'files', 'commits', 'checks'};
  static final RegExp _name = RegExp(r'^[A-Za-z0-9_.-]+$');
  static final RegExp _digits = RegExp(r'^[0-9]{1,10}$');
  static final RegExp _whitespace = RegExp(r'\s');

  Result<PullRequestRef> call(String input) {
    final text = input.trim();
    if (text.isEmpty || _whitespace.hasMatch(text)) {
      return const Failure(InvalidLink());
    }

    // Parse as a URI and compare the host exactly: a regex over the whole
    // string tends to accept look-alikes such as github.com.evil.com.
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        !_allowedHosts.contains(uri.host.toLowerCase())) {
      return const Failure(InvalidLink());
    }

    final segments = uri.pathSegments.toList();
    if (segments.isNotEmpty && segments.last.isEmpty) {
      segments.removeLast();
    }
    if (segments.length < 4 || segments[2] != 'pull') {
      return const Failure(InvalidLink());
    }

    final owner = segments[0];
    final repo = segments[1];
    if (!_isValidName(owner) || !_isValidName(repo)) {
      return const Failure(InvalidLink());
    }

    final number = _digits.hasMatch(segments[3]) ? int.parse(segments[3]) : 0;
    if (number <= 0) {
      return const Failure(InvalidLink());
    }

    final suffix = segments.skip(4).toList();
    if (suffix.isNotEmpty && !_allowedSuffixes.contains(suffix.first)) {
      return const Failure(InvalidLink());
    }

    return Success(PullRequestRef(owner: owner, repo: repo, number: number));
  }

  bool _isValidName(String name) =>
      _name.hasMatch(name) && name != '.' && name != '..';
}
