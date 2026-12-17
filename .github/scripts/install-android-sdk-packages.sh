#!/usr/bin/env bash
# Installs Android SDK packages (for example "ndk;28.2.13676358"), retrying failed downloads.
# sdkmanager doesn't retry, and Google's servers sometimes return a truncated archive, which fails
# the job with "Archive is not a ZIP archive" or "Error on ZipFile unknown archive".
set -euo pipefail

if [[ $# -eq 0 ]]; then
    echo "Usage: $0 <package>..." >&2
    exit 2
fi

sdkmanager="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
attempts=3

for attempt in $(seq 1 "$attempts"); do
    if echo "y" | "$sdkmanager" --install "$@"; then
        missing=()
        for package in "$@"; do
            # Package "a;b;c" installs to $ANDROID_HOME/a/b/c, which contains source.properties.
            if [[ ! -f "$ANDROID_HOME/${package//;//}/source.properties" ]]; then
                missing+=("$package")
            fi
        done
        if [[ ${#missing[@]} -eq 0 ]]; then
            exit 0
        fi
        echo "::warning::sdkmanager succeeded but didn't install: ${missing[*]}"
    fi

    if [[ "$attempt" -lt "$attempts" ]]; then
        delay=$((attempt * 15))
        echo "::warning::Android SDK package install failed (attempt $attempt of $attempts); retrying in ${delay}s."
        sleep "$delay"
    fi
done

echo "::error::Couldn't install Android SDK packages after $attempts attempts: $*"
exit 1
