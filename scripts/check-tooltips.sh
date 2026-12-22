#!/bin/zsh
# Heuristik: meldet Knöpfe, die nur ein Symbol als Label haben (Image(systemName:) in einem Button
# bzw. Button("…", systemImage:)) und in den folgenden Zeilen (bis zum nächsten Button, max. 24) kein `.help(` besitzen.
# Standard: Warnung, Exit 0. Mit --strict: Exit 1 bei Treffern.
#
# Aufruf: scripts/check-tooltips.sh [--strict] [Verzeichnis]

strict=0
dir=""
for a in "$@"; do
  case "$a" in
    --strict) strict=1 ;;
    *) dir="$a" ;;
  esac
done
root="${0:A:h:h}"
dir="${dir:-$root/Sources}"

hits=""
for f in $(find "$dir" -name '*.swift' | sort); do
  out=$(awk -v FILE="${f#$root/}" '
    { lines[NR] = $0 }
    END {
      n = NR
      for (i = 1; i <= n; i++) {
        l = lines[i]
        if (l ~ /^[ \t]*\/\//) continue
        hit = 0
        if (l ~ /Button\(.*systemImage:/) hit = 1
        if (l ~ /Image\(systemName:/ && l !~ /Text\(/ && l !~ /Label\(/) {
          for (k = i; k >= i - 3 && k >= 1; k--) if (lines[k] ~ /Button[ ({]/) { hit = 1; break }
        }
        if (!hit) continue
        # Hilfsfunktion (`func name(...) -> some View`) kurz davor: der Tooltip hängt am Aufrufer.
        helper = 0
        for (k = i; k >= i - 4 && k >= 1; k--) if (lines[k] ~ /func [a-zA-Z_]+\(/) { helper = 1; break }
        if (helper) continue
        found = 0
        last = i + 24; if (last > n) last = n
        for (j = i; j <= last; j++) {
          if (j > i && lines[j] ~ /(^|[ \t({])Button[ ({]/ && lines[j] !~ /\.help\(/) break
          if (lines[j] ~ /\.help\(/) { found = 1; break }
        }
        if (!found) { sub(/^[ \t]+/, "", l); printf "%s:%d: %s\n", FILE, i, l }
      }
    }' "$f")
  [[ -n "$out" ]] && hits+="$out"$'\n'
done

hits="${hits%$'\n'}"
if [[ -z "$hits" ]]; then
  echo "check-tooltips: keine Lücken gefunden."
  exit 0
fi

count=$(print -r -- "$hits" | wc -l | tr -d ' ')
echo "check-tooltips: $count Symbol-Knöpfe ohne .help( in den folgenden Zeilen (bis zum nächsten Button, max. 24):"
print -r -- "$hits"
(( strict )) && exit 1
exit 0
