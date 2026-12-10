sealed class AnalysisFailure {
  const AnalysisFailure();

  String get message;
}

final class InvalidLink extends AnalysisFailure {
  const InvalidLink();

  @override
  String get message => 'Link inválido.';
}

final class PullRequestNotFound extends AnalysisFailure {
  const PullRequestNotFound();

  @override
  String get message => 'PR não encontrado. Ele existe e é público?';
}

final class RateLimited extends AnalysisFailure {
  const RateLimited({this.resetTime});

  final String? resetTime;

  @override
  String get message => resetTime == null
      ? 'Limite de consultas ao GitHub atingido. Tente de novo mais tarde.'
      : 'Limite de consultas ao GitHub atingido. Tente de novo às $resetTime';

  @override
  String toString() {
    if (resetTime == null) {
      return 'Limite de consultas ao GitHub atingido. Tente de novo mais tarde.';
    }
    return message;
  }
}

final class NoConnection extends AnalysisFailure {
  const NoConnection();

  @override
  String get message =>
      'Não foi possível falar com o GitHub. Verifique a conexão.';
}

final class LimitExceeded extends AnalysisFailure {
  const LimitExceeded();

  @override
  String get message => 'Este PR passa do limite de 100 arquivos ou 1 MB.';
}

final class UnexpectedFailure extends AnalysisFailure {
  const UnexpectedFailure([this.statusCode]);

  final int? statusCode;

  @override
  String get message => statusCode == null
      ? 'Erro inesperado do GitHub.'
      : 'Erro inesperado do GitHub (código $statusCode).';
}
