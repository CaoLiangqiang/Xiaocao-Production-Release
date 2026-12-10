# Registry reference

Read only the section for the ecosystems being released. Prefer the repository's own scripts and CI jobs when they cover a step; use these commands to fill gaps and to verify. Run consumer checks in a fresh temporary directory (`tmp="$(mktemp -d)"`) with an empty cache, and remove it afterwards.

Registries and CDNs can take a few minutes to show a new version. Retry reads under the bounded-wait rule before treating a missing version as a failure, and never publish again because a read lagged.

## npm

Before publishing:

```bash
npm view "$pkg@$version" version   # E404 "No match found" means the version is free
npm pack --dry-run --json          # inspect files, size, name, and version
npm publish --dry-run
```

Prefer npm trusted publishing: register the CI workflow as the package's trusted publisher, grant the job `id-token: write`, and publish only from that workflow. Provenance is generated automatically. Publish with the intended dist-tag (`--tag next` for pre-releases) so `latest` does not move by accident.

After publishing:

```bash
npm view "$pkg@$version" name version license repository.url --json
npm view "$pkg" dist-tags --json
npm owner ls "$pkg"
cd "$tmp" && npm init -y >/dev/null
npm install --no-audit --no-fund --cache "$tmp/.npm-cache" "$pkg@$version"
npm audit signatures   # registry signatures and provenance attestations
```

Run the package's executable from `node_modules/.bin/` (`.cmd` on Windows) with `--version`, or import it in a one-line script, as the smoke test.

## PyPI

Before publishing:

```bash
curl -fsS "https://pypi.org/pypi/$name/$version/json" >/dev/null && echo "already published"   # HTTP 404 means free
python -m build                 # sdist and wheel into dist/
python -m twine check dist/*
tar -tzf dist/*.tar.gz          # inspect sdist contents
python -m zipfile -l dist/*.whl # inspect wheel contents
```

Prefer PyPI trusted publishing from CI with `pypa/gh-action-pypi-publish` and `id-token: write`. Publish to TestPyPI first only when the repository already does so.

After publishing:

```bash
curl -fsS "https://pypi.org/pypi/$name/$version/json"   # check info.version, license fields, project_urls
python -m venv "$tmp/venv"
"$tmp/venv/bin/python" -m pip install --no-cache-dir "$name==$version"   # Windows: "$tmp/venv/Scripts/python"
"$tmp/venv/bin/python" -c "import importlib.metadata as m; print(m.version('$name'))"
```

## Cargo

Before publishing:

```bash
curl -fsS -A "release-check" "https://crates.io/api/v1/crates/$crate/$version" >/dev/null && echo "already published"   # HTTP 404 means free
cargo package --list
cargo publish --dry-run
```

crates.io rejects requests without a User-Agent, so keep `-A`. Publish workspace crates in dependency order; `cargo publish` waits for each crate to reach the index. Prefer crates.io trusted publishing when the repository has it configured.

After publishing:

```bash
export CARGO_HOME="$tmp/cargo-home"
cargo new --quiet "$tmp/check" && cd "$tmp/check"
cargo add "$crate@=$version" && cargo build
cargo install "$crate" --version "$version" --root "$tmp/bin"   # binary crates only; then run "$tmp/bin/bin/<name>" --version
```

## Containers

Before publishing:

```bash
docker buildx imagetools inspect "$image:$version" >/dev/null 2>&1 && echo "tag exists"
```

Build from the release commit and push the immutable version tag together with the intended moving tag:

```bash
docker buildx build --push \
  --tag "$image:$version" --tag "$image:$moving_tag" \
  --label org.opencontainers.image.version="$version" \
  --label org.opencontainers.image.revision="$merge_sha" \
  --label org.opencontainers.image.source="$repo_url" .
docker buildx imagetools inspect "$image:$version"   # record the Digest line
```

Add `--platform` with the platforms the repository supports. After publishing, verify by digest:

```bash
docker pull "$image@$digest"
docker run --rm "$image@$digest" --version   # or the image's documented smoke command
gh attestation verify "oci://$image@$digest" --owner "$owner"   # when GitHub attestations are configured (recent gh)
```

When images are signed with cosign, run `cosign verify "$image@$digest"` with the identity flags the repository documents.

## Go modules

A pushed `vX.Y.Z` tag is the release. Verify through the public proxy from a clean module cache:

```bash
GOPROXY=https://proxy.golang.org GOMODCACHE="$tmp/mod" go list -m -json "$module@$version"
```
