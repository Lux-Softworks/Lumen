#!/usr/bin/env bash
set -euo pipefail

readonly figures_directory="$(cd "$(dirname "$0")" && pwd)"
readonly output_directory="${figures_directory}/out"
readonly chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
readonly width=1320
readonly height=2868

mkdir -p "${output_directory}"

for page in "${figures_directory}"/figure-*.html; do
  name="$(basename "${page}" .html)"
  final="${output_directory}/${name}.png"

  "${chrome}" --headless=new --disable-gpu --hide-scrollbars \
    --force-device-scale-factor=1 \
    --window-size="${width},${height}" \
    --screenshot="${final}" "file://${page}" >/dev/null 2>&1

  echo "${final} $(sips -g pixelWidth -g pixelHeight -g hasAlpha "${final}" | tail -3 | awk '{printf "%s ", $2}')"
done
