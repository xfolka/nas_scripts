#!/bin/bash
set -euo pipefail

# Check for root/sudo
if [[ $EUID -ne 0 ]]; then
  echo "Please run this script as root (using sudo)."
  exit 1
fi

BASE="/share/data/files"

# epoch -> human
epoch_to_human() {
  local e="$1"
  if date -d @0 >/dev/null 2>&1; then
    date -d @"$e" '+%Y-%m-%d %H:%M:%S'    # GNU date
  else
    date -r "$e" '+%Y-%m-%d %H:%M:%S'     # BSD/macOS date
  fi
}

# newest mtime (epoch) anywhere under $1; falls back to the dir itself
newest_mtime_epoch() {
  dir=$1

  # Prefer GNU find if available (fast, reliable)
  if command -v gfind >/dev/null 2>&1 && gfind --version >/dev/null 2>&1; then
    # Homebrew/ports often install GNU find as gfind
    e=$(gfind "$dir" \( -type f -o -type d \) -printf '%T@\n' 2>/dev/null | sort -nr | head -1)
    [ -n "$e" ] && echo "${e%.*}" && return 0
  elif find --version >/dev/null 2>&1; then
    e=$(find "$dir" \( -type f -o -type d \) -printf '%T@\n' 2>/dev/null | sort -nr | head -1)
    [ -n "$e" ] && echo "${e%.*}" && return 0
  fi

  # Portable fallback: walk entries and take max(stat mtime)
  max=0
  # Use -print0 to be safe with any names; include files and dirs
  while IFS= read -r -d '' p; do
    if stat -c %Y "$p" >/dev/null 2>&1; then
      t=$(stat -c %Y "$p")
    elif stat -f %m "$p" >/dev/null 2>&1; then
      t=$(stat -f %m "$p")
    else
      t=0
    fi
    [ "$t" -gt "$max" ] && max="$t"
  done < <(find "$dir" \( -type f -o -type d \) -print0 2>/dev/null)

  # If tree was empty/unreadable, use the directory's own mtime
  if [ "$max" -eq 0 ]; then
    if stat -c %Y "$dir" >/dev/null 2>&1; then
      max=$(stat -c %Y "$dir")
    else
      max=$(stat -f %m "$dir")
    fi
  fi
  echo "$max"
}

# Calculate disk usage per user (in MB), newest mtime, sort by size desc
for dir in "$BASE"/*; do
  if [ -d "$dir" ]; then
    user=$(basename "$dir")

    # Size in MB (keep your bc approach)
    size_kb=$(du -s -- "$dir" | awk '{print $1}')
    size_mb=$(echo "scale=2; ${size_kb:-0}/1024" | bc)

    # Last updated
    epoch=$(newest_mtime_epoch "$dir")
    last_updated=$(epoch_to_human "$epoch")

    # Keep the output format simple (two fields + text), sort by 2nd field numeric
    printf "%s %s %s\n" "$user" "$size_mb" "$last_updated"
  fi
done | sort -k2,2nr | awk '{ printf "%-20s %10s MB   %s\n", $1, $2, substr($0, index($0,$3)) }'

