#!/usr/bin/env bash
set -euo pipefail

base="$(
python3 - <<'PY'
from pathlib import Path
import re

text = Path("nimformers.nimble").read_text(encoding="utf-8")
match = re.search(r'^\s*version\s*=\s*"([^"]+)"', text, re.MULTILINE)
if not match:
    raise SystemExit("Missing version in nimformers.nimble")
print(match.group(1))
PY
)"
[[ "$base" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
    echo "Expected a numeric Nimble version (major.minor.patch): $base" >&2
    exit 1
}
# Every run publishes its own patch number; nimformers.nimble owns major.minor.
run="${GITHUB_RUN_NUMBER:?Missing GITHUB_RUN_NUMBER}"
tag="${base%.*}.${run}"
image="ghcr.io/${GITHUB_REPOSITORY,,}"

# Keep already published versions immutable, including on later pushes to main.
if gh release view "$tag" --repo "$GITHUB_REPOSITORY" >/dev/null 2>&1; then
    echo "Version $tag is already published."
    exit 0
fi

for target in linux-x86_64 macos-x86_64 macos-arm64 nimble; do
    test -s "dist/nimformers-$tag-$target.tar.gz"
done
(cd dist && sha256sum ./*.tar.gz > SHA256SUMS)
mkdir dist/linux
tar -xzf dist/*-linux-x86_64.tar.gz -C dist/linux --strip-components=1
docker build -f ci/Dockerfile -t "$image:$tag" \
    --label "org.opencontainers.image.revision=$GITHUB_SHA" \
    --label "org.opencontainers.image.version=$tag" \
    --label "org.opencontainers.image.title=$tag" dist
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
- Native bundles for Linux x86-64, macOS Intel and Apple Silicon include the library, C header, worker and both Spectron executables.
- For Nimble, extract the \`-nimble.tar.gz\` asset and run \`nimble install\` inside it. The BybyLang runtime is included.
- Linux container: \`docker run --rm $image:$tag --help\`.
- Model weights, tokenizers and datasets are separate. Verify downloads using \`SHA256SUMS\`.
EOF

gh release create "$tag" dist/*.tar.gz dist/SHA256SUMS \
    --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --title "$tag" \
    --notes-file "$RUNNER_TEMP/notes.md" --latest="$latest"
