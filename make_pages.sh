#!/usr/bin/env bash
# Usage: make_pages.sh [list.txt] [speakers.yml]
# Reads "Name, University" lines and
#   1. creates lastname.md (lowercase) for each person (existing files are not overwritten)
#   2. writes all speakers to one YAML snippet file, entries of the form
#          - name: Josephine Evans
#            affiliation: University of Warwick
#            slot:
#            link: evans

input="${1:-list.txt}"
yaml="${2:-speakers.yml}"

if [[ ! -f "$input" ]]; then
  echo "Error: $input not found" >&2
  exit 1
fi

: >"$yaml" # start with an empty speakers file

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

ascii_fold() {
  printf '%s' "$1" | perl -Mutf8 -MUnicode::Normalize -CSD -pe '
        tr/ðÐøØłŁ/dDoOlL/; s/þ/th/g; s/Þ/Th/g; s/æ/ae/g; s/Æ/Ae/g;
        s/ß/ss/g; s/œ/oe/g; s/Œ/Oe/g;
        $_ = NFD($_); s/\pM//g; s/[^A-Za-z0-9._-]//g;'
}

# The || clause handles a final line with no trailing newline
while IFS=, read -r name university || [[ -n "$name" ]]; do
  name="${name//$'\r'/}"
  university="$(trim "${university//$'\r'/}")"
  read -r -a words <<<"$name"
  ((${#words[@]})) || continue

  full_name="${words[*]}"
  last_name="${words[${#words[@]} - 1]}"

  # ASCII-fold the last name (Ólafsson -> Olafsson, Møller -> Moller)
  last_name="$(ascii_fold "$last_name")"
  safe_last="${last_name//\//-}"
  link="${safe_last,,}"

  # entry in the combined speakers file
  printf '    - name: %s\n      affiliation: %s\n      slot: \n      link: %s\n' \
    "$full_name" "$university" "$link" >>"$yaml"

  # individual lastname.md (lowercase)
  file="${safe_last,,}.md"
  if [[ -e "$file" ]]; then
    echo "Warning: $file already exists, not recreating it for $full_name" >&2
  else
    printf -- '---\nlayout: session_speaker\nfull_name: %s\ntitle: \n---\n' \
      "$full_name" >"$file"
    echo "Created $file"
  fi
done <"$input"

echo "Wrote $yaml"
