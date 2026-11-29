# tagpr-approve-demo

[tagpr](https://github.com/Songmu/tagpr) の実験的機能 `mode: plan` / `mode: apply` を使い、
**マージ済みリリースコミットのテスト → protected environment の承認 → タグ付け** を試すデモ。

## 流れ

1. `main` への push で `plan` ジョブがリリース PR を作成・更新する
2. リリース PR をマージすると、`plan` ジョブはタグを打たずに plan JSON を出力する
3. `test-release` ジョブが `plan.commit_sha` をチェックアウトして `./test.sh` を実行する
4. `apply` ジョブは environment `release` の承認待ちになる
5. 承認すると `apply` モードの tagpr が plan を検証してタグと GitHub Release を作成する

## セットアップ

1. **Settings → Actions → General → Workflow permissions** で
   *Allow GitHub Actions to create and approve pull requests* を有効にする
2. **Settings → Environments** で `release` を作成し、*Required reviewers* に自分を追加する
   - 個人リポジトリでは「Prevent self-review」をオフにしておかないと自分で承認できない
3. (任意) テスト失敗時の挙動を見たい場合は Repository variables に `FAIL_RELEASE_TEST=1` を設定する

## 注意

- `GITHUB_TOKEN` で作ったタグは他のワークフローを起動しない。デモでは `apply` ジョブ内で結果を表示するだけ
- `GITHUB_TOKEN` で作成されたリリース PR では CI が自動で走らない場合がある（デモでは PR 上の CI は無し）
- plan/apply モードと plan JSON の形式は今後変わる可能性がある
