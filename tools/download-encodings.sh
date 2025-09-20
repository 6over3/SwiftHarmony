#!/usr/bin/env bash
#
# Downloads the latest tiktoken encodings from OpenAI's blob storage
# and updates the expected hashes in TikToken.swift.
#
# Usage: ./download-encodings.sh [output_dir]
#
# If output_dir is not specified, files are downloaded to
# Sources/SwiftHarmony/Resources/

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
OUTPUT_DIR="${1:-$PROJECT_ROOT/Sources/SwiftHarmony/Resources}"
TIKTOKEN_SWIFT="$PROJECT_ROOT/Sources/SwiftHarmony/TikToken.swift"

BASE_URL="https://openaipublic.blob.core.windows.net/encodings"

mkdir -p "$OUTPUT_DIR"

echo "Downloading encodings to: $OUTPUT_DIR"
echo

compute_hash() {
  local file="$1"
  if command -v shasum &> /dev/null; then
    shasum -a 256 "$file" | cut -d' ' -f1
  elif command -v sha256sum &> /dev/null; then
    sha256sum "$file" | cut -d' ' -f1
  else
    echo "Error: No SHA256 tool found" >&2
    exit 1
  fi
}

download_encoding() {
  local name="$1"
  local url="$BASE_URL/$name"
  local output="$OUTPUT_DIR/$name"

  echo "Downloading $name..."

  if curl -fSL --progress-bar "$url" -o "$output"; then
    local hash
    hash=$(compute_hash "$output")
    local size
    size=$(wc -c < "$output" | tr -d ' ')
    echo "  Size: $size bytes"
    echo "  SHA256: $hash"
    echo "$hash"
  else
    echo "  Failed to download $name" >&2
    exit 1
  fi
}

# Download encodings
echo "=== o200k_base.tiktoken ==="
O200K_HASH=$(download_encoding "o200k_base.tiktoken" | tail -1)
echo

echo "=== cl100k_base.tiktoken ==="
CL100K_HASH=$(download_encoding "cl100k_base.tiktoken" | tail -1)
echo

# Update hashes in TikToken.swift
echo "Updating hashes in TikToken.swift..."

if [[ ! -f "$TIKTOKEN_SWIFT" ]]; then
  echo "Error: TikToken.swift not found at $TIKTOKEN_SWIFT"
  exit 1
fi

# Create a temporary file for the updated content
TEMP_FILE=$(mktemp)
trap "rm -f $TEMP_FILE" EXIT

awk -v o200k="$O200K_HASH" -v cl100k="$CL100K_HASH" '
  /case \.o200kBase, \.o200kHarmony:/ && in_expected_hash {
    print
    getline
    sub(/return "[a-f0-9]{64}"/, "return \"" o200k "\"")
    print
    next
  }
  /case \.cl100kBase:/ && in_expected_hash {
    print
    getline
    sub(/return "[a-f0-9]{64}"/, "return \"" cl100k "\"")
    print
    next
  }
  /private var expectedHash: String/ {
    in_expected_hash = 1
  }
  /^  }$/ && in_expected_hash {
    in_expected_hash = 0
  }
  { print }
' "$TIKTOKEN_SWIFT" > "$TEMP_FILE"

mv "$TEMP_FILE" "$TIKTOKEN_SWIFT"

echo "  Updated o200k_base hash: $O200K_HASH"
echo "  Updated cl100k_base hash: $CL100K_HASH"
echo
echo "Done."
