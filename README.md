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

GitHub の画面で以下を設定する。

1. **Settings → Actions → General → Workflow permissions** で
   *Allow GitHub Actions to create and approve pull requests* にチェックを入れて保存する
   - これを忘れると `plan` ジョブが
     `403 GitHub Actions is not permitted to create or approve pull requests.` で失敗する
2. **Settings → Environments → New environment** で `release` を作成し、
   *Required reviewers* に承認者（自分）を追加する
   - 個人リポジトリで自分が承認する場合は *Prevent self-review* をオフにしておく
3. (任意) テスト失敗時の挙動を見たい場合は
   **Settings → Secrets and variables → Actions → Variables** に `FAIL_RELEASE_TEST=1` を設定する

設定前にワークフローが失敗していた場合は、**Actions → tagpr → Run workflow**
（`workflow_dispatch`）で手動実行するか、失敗した run を *Re-run jobs* する。

## 試し方

1. `main` に push する（または **Actions → tagpr → Run workflow**）と、リリース PR が作成される
2. リリース PR の内容を確認してマージする
   - バージョンを変えたい場合は PR 上で `VERSION` を書き換えてからマージする
3. マージ後の run で
   - `plan` ジョブがタグを打たずに plan JSON（`tag`, `commit_sha`, `base_tag` など）を出力する
   - `test-release` ジョブが `commit_sha` をチェックアウトして `./test.sh` を実行する
   - `apply` ジョブが *Waiting* になる
4. run の画面で **Review deployments** → `release` にチェック → **Approve and deploy**
5. `apply` ジョブがタグと GitHub Release を作成する
   - **Reject** した場合はタグは作られない
   - `FAIL_RELEASE_TEST=1` の場合は `test-release` が失敗し、`apply` はスキップされる

### スクリーンショット

| 1. `apply` が承認待ち | 2. `release` を承認 | 3. タグと Release が作成される |
|---|---|---|
| <img src="docs/images/01-waiting.jpg" width="260" alt="apply ジョブが release environment の承認待ちになっている"> | <img src="docs/images/02-approve.jpg" width="260" alt="Review pending deployments ダイアログで release を選択"> | <img src="docs/images/03-release.jpg" width="260" alt="v0.0.1 の GitHub Release がマージコミット ef102ef に作成された"> |

`plan` → `test-release` が成功したあと `apply` が *Waiting* になり、
**Review deployments** で承認すると、マージコミット (`ef102ef`) に `v0.0.1` のタグと GitHub Release が作成された。

## 注意

- `GITHUB_TOKEN` で作ったタグは他のワークフローを起動しない。デモでは `apply` ジョブ内で結果を表示するだけ
- `GITHUB_TOKEN` で作成されたリリース PR では CI が自動で走らない場合がある（デモでは PR 上の CI は無し）
- plan/apply モードと plan JSON の形式は今後変わる可能性がある
