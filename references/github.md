# GitHub reference

Read this when the release uses GitHub for PRs, checks, tags, or releases. A host GitHub integration (connector, MCP server, or API tool) can replace any `gh` command below; keep the same inputs, states, and checks. Commands work with `gh` 2.45 and later.

## Session defaults

```bash
export GIT_TERMINAL_PROMPT=0 GH_PROMPT_DISABLED=1 GIT_PAGER=cat GH_PAGER=cat
gh auth status
gh repo view --json nameWithOwner,defaultBranchRef,viewerPermission,squashMergeAllowed,mergeCommitAllowed,rebaseMergeAllowed,deleteBranchOnMerge
gh api "repos/{owner}/{repo}/rules/branches/$base"   # rulesets that apply to the base branch
```

In PowerShell, set variables with `$env:GIT_TERMINAL_PROMPT = "0"` and so on. Pushing and merging in the same repository needs `viewerPermission` of `WRITE`, `MAINTAIN`, or `ADMIN`; otherwise work from a fork or treat access as a human gate.

## PR template

Search from the repository root, in this order:

1. `.github/pull_request_template.md` or `.github/PULL_REQUEST_TEMPLATE.md`
2. `pull_request_template.md` in the repository root or `docs/`
3. one `*.md` file in `.github/PULL_REQUEST_TEMPLATE/` or `.github/pull_request_template/`

If several templates exist, use the one whose name mentions release; otherwise ask which one to use. Keep required headings and checklists in order, replace placeholders with release-specific content or `N/A`, and pass the finished body with `--body-file`.

## Find, create, or update the PR

```bash
gh pr list --head "$branch" --base "$base" --state all --limit 5 \
  --json number,state,isDraft,url,headRefOid,mergeCommit,headRepositoryOwner
gh pr create --draft --base "$base" --head "$branch" --title "$title" --body-file "$body_file"
gh pr view "$pr" --json body --jq .body   # read before editing; keep images and reviewer content
gh pr edit "$pr" --title "$title" --body-file "$body_file"
```

For a fork, run against the upstream repository with `--repo <upstream-owner>/<repo>` and qualify the head as `<fork-owner>:<branch>`; filter `gh pr list` results by `headRepositoryOwner.login`. Never convert an existing ready PR back to draft.

## Poll checks and merge state

One poll is two short commands. Repeat every 15 to 30 seconds until the wait deadline; if the host limits command duration, poll across several tool calls instead of one long loop.

```bash
gh pr view "$pr" --json state,isDraft,mergeable,mergeStateStatus,reviewDecision,headRefOid,autoMergeRequest,mergeCommit,statusCheckRollup,url
gh pr checks "$pr" --required
```

`gh pr checks` exits non-zero while checks are pending (8 in current `gh`) as well as on failure, so read its state column instead of treating the exit code as a failure. "no required checks reported" means the base has no required checks; rely on `statusCheckRollup` and `mergeStateStatus`.

| `mergeStateStatus` | Meaning | Action |
| --- | --- | --- |
| `CLEAN`, `HAS_HOOKS` | Mergeable | Merge |
| `UNSTABLE` | Mergeable, but non-required checks fail | Merge if policy allows and report the failures |
| `BEHIND` | Head is out of date with the base | `git fetch origin "$base" && git merge --no-edit "origin/$base"`, revalidate, push, poll again |
| `DIRTY` | Conflicts | Resolve per SKILL.md section 5, revalidate, push |
| `BLOCKED` | Review or required checks missing | `REVIEW_REQUIRED` or `CHANGES_REQUESTED` in `reviewDecision` is a human gate; otherwise keep polling pending checks and fix failed ones |
| `DRAFT` | PR is a draft | `gh pr ready "$pr"` |
| `UNKNOWN` | GitHub is still computing | Poll again |

Failed or stuck runs:

```bash
gh run list --branch "$branch" --limit 10 --json databaseId,name,status,conclusion,headSha
gh run view "$run_id" --log-failed
gh run rerun "$run_id" --failed   # once, only for infrastructure or flaky failures
```

## Merge and confirm

```bash
gh pr ready "$pr"
gh pr merge "$pr" --squash --match-head-commit "$validated_sha"   # use --merge or --rebase per repository convention
gh pr view "$pr" --json state,mergeCommit --jq '.state + " " + (.mergeCommit.oid // "")'
```

`--match-head-commit` makes GitHub refuse the merge if the head moved after validation. On a branch that requires a merge queue, `gh pr merge` enqueues the PR or enables auto-merge; keep polling. The PR is merged only when the last command prints `MERGED <sha>`.

Avoid `gh pr merge --delete-branch`, because it also switches the local checkout and fails in secondary worktrees. If repository convention deletes merged branches and `deleteBranchOnMerge` is false, run `git push origin --delete "$branch"` after the merge is confirmed.

## Sync the default branch

```bash
git fetch --prune origin
if git switch "$base" 2>/dev/null; then
  git merge --ff-only "origin/$base"
else
  git switch --detach "origin/$base"   # the base is checked out in another worktree
fi
```

If `--ff-only` fails, the local base has unique commits: keep them and report it.

## Tag and GitHub Release

```bash
git ls-remote --tags origin "refs/tags/$tag"   # must print nothing before tagging
gh release view "$tag" >/dev/null 2>&1 && echo "release exists"
git tag -a "$tag" -m "$name $tag" "$merge_sha"
git push origin "refs/tags/$tag"
gh release create "$tag" --verify-tag --title "$name $tag" --notes-file "$notes_file"   # add --prerelease and asset paths as needed
```

`--verify-tag` stops `gh` from creating a tag implicitly. Verify afterwards:

```bash
git ls-remote origin "refs/tags/$tag^{}"   # annotated tag: must equal the merge commit
gh release view "$tag" --json tagName,name,isDraft,isPrerelease,url,assets,publishedAt
```

For a lightweight tag there is no `^{}` line, and the `refs/tags/$tag` line is the commit itself.

## Read state after a timeout

| Step that timed out | Query before retrying |
| --- | --- |
| Push | `git ls-remote origin "refs/heads/$branch"` equals the local commit |
| PR creation | `gh pr list --head "$branch" --base "$base" --state all` |
| Merge | `gh pr view "$pr" --json state,mergeCommit` |
| Tag push | `git ls-remote --tags origin "refs/tags/$tag"` |
| Release creation | `gh release view "$tag"` |
