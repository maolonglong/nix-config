set -euo pipefail
while read -r repo names; do
  wanted=()
  for name in $names; do
    path="$HOME/.agents/skills/$name"
    if [[ -e "$path" || -L "$path" ]]; then
      [[ "$1" == upgrade ]] || continue
      # Preserve local skills and installations from other sources.
      jq -e --arg name "$name" --arg repo "$repo" \
        '.skills[$name].source == $repo and .skills[$name].sourceType == "github"' \
        "${XDG_STATE_HOME:-$HOME/.local/state}/skills/.skill-lock.json" >/dev/null || {
        echo "Skipping unmanaged skill: $name" >&2
        continue
      }
    fi
    wanted+=("$name")
  done
  if (( ${#wanted[@]} )); then
    npx --yes skills@1.11.0 add "$repo" -g -a codex -s "${wanted[@]}" -y --no-telemetry </dev/null
  fi
done < home/base/skills.txt
