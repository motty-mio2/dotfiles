すべて日本語でインタラクションして

## mise 管理ルール

- `mise.toml` および `.chezmoidata/dependencies.toml` で mise のツールを指定する際は、単なる shortcut（例: `"just"`）ではなく、`"github:casey/just"` や `"gitlab:gitlab-org/cli"` のようにリポジトリまで含めた形式（`github:<owner>/<repo>` 等）で記載する。
- GitHub Releases 等でバイナリが配布されていない場合や、モノレポ構成・複数アセット混在等で `github:<owner>/<repo>` 形式では対象バイナリを正しく解決できない場合に限り、shortcut（または適切なバックエンド指定）を使用してよい。
