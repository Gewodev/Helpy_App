#!/bin/sh
set -eu

# SwiftPM's binary targets do not place ML Kit's models in the Runner bundle.
release_url=https://github.com/d-date/google-mlkit-swiftpm/releases/download/9.0.3
destination="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"
staging=$(mktemp -d "${TARGET_TEMP_DIR}/mlkit.XXXXXX")
trap 'rm -rf "$staging"' EXIT

download_bundle() {
  bundle="$1.bundle"
  archive="$staging/$bundle.zip"
  curl --fail --location --retry 3 --silent --show-error "$release_url/$bundle.zip" --output "$archive"
  printf '%s  %s\n' "$2" "$archive" | shasum -a 256 -c -
  unzip -q "$archive" "$bundle/*" -d "$staging"
}

download_bundle LatinOCRResources c790283599f67708c06fd93de61d96823ce2ad984ad00bfda5922afda0861758
download_bundle MLKitImageLabelingResources f9fa3a12e9bff7da3e23d42a3743cca34c318b4ad442be9f5232c659d7c32c7f
download_bundle MLKitObjectDetectionCommonResources f70c1c8357c6a4a84e9b40d0bfdc1082be06b6b09f99e1ad7a5de4376a9a5990

mkdir -p "$destination"
for bundle_path in "$staging"/*.bundle; do
  ditto "$bundle_path" "$destination/${bundle_path##*/}"
done
