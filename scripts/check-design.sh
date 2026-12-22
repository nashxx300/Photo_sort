#!/bin/zsh
# Design-Disziplin: findet feste Schriftgrößen, Rohfarben, Deckkraft- und Radius-Literale
# in Sources/PhotoSortUI (ohne Design/, dort leben die Tokens).
#
#   scripts/check-design.sh            Warnmodus: listet Treffer + Anzahl je Datei, Exit 0
#   scripts/check-design.sh --strict   wie oben, aber Exit 1 bei Treffern (für CI)

strict=0
[[ "$1" == "--strict" ]] && strict=1

cd "$(dirname $0)/../Sources/PhotoSortUI" || exit 1

# Literale (feste Größen, Rohfarben, Deckkraft, Radien) + Systemstile, die durch DK-Tokens ersetzt werden sollen:
# .font(.caption…), .font(.callout), nackte Farben (.red/.orange/… als Farbe), .foregroundStyle(.secondary)
pattern='\.system\(size:|Color\(red:|Color\.(red|green|yellow|orange|blue|purple)\b|opacity\(0\.[0-9]+\)|cornerRadius: *[0-9]|\.font\(\.(caption|callout)|(foregroundStyle|foregroundColor|tint|fill|stroke|background)\(\.(red|green|yellow|orange|blue|purple)\)|foregroundStyle\(\.secondary\)'
hits=$(grep -rnE "$pattern" --include='*.swift' --exclude-dir=Design . | sed 's|^\./||')

if [[ -z "$hits" ]]; then
    echo "✓ Design-Check sauber"
    exit 0
fi

echo "$hits"
echo
echo "Treffer je Datei:"
echo "$hits" | cut -d: -f1 | sort | uniq -c | sort -rn | awk '{printf "  %4d  %s\n", $1, $2}'
echo "Gesamt: $(echo "$hits" | wc -l | tr -d ' ')"

if (( strict )); then
    exit 1
fi
echo "(Warnmodus – mit --strict wird Exit 1 geliefert)"
exit 0
