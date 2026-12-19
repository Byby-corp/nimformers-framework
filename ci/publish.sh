#!/usr/bin/env bash
set -euo pipefail

tag="ci-${GITHUB_RUN_NUMBER}"
image="ghcr.io/${GITHUB_REPOSITORY,,}"
subject=$(git log -1 --format=%s "$GITHUB_SHA")
title="CI #${GITHUB_RUN_NUMBER} · ${subject:0:180}"

# A rerun keeps its run number. Never replace a published release.
if gh release view "$tag" --repo "$GITHUB_REPOSITORY" >/dev/null 2>&1; then
    test "$(gh api "repos/$GITHUB_REPOSITORY/commits/$tag" --jq .sha)" = "$GITHUB_SHA"
    echo "$tag already published for $GITHUB_SHA"
    exit 0
fi

for target in linux-x86_64 macos-x86_64 macos-arm64 nimble; do
    test -s dist/*-"$tag"-"$target".tar.gz
done
(cd dist && sha256sum ./*.tar.gz > SHA256SUMS)
mkdir dist/linux
tar -xzf dist/*-linux-x86_64.tar.gz -C dist/linux --strip-components=1
docker build -f ci/Dockerfile -t "$image:$tag" \
    --label "org.opencontainers.image.revision=$GITHUB_SHA" \
    --label "org.opencontainers.image.version=$tag" \
    --label "org.opencontainers.image.title=$title" dist
docker run --rm "$image:$tag" --help
docker run --rm --entrypoint spectron-train "$image:$tag" --help
printf '%s' "$GH_TOKEN" | docker login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
docker push "$image:$tag"

# Finishing an older build must not move latest away from a newer commit.
latest=false
if [[ "$(gh api "repos/$GITHUB_REPOSITORY/commits/main" --jq .sha)" == "$GITHUB_SHA" ]]; then
    docker tag "$image:$tag" "$image:latest"
    docker push "$image:latest"
    latest=true
fi

cat > "$RUNNER_TEMP/notes.md" <<EOF
Built from [${GITHUB_SHA:0:12}]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/commit/$GITHUB_SHA) by [CI #$GITHUB_RUN_NUMBER]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID).

- Native bundles for Linux x86-64, macOS Intel and Apple Silicon include the library, C header, worker and both Spectron executables.
- For Nimble, extract the \`-nimble.tar.gz\` asset and run \`nimble install\` inside it. The BybyLang runtime is included.
- Linux container: \`docker run --rm $image:$tag --help\`.
- Model weights, tokenizers and datasets are separate. Verify downloads using \`SHA256SUMS\`.
EOF

gh release create "$tag" dist/*.tar.gz dist/SHA256SUMS \
    --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --title "$title" \
    --notes-file "$RUNNER_TEMP/notes.md" --latest="$latest"
