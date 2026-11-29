# plan/apply mode: show release status on the merged release pull request

## Summary

When using the experimental `plan` / `apply` modes with a protected environment,
it is hard to tell from the release pull request whether the release has actually
been approved and tagged. I'd like tagpr to reflect the release status on the merged
release pull request, without requiring extra per-repository workflow configuration.

## Background

I tried the "Test and approve before tagging" layout from
`docs/guides/tag-and-release.md` almost as-is (`plan` → `test-release` → `apply` with
`environment: release` and a required reviewer):

- Demo repository: https://github.com/tokuhirom/tagpr-approve-demo
- Release PR: https://github.com/tokuhirom/tagpr-approve-demo/pull/1
- Run (plan → test → waiting → approved → tagged): https://github.com/tokuhirom/tagpr-approve-demo/actions/runs/46224075951

The flow itself works as documented: after merging the release PR, `plan` emitted the
plan JSON, `test-release` tested `commit_sha`, `apply` waited for approval, and after
approval `v0.0.1` was tagged on the merge commit and the GitHub Release was created.

## Problem

After the release PR is merged, it shows "Merged" and looks finished, but the actual
release is still pending (testing → waiting for approval → tagging). None of that is
visible from the pull request:

- The pending deployment and the "Review deployments" button are only visible on the
  Actions run page.
- The deployment is associated with the merge commit, not the pull request, so it does
  not appear on the PR page.
- If the deployment is rejected, or `test-release` fails, `apply` never runs, so the
  merged release PR stays as "Merged" forever with no tag and no indication that the
  release did not happen.

So someone looking at the release PR (or the PR list) cannot tell whether the release
is "waiting for approval", "released", or "not released".

Each repository could add its own steps (comments / labels via `gh`, an `if: always()`
reporting job, etc.), but that adds more boilerplate on top of an already fairly long
workflow, and the state it reports is state tagpr already knows.

## Proposal

Split responsibilities by "who knows the state":

### Things tagpr could do (no extra user configuration)

1. **`plan` mode**: when a merged release PR is detected and a plan is emitted, mark the
   PR as pending, e.g.
   - add a label such as `tagpr:pending`
   - and/or post a comment like
     "⏳ `v0.0.1` is waiting for release. Run: <run URL>"
     (the run URL can be built from `GITHUB_SERVER_URL`, `GITHUB_REPOSITORY`, `GITHUB_RUN_ID`)
2. **`apply` mode**: after the tag (and Release) is created, update the PR, e.g.
   - replace the label with `tagpr:released`
   - comment "✅ Tagged `v0.0.1` on `<sha>`: <release URL>"
3. **Next `plan` run**: if a merged release PR whose plan was never applied (no tag
   exists for it) is found, mark it as not released (e.g. `tagpr:not-released` label or
   comment), and optionally mention it in the new release PR body.
   This covers the rejected / test-failed cases without requiring users to add a
   failure-reporting job, since `apply` never runs in those cases.

### Things that should stay on the user side

- What to test before tagging (`test-release` contents)
- Environment name, required reviewers (GitHub settings)
- Token choice (`GITHUB_TOKEN` vs. GitHub App)
- Post-release steps (build, publish, deploy)
- Immediate notification on rejection / test failure, if (3) is not enough

## Considerations

- **Permissions**: the documented `apply` job uses `pull-requests: read`. Commenting or
  labeling would need `pull-requests: write` (or `issues: write` for labels). To avoid
  breaking existing workflows, tagpr could warn and continue when it lacks permission,
  or make this opt-in via a config such as `tagpr.planStatus = true`.
- **Retries**: `apply` is retryable; the status update should be idempotent (e.g. update
  an existing tagpr comment instead of posting a new one each time).
- **Concurrency**: while one release is waiting, later pushes create the next release PR
  (in my demo, `Release for v0.0.2` was created). Showing the pending state on the
  previous PR would also make it clearer why the previous version has not been tagged yet.

## Possible follow-up (separate topic)

The plan/apply layout requires a fair amount of boilerplate that is nearly identical
across repositories (`concurrency`, three jobs, `if` conditions, passing the plan between
jobs). A reusable workflow provided by tagpr, taking inputs like the environment name and
a test command, could reduce per-repository configuration further, at some cost in
flexibility. Happy to open a separate issue if this direction sounds reasonable.
