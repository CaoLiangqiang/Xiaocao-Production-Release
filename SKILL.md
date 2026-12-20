---
name: production-release
description: Execute production releases end to end across repositories and package ecosystems, from version selection, changelog, docs, and validation through release PR, CI, merge, tag, registry or hosting publication, consumer-side verification, and cleanup. Use when the user asks to release, publish a version, ship a release, cut or tag a version, create a GitHub Release, publish npm/PyPI/Cargo/container artifacts, prepare or check a release, resume an interrupted release, or says "版本发布", "发版", "发布新版本", or equivalent. Do not use for ordinary commit, push, or PR work unrelated to a release, or for Git explanations.
license: MIT
compatibility: Agent-neutral; works in any Agent Skills host such as Codex, Gemini CLI, Claude Code, or Kiro. Requires shell and network access, Git, and the hosting or registry credentials the target project already uses.
---

# Production Release

Own the release outcome instead of returning a checklist. Execute every safe, in-scope step with the tools the host provides, follow the target repository's existing release policy and automation, and continue until the requested stopping point is reached and verified. Do not hand routine commands back to the user, and do not ask them to invoke a separate Git publishing skill to finish the release.

## Stopping points

Match the request to one row. An explicit request to release, publish, or ship authorizes the repository's normal versioning, branch, commit, PR, merge, tag, registry, and release operations.

| Request | Work through | Done when |
| --- | --- | --- |
| Inspect, check, or dry-run a release | Read-only discovery and non-mutating checks | Plan and findings are reported; nothing changed |
| Prepare a release locally | Metadata updates and local gates | Validated release changes exist locally; nothing pushed |
| Prepare a release PR | Branch, commit, push, draft PR, CI | Draft PR is open with required checks green; not merged |
| Release, publish, ship, 发版 | The full workflow | Every check in section 7 passes |

For any other partial request, such as a draft hosting release, stop before the first merge, tag, or publication step the user did not ask for.

An explicit release request does not authorize unrelated repositories, paid services, destructive history rewrites, package unpublishing, or new legal or public-disclosure decisions.

## Operating rules

These rules apply to every step and every agent host.

- **Use host tools generically.** Use the shell, file, and hosting tools the host provides. Prefer a hosting integration (connector, MCP server, or API tool) for PR and release operations, local Git for branches, commits, tags, and pushes, and a provider CLI such as `gh` or `glab` only when the integration is missing or insufficient. One working path is enough.
- **Stay non-interactive.** Never open an editor, pager, or prompt the agent cannot answer. Disable them in the host shell's syntax (for example `GIT_TERMINAL_PROMPT=0`, `GH_PROMPT_DISABLED=1`, `GIT_PAGER=cat`), pass messages with `-m` or `--no-edit`, and pass multi-line PR bodies and release notes through temporary files.
- **Bound every wait.** Poll CI, merge queues, and registries in short calls with a hard deadline, by default 15 minutes per wait. Never run unbounded watch commands such as `gh pr checks --watch` or `gh run watch`. Reaching the deadline means unknown state, not failure: inspect queued or stuck runs, rerun once if safe, then report.
- **Query before retrying.** After a timeout or ambiguous response from a remote, hosting provider, or registry, read the external state first so a step that already succeeded is not repeated.
- **Retry only with new evidence.** Fix the first root cause, rerun the failed check, then rerun the required set. If the same failure repeats twice with no new evidence, treat it as a blocker.
- **Keep scope exact.** The changes that are reviewed, staged, packaged, and published are the same set. Preserve unrelated worktree changes, existing stashes, and external state.
- **Never fake a pass.** Do not skip or weaken tests, disable rules, use `--no-verify`, or reinterpret a failed required gate as success. Force-push, `reset --hard`, and history rewrites need explicit user approval (section 9).
- **Keep artifacts neutral.** Do not put agent or tool branding in branch names, commits, PRs, tags, or release notes unless repository convention requires it. Use repository-relative paths, never local absolute paths.
- **Report as you go.** Post the plan before the first mutation, then a one-line update with each durable identifier or URL as it is created: branch, commit, PR, tag, release, package version, or image digest. Do not stop for non-blocking preferences.

## 1. Discover the release system

Batch independent read-only queries. Stop discovering once scope, version sources, delivery channels, gates, and review path are known.

1. Read repository instructions such as `AGENTS.md`, contribution guides, release docs, CI workflows, and PR templates.
2. Record the starting state so it can be restored: current branch and HEAD, worktree path, staged, unstaged, and untracked changes, existing stashes, and commits not yet on the remote default branch.
3. Inspect remotes, the default branch, tags, hosting authentication, branch protection or rulesets, allowed merge methods, and required checks.
4. Detect the project layout, monorepo boundaries, package managers, lockfiles, language versions, and generated artifacts.
5. Locate every authoritative version source: manifests, lockfiles, source constants, schemas, docs, examples, badges, and changelog.
6. Identify delivery surfaces and their automation: hosting releases, npm, PyPI, crates.io, container registries, binaries, installers, app stores, trusted publishers, and signing.
7. Determine the release scope: unreleased commits since the last release tag plus intended worktree changes. If ownership of a change is ambiguous, isolate the known release changes and ask only when it cannot be decided safely.

Before the first mutation, report the plan in this shape, then continue without waiting unless section 9 names a gate:

```text
Release plan
- Scope: <packages or paths>, <base>@<short sha>, <n> unreleased commits
- Version: <current> -> <next> (<reason>)
- Channels: <hosting release, registries, images>
- Review path: <head branch> -> PR to <base> -> <merge method>
- Checks: <commands derived from the repository>
- Stop at: <stopping point>
```

## 2. Determine the version

Choose the version in this order:

1. An explicit user-provided version.
2. Repository-managed versioning such as Changesets, release-please, semantic-release, Cargo workspace policy, or conventional commits.
3. SemVer inferred from the release diff:
   - `patch`: backward-compatible fixes, packaging fixes, and small maintenance changes.
   - `minor`: backward-compatible user-visible features.
   - `major`: incompatible public behavior, API, schema, CLI, or migration changes.

An inferred major release, an unclear pre-release or stable-channel transition, and a version that conflicts with repository policy are section 9 gates. Do not ask for a clear patch or minor version merely because the user omitted the number.

## 3. Prepare release metadata

Update every version source in one change. A manifest-only version command may miss source constants, docs, and badges. Maintain as applicable:

- package and workspace manifests and lockfiles;
- source and runtime version constants;
- changelog entries with the actual release date;
- compatibility, migration, upgrade, and deprecation notes;
- README installation examples and supported-version statements;
- package repository, issue tracker, license, executable, file-list, and publish metadata;
- release notes written from the actual diff and user impact.

Do not select a new license, make a private repository public, or expose previously private source without explicit informed consent.

## 4. Run proportional quality gates

Derive commands from repository instructions, manifests, task runners, and CI. Install dependencies from lockfiles with the project's package manager and do not upgrade unrelated dependencies. Run the repository's required checks plus the release checks that apply to the artifacts being shipped:

- formatting, linting, type checking, and unit, integration, and end-to-end tests;
- builds for supported runtimes or platforms;
- dependency and supply-chain audit;
- package dry run with exact file-list inspection;
- secret scan of the release diff and the packaged artifact;
- isolated install of the built artifact, version or help output, and a representative smoke test;
- workflow and configuration syntax.

If no trustworthy command exists for a relevant check, report it as unverified with the reason instead of inventing one. Use temporary homes, registries, projects, and credentials, and never mutate real user data unless the user chose a live test. Clean up isolated OS state created by smoke tests—such as temporary preference domains, caches, app-data folders, and helper processes—immediately after each run instead of leaving residue outside the repository. Fix safe release defects with the smallest correct change. Ask only when a fix needs a product or compatibility decision.

Tie validation evidence to the tested commit SHA or to the exact candidate changes tested before committing. Record the check, relevant environment, and observed result. Link CI runs or test reports for that candidate when available. Distinguish passed, failed, and unrun checks.

## 5. Publish through reviewed Git history

Follow the repository's own workflow when it defines one. Otherwise:

1. **Branch.** Fetch the remote default branch. Keep the current non-default branch if it contains only release work, and reconcile it with the fresh default branch per repository policy. Otherwise create a release branch from the latest remote default branch. Use the user's branch name, then repository convention, then a concise name such as `release/v1.4.0`. If a generated name already exists with unrelated content, add a short suffix.
2. **Stage and commit.** Stage only intended files and inspect the full staged diff. Use the user's message if it meets repository requirements, or derive the message from the diff. Follow the repository's commit format and any conventions its release automation reads. Use broad staging such as `git add -A` only when the entire worktree is confirmed in scope. Recheck status after formatters, generators, or builds run so the pushed commit is exactly the validated one. A failing commit hook is a failed gate.
3. **Push.** Push to the release remote and required mirrors, set upstream tracking, and confirm the remote head equals the validated local commit. Classify rejections:
   - unrelated branch with the same name: choose a new branch name;
   - same release branch with new remote commits: integrate, revalidate, and push again;
   - transient network or provider error: retry briefly within the bounded-wait rule;
   - missing authentication or permission: human gate.
4. **PR.** Look up existing PRs for the same head and base, including merged and closed ones, before creating anything. Update a matching open PR in place without changing its draft or ready state and without deleting existing body content such as images. If a matching PR already merged the release commit, continue at section 6. Otherwise create a draft PR. Fill the repository PR template when one exists; otherwise explain why first, then what changed, user impact, the root cause for defect fixes, release and safety boundaries, validation evidence, and known limitations. The title summarizes the complete release diff.
5. **CI.** Wait for required checks under the bounded-wait rule. Add CI evidence for the tested commit to the PR or equivalent review as it becomes available. Read failed logs, reproduce locally when possible, fix, and push a follow-up commit instead of rewriting the pushed branch history.
6. **Merge.** Mark the PR ready and merge only when required checks pass and policy allows. Use the repository's merge method and pin the validated head commit when the tool supports it. If the base moved, update the branch, revalidate, and wait again. A queued, auto-merge-enabled, or still-open PR is not merged: poll until the PR state is merged and a merge commit exists. Do not merge when review policy requires another human approval.
7. **Sync.** Fast-forward the local default branch to the merge commit. If the default branch is checked out in another worktree, detach at the remote default branch instead. If the local default branch has unique commits, keep them and report it. Restore any unrelated changes that were set aside.

Use a concise commit subject. When the changes need explanation, describe why they were made, what changed, and any material impact. Include confirmed issue, requirement, or PR references when available and appropriate for the audience. Prefer a linked test report for the candidate. When repository policy permits local evidence, record the actual command and result.

On Gerrit, let the repository's `commit-msg` hook generate or maintain a required `Change-Id`. Use `git commit -s` when the repository requires `Signed-off-by`. Check the resulting commit message and required trailers before pushing.

Resolve conflicts only when the intended result is clear from repository evidence: keep current default-branch behavior and the release intent, never take a whole file from one side, and regenerate lockfiles and generated files with repository tools. Otherwise keep the work recoverable, list the conflicted files, and request one decision.

For GitHub commands, PR states, and fork handling, read [references/github.md](references/github.md). On GitLab or other hosts, apply the same semantics with the provider's tools; a merge request is a PR.

## 6. Publish artifacts

- If repository automation creates tags, releases, or registry uploads (for example release-please, semantic-release, Changesets, or tag-triggered workflows), trigger or wait for it instead of repeating its steps by hand.
- Otherwise create the tag only after the release commit is on the default branch: an annotated or repository-standard signed tag on the merge commit, pushed by itself. The tag version must match every manifest and the runtime version output.
- Never reuse, move, overwrite, or force-update a published version or tag. Check the registry and remote tags immediately before publishing.
- Prefer tokenless trusted publishing (OIDC) where the registry supports it. Once it is configured, do not publish locally or keep long-lived write tokens, and never add credentials to files or hosting secrets.
- When a release spans several repositories or packages, release upstream first and confirm it is merged and installable before releasing dependents.
- Hosting releases: write notes from the verified diff, attach required artifacts and checksums, and mark pre-releases correctly.
- First publication: complete package name, owner, license, visibility, 2FA, and trusted-publisher setup. Finish every step that needs no human authentication first, then resume immediately after the user authenticates.

Read [references/registries.md](references/registries.md) for npm, PyPI, Cargo, and container commands, and [references/github.md](references/github.md) for tags and GitHub Releases. For other ecosystems, follow repository-native automation with the same immutable-version, least-privilege, artifact-inspection, and consumer-verification rules.

## 7. Verify the delivered release

A successful upload response is not completion. Verify from the consumer side:

1. Registry metadata shows the expected name, version, channel or dist-tag, license, owner, and source repository.
2. The immutable tag points to the merged release commit.
3. The hosting release has the intended visibility, is not a draft, and has accurate notes and assets.
4. A fresh environment installs or pulls from the real registry without local paths or warm caches. Registries and CDNs can lag, so retry under the bounded-wait rule before calling it a failure.
5. The installed artifact reports the expected version and passes a representative smoke test.
6. Provenance, signatures, checksums, and image digests are present when expected.
7. The default branch and the required release workflows are green.

Run a final residue audit and cleanup before calling the release complete:

- **Repository and ignored outputs:** Check `git status --short --ignored`, not only `git status --short`, so `.gitignore`-d build outputs, verification screenshots, old test bundles, tarballs, temporary credentials, and dependency directories created by the release do not stay behind. Leave the default branch synchronized and the user's unrelated changes as they were found.
- **OS temp, preference, cache, and process state:** Inspect temp folders (`/tmp`, `$TMPDIR`, OS user temp dirs), isolated preference/config stores (for example macOS `~/Library/Preferences/*.plist` purged via `defaults delete <domain>` plus file removal so `cfprefsd` drops cached domains, XDG config/cache/state dirs, or Windows AppData/Registry test keys), and running helper or test processes. Guard live production apps and real user configs explicitly, and verify they remain intact after cleanup.
- **Merged branches and temporary worktrees:** Remove temporary worktrees created for the release and delete only proven-merged release or temporary local branches with safe `git branch -d` (never `-D` without explicit approval).
- **Session scratch and rollback backups:** Separate durable archived deliverables (committed docs/reports, release assets) from disposable process scratch and rollback snapshots. Do not silently delete rollback backups or host scratch directories that may back chat previews; audit read-only with exact counts and sizes, confirm scope with the user, then delete and verify zero unintended leftovers.

## 8. Resume an interrupted release

When an earlier run stopped, timed out, or lost context, rebuild state from external systems instead of memory, in delivery order: release branch and its remote head, PR state and merge commit, remote tag, hosting release, registry version, consumer install. Report the reconstructed state, continue from the first stage that is missing or failed, and never repeat a stage whose effect already exists.

## 9. Human gates and blockers

This is the complete list of reasons to stop and ask the user. Request user action only for:

- login, browser approval, 2FA, CAPTCHA, hardware keys, or inaccessible signing keys;
- first remote-repository creation or selection when no release remote is configured, including owner, name, and visibility;
- first-time public visibility or license decisions, after explaining the irreversible exposure;
- paid operations or new external accounts;
- destructive unpublish, package transfer, force-push, tag replacement, or history rewrite;
- an inferred major version, an unclear pre-release or stable-channel transition, or a version that conflicts with repository policy;
- mandatory human review enforced by policy;
- product, release-scope, conflict-resolution, or template choices that repository evidence cannot settle.

When blocked, state the completed work, the one concrete action the user must take, and what will resume afterward. Never ask the user to send passwords, tokens, recovery codes, or one-time codes in chat.

## 10. Final handoff

Lead with whether the release is complete, in this shape:

```text
Release <complete | blocked | stopped at <stage>>: <name> <version>
- Channels: <registry and hosting URLs>
- Git: <branch> -> PR <url> -> merge <sha>; tag <tag>
- Artifacts: <files, platforms, digests>
- Validation: <checks run; unverified items with reasons>
- Publishing: <trusted publishing or credential model>
- Follow-ups: <owner decisions or known limitations, or none>
- Repository: <branch, sync state, restored local changes>
- Cleanup: <removed temp, ignored, OS-state, and branch/worktree scope; verified remaining backups or none>
```

Do not call a release complete while a required registry, tag, release page, workflow, or consumer-side verification is pending.
