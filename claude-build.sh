#!/usr/bin/env bash
# Build (and optionally install) the local "Claude" variant com.leanbitlab.ltvL.claude.
#   ./claude-build.sh            test + build the arm64 release APK
#   ./claude-build.sh install    ... + adb install on the Shield
# Update from upstream: git fetch upstream && git merge upstream/master
# Signing key lives outside the repo: ~/.config/ltvlauncher-claude/{claude.jks,keystore.env}
# (back it up: a new key means uninstalling the app and losing its settings).
set -euo pipefail
cd "$(dirname "$0")"

KEYS="${LTV_KEYS:-$HOME/.config/ltvlauncher-claude}"
CACHE="${LTV_CACHE:-$HOME/.cache/ltvlauncher-build}"
SHIELD="${SHIELD:-$(cat "$KEYS/shield" 2>/dev/null || true)}"   # adb host:port
IMAGE=ltvlauncher-claude-build

[ -f "$KEYS/keystore.env" ] || { echo "missing $KEYS/keystore.env" >&2; exit 1; }
mkdir -p "$CACHE/gradle" "$CACHE/pub"
docker build -q -t "$IMAGE" claude >/dev/null

# Newest upstream commit contained in this build, shown in the settings panel
BASE=$(git merge-base HEAD upstream/master)
DEFINES="--dart-define=CLAUDE_BUILD_TIME=$(date +%s) \
--dart-define=CLAUDE_UPSTREAM_TIME=$(git log -1 --format=%ct "$BASE") \
--dart-define=CLAUDE_UPSTREAM_COMMIT=$(git log -1 --format=%h "$BASE")"

echo "building in container ltv-build, log: $PWD/build_log.txt"
rc=0
docker run --rm --name ltv-build --memory="${LTV_BUILD_MEM:-6g}" --env-file "$KEYS/keystore.env" \
    -e DEFINES="$DEFINES" -e HOST="$(id -u):$(id -g)" -e PUB_CACHE=/pub -e TZ=Europe/Berlin \
    -v "$PWD":/src -v "$KEYS":/keys:ro -v "$CACHE/gradle":/root/.gradle -v "$CACHE/pub":/pub -w /src "$IMAGE" bash -c '
        trap "chown -R $HOST /src /root/.gradle /pub" EXIT
        set -e
        git config --global --add safe.directory "*"
        # Only the package versions and hashes of the committed lockfile
        flutter pub get --enforce-lockfile
        dart run build_runner build --delete-conflicting-outputs
        dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
        flutter test
        flutter build apk --release --split-per-abi --target-platform=android-arm64 $DEFINES
    ' > build_log.txt 2>&1 || rc=$?
[ "$rc" = 0 ] || { tail -40 build_log.txt; echo "BUILD FAILED ($rc)" >&2; exit "$rc"; }

APK=build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
# The launcher must not be able to phone home: refuse any APK that gained internet access (e.g. by an upstream merge)
PERMS=$(docker run --rm -v "$PWD":/src:ro -w /src "$IMAGE" bash -c \
    '"$(ls -d "$ANDROID_HOME"/build-tools/* | tail -1)/aapt2" dump permissions "$1"' _ "$APK")
echo "$PERMS"
grep -q '^package: com.leanbitlab.ltvL.claude' <<<"$PERMS" || { echo "could not read the permissions" >&2; exit 1; }
if grep -q 'android.permission.INTERNET' <<<"$PERMS"; then
    echo "REFUSED: the APK requests android.permission.INTERNET" >&2; exit 1
fi
ls -l "$APK"

if [ "${1:-}" = install ]; then
    [ -n "$SHIELD" ] || { echo "set SHIELD or $KEYS/shield" >&2; exit 1; }
    adb connect "$SHIELD" >/dev/null
    adb -s "$SHIELD" install -r "$APK"
fi
