# CodeGuard

Aplicação web de apoio à revisão de código orientada à segurança. Recebe o link de um Pull Request
público do GitHub, um trecho de código colado ou arquivos enviados, aplica regras simples e explicáveis para encontrar
padrões inseguros e mostra cada achado com descrição, categoria de risco e recomendação de correção.

Projeto Integrador do módulo **Segurança Aplicada e Privacidade**, Trilha 2 (CodeGuard).

> O repositório se chama `app_hardener` por motivos históricos; o projeto é o **CodeGuard**.

## Problema

Nem toda equipe tem análise estática madura ou revisão de código seguro consistente. Falhas simples,
como uma chave de API esquecida no código, passam pela revisão e viram vulnerabilidades graves.

O CodeGuard não pretende ser um SAST completo. A proposta é uma ferramenta **simples, explicável e
baseada em regras claras**, que qualquer pessoa consegue entender e estender.

**Quem usaria:** desenvolvedores, professores e alunos, equipes pequenas de AppSec e projetos que
querem incluir revisão de segurança no processo.

## O que o app faz

1. **Entrada:** o usuário cola o link de um PR público (`https://github.com/{dono}/{repo}/pull/{n}`),
   cola um trecho de código ou envia arquivos de um pequeno projeto.
2. **Busca:** o app consulta a API do GitHub e obtém os arquivos alterados no PR.
3. **Filtro:** aplica os limites de tamanho, ignora binários e lockfiles e extrai só as **linhas
   adicionadas**, com o número de linha correto.
4. **Análise:** o motor de regras roda sobre essas linhas, sem travar a tela.
5. **Resultado:** lista os achados por severidade, com o trecho mascarado. Um toque abre a
   descrição, a categoria (CWE/OWASP) e a recomendação de correção.

Nos modos de trecho colado e de arquivos enviados, os passos 2 e 3 não existem: todas as linhas vão
para o motor, identificadas pelo nome do arquivo.

```mermaid
flowchart TD
    A[Link do PR, trecho colado<br/>ou arquivos enviados] --> B{Entrada válida?}
    B -- não --> E1[Erro: link inválido]
    B -- trecho ou arquivos --> F
    B -- link --> C[Busca os arquivos do PR<br/>na API do GitHub]
    C -- 404 / 403 / 429 / sem rede --> E2[Erro específico]
    C --> D{Dentro dos limites?}
    D -- não --> E3[Erro: PR acima do limite]
    D -- sim --> P[Extrai as linhas adicionadas]
    P --> F[Motor de regras]
    F --> G{Há achados?}
    G -- não --> H[Nenhum problema encontrado]
    G -- sim --> I[Lista por severidade]
    I --> J[Detalhe: descrição,<br/>CWE e correção]
```

### Exemplo de achado

| Campo | Exemplo |
| --- | --- |
| Regra | R1 · Segredo hardcoded |
| Arquivo e linha | `lib/api.dart:12` |
| Severidade | Alta |
| Categoria | CWE-798 · OWASP A07:2021 |
| Trecho | `const key = "ghp_****9f2a";` |
| Descrição | Credencial escrita no código-fonte fica no histórico do git e em tudo o que é publicado |
| Recomendação | Revogar a chave e lê-la de fora do código |

## Regras

| Id | Regra | Categoria | Disciplina |
| --- | --- | --- | --- |
| R1 | Segredo hardcoded (chaves de API como `AKIA...`, `ghp_...`) | CWE-798 · OWASP A07:2021 | Código Seguro |
| R2 | SQL montado por concatenação ou interpolação | CWE-89 · OWASP A03:2021 | Aplicações Web e Móveis |
| R3 | URL `http://` sem TLS | CWE-319 · OWASP A02:2021 | Segurança de Redes |

Toda regra tem id, severidade (Alta, Média, Baixa), categoria, descrição, recomendação de correção
e testes com casos que **devem** e que **não devem** disparar.

## Requisitos

### Funcionais

| Id | Requisito |
| --- | --- |
| RF01 | Receber o link de um PR público e validar o formato antes de qualquer requisição |
| RF02 | Permitir colar um trecho de código ou enviar arquivos de texto para análise |
| RF03 | Buscar os arquivos alterados do PR e analisar apenas as linhas adicionadas |
| RF04 | Aplicar limites de tamanho (bytes) e de número de arquivos, no PR e no envio; ignorar binários e lockfiles |
| RF05 | Motor de regras genérico, em que cada regra traz severidade, categoria, descrição e correção |
| RF06 | Regras R1 (segredo hardcoded), R2 (SQL injection) e R3 (URL sem TLS) |
| RF07 | Listar os achados com arquivo, linha, regra, severidade e trecho mascarado |
| RF08 | Exibir o detalhe do achado com descrição, categoria e recomendação |
| RF09 | Mostrar um estado claro de "nenhum achado" |
| RF10 | Mensagens distintas para link inválido, PR inexistente ou privado, limite excedido, limite da API e falta de rede |

### Não funcionais e de segurança

- **Privacidade:** o código analisado não sai do navegador; a aplicação só lê a API do GitHub.
- **Explicabilidade:** cada regra é simples de explicar e coberta por testes.
- **Desempenho:** a análise não trava a interface. No navegador não há isolates de verdade, então PRs
  grandes são processados em lotes (ou num web worker).
- **ReDoS:** os padrões das regras evitam backtracking catastrófico e são testados com entradas longas.
- **Exibição segura:** o conteúdo do PR é exibido como texto puro e os segredos aparecem mascarados.
- **Rede:** apenas HTTPS e apenas `api.github.com`; a URL é montada a partir de dono, repositório e
  número já validados.
- **Sem credenciais:** nenhum token é armazenado; o app respeita o limite de 60 requisições por hora
  da API do GitHub sem autenticação.

### Abuse cases

| Cenário | Defesa |
| --- | --- |
| PR gigante para travar o app | Limites de tamanho e de arquivos |
| Arquivo enorme ou binário enviado | Limite de tamanho e aceitação só de arquivos de texto |
| Linha montada para explodir a regex (ReDoS) | Padrões seguros e testes com entradas longas |
| Link que tenta apontar para outro host | Validação do link e host fixo |

## Relação com as disciplinas

| Disciplina | Como o CodeGuard a mobiliza |
| --- | --- |
| **Projeto e Desenvolvimento de Código Seguro** | É uma ferramenta de revisão de código segura aplicada no PR, antes do merge (Secure SDLC). Classifica achados por CWE e OWASP Top 10, detecta credenciais hardcoded (R1) e foi desenhada com abuse cases e testes de casos que devem e que não devem disparar. |
| **Segurança de Aplicações Web e Móveis** | Detecta SQL injection por concatenação (R2). A própria aplicação é web e trata o conteúdo do PR como entrada não confiável: valida o link por allowlist de host e exibe o código só como texto, sem risco de XSS. |
| **Segurança de Redes** | Detecta comunicação sem TLS (R3), que expõe o tráfego a interceptação e adulteração na rede. A aplicação não tem servidor nem porta exposta e só fala HTTPS com um único host. |

## Arquitetura

- **Sem servidor.** O app consulta diretamente a API REST do GitHub e executa as regras no próprio
  navegador.
- **Flutter Web**: roda no navegador, sem instalação.
- **Clean Architecture** em três camadas: `data`, `domain` e `view`.

### Camadas

```
lib/
├── data/                     # de onde vêm os dados
│   ├── remote/               # cliente da API do GitHub e DTOs da resposta
│   ├── local/                # leitura dos arquivos enviados pelo navegador
│   ├── mapper/               # DTO → domínio (ex.: patch do diff → linhas adicionadas)
│   └── repository/           # implementações dos repositórios do domínio
├── domain/                   # regras de negócio, Dart puro
│   ├── model/                # Line, Finding, Severity, Rule, PullRequestRef, AnalysisFailure
│   ├── engine/               # RuleEngine e rules/ (R1, R2 e R3)
│   ├── repository/           # interfaces (contratos) dos repositórios
│   └── usecase/              # ValidatePullRequestLink, AnalyzePullRequest, AnalyzeSnippet, AnalyzeFiles
├── view/                     # interface
│   ├── screens/              # telas: entrada, resultado, detalhe
│   ├── widgets/              # componentes reutilizáveis
│   ├── model/                # view models com o estado de cada tela
│   └── navigation/           # rotas
├── di/                       # injeção de dependências
└── main.dart
```

`test/` repete a mesma estrutura.

### Regra de dependência

```mermaid
flowchart LR
    view --> domain
    data --> domain
```

- **`domain` não depende de ninguém.** Não importa `package:flutter`, nem cliente HTTP, nem nada de
  `data` ou `view`. Por isso o motor e as regras são testados com testes de unidade simples, sem
  navegador.
- **`data` implementa os contratos do `domain`.** Os use cases dependem da interface do
  repositório, não da API do GitHub. Nos testes, a implementação é trocada por uma falsa.
- **`view` só conversa com use cases.** A tela não sabe se as linhas vieram do GitHub, do trecho
  colado ou dos arquivos enviados.

### Uma análise passando pelas camadas

1. **view:** a tela de entrada chama `ValidatePullRequestLink` e, com o link válido, o view model chama
   `AnalyzePullRequest`.
2. **domain:** o use case pede as linhas ao `PullRequestRepository` (interface).
3. **data:** o repositório chama a API do GitHub (`remote`), converte o diff em `Line`s (`mapper`) e
   traduz erros HTTP em falhas do domínio (PR não encontrado, limite da API, sem conexão).
4. **domain:** o use case passa as linhas ao motor, em lotes para não travar a interface, e devolve
   o resultado ou a falha.
5. **view:** o view model publica o estado (carregando, sucesso, vazio ou erro) e a tela se redesenha.

### Paralelo com o Android

| Android (Kotlin) | CodeGuard (Flutter) |
| --- | --- |
| `ViewModel` + `StateFlow` com `UiState` selado | View model com estado (`Cubit` do `flutter_bloc` ou `ChangeNotifier`) e `sealed class` do Dart 3 |
| Koin (módulos de DI) | `get_it` ou injeção pelo construtor em `di/` |
| Retrofit / Ktor | Pacote `http` ou `dio` em `data/remote` |
| Composable | Widget |
| `domain` sem dependência de Android | `domain` sem dependência de Flutter |

## Próximos passos

O motor foi feito para crescer: cada regra nova é uma classe com seus testes, sem mexer na interface.

- **Mais regras:** XSS (`innerHTML`, `dangerouslySetInnerHTML`, `v-html`), rota sem verificação de
  autenticação, hash fraco para senha (MD5, SHA-1), validação de entrada ausente.
- **Registro dos achados:** histórico das análises e exportação do relatório (Markdown ou JSON).
- **Projetos inteiros:** envio de um `.zip` com o projeto.
- **PRs privados:** autenticação com token do GitHub.
- **Integração com o fluxo do time:** publicar os achados como comentário no próprio PR.

## Fora do escopo (por enquanto)

- PRs privados (exigiriam token do usuário).
- SAST completo ou parsing robusto de várias linguagens.
- Consultas quebradas em várias linhas: a análise é por linha, então a R2 só dispara quando o texto
  SQL e a variável que se junta a ele estão na mesma linha.
- Servidor próprio ou integração com pipelines de terceiros.

## Como rodar com Docker

Pré-requisito: Docker com Docker Compose. Não é preciso instalar o Flutter.

Na raiz do repositório:

```bash
docker compose up --build
```

Depois abra http://localhost:8080. O primeiro build baixa o Flutter e leva alguns minutos; os
seguintes usam o cache. Para parar, use `Ctrl+C` ou `docker compose down`.

## Como rodar

Pré-requisito: Flutter instalado, numa versão compatível com o SDK definido em
`app_hardener/pubspec.yaml`.

```bash
cd app_hardener
flutter pub get
flutter run -d chrome   # abre a aplicação no Chrome
flutter test           # testes
```

## Como contribuir

- **Trunk-based:** a `main` é a única branch de longa duração; o trabalho acontece em branches curtas.
- **Nada entra na `main` sem Pull Request** revisado por outro integrante.
- **Nomes de branch:** `feat/...`, `fix/...`, `docs/...`.
- **Idioma:** código (nomes de classes, métodos, variáveis, arquivos e pastas, e comentários) e
  mensagens de commit em inglês; documentação, issues e textos da interface em português.
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/pt-br/v1.0.0/), em inglês
  (ex.: `feat(engine): add hardcoded secret rule`, `fix(github): handle rate limit response`).

O trabalho planejado está nas [issues](https://github.com/luiz-nery/app_hardener/issues).
