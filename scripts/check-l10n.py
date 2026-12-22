"""Vergleicht die Texte im Code mit Localization/*.lproj. Aufruf über scripts/check-l10n.sh."""
import glob, json, os, re, subprocess, sys

data, update = sys.argv[1], "--update" in sys.argv
SPEC = re.compile(r"%(?:(\d+)\$)?(lld|lf|@|%)")
LETTERS = re.compile(r"[A-Za-zÄÖÜäöüß]{2,}")


def preview_start(source):
    """Zeile, ab der nur noch Previews und ihre Beispieldaten stehen. Dateien ohne `#Preview` haben keine."""
    if "#Preview" not in source:
        return 10**9
    m = re.search(r"^(?:private |fileprivate )?(?:struct|enum) \w*(?:Preview|SampleData|Sample)\b|^#Preview|^// MARK: - Preview", source, re.M)
    return source.count("\n", 0, m.start()) + 1


def quote(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def placeholders(s):
    out, n = {}, 0
    for m in SPEC.finditer(s):
        if m[2] != "%":
            n += 1
            out[int(m[1]) if m[1] else n] = m[2]
    return out


def table(path):
    return json.loads(subprocess.check_output(["plutil", "-convert", "json", "-o", "-", path]))


keys, translated = {}, set()
for f in glob.glob(data + "/*.stringsdata"):
    j = json.load(open(f))
    path = os.path.relpath(j["source"])
    if not os.path.exists(path) or not path.startswith("Sources/") or "/GridBench/" in path:
        continue
    limit = preview_start(open(path, encoding="utf-8").read())
    for entry in j["tables"].get("Localizable", []):
        line, key = entry["location"]["startingLine"], entry["key"]
        translated.add((path, line))
        if line < limit and LETTERS.search(SPEC.sub("", key)) and key != "Localizable":
            keys.setdefault(key, f"{path}:{line}")
if len(keys) < 500:
    sys.exit("FEHLER: kaum Texte gefunden, die Auswertung des Compilers fehlt")

problems = []
de_path, en_path = (f"Localization/{l}.lproj/Localizable.strings" for l in ("de", "en"))
if update:
    head = open(de_path, encoding="utf-8").readline()
    with open(de_path, "w", encoding="utf-8") as o:
        o.write(head + "".join(f"{quote(k)} = {quote(k)};\n" for k in sorted(keys)))
de, en = table(de_path), table(en_path)
for key, where in sorted(keys.items(), key=lambda x: x[1]):
    if key not in en:
        problems.append(f"{where}: ohne englische Übersetzung: {key!r}")
    elif placeholders(key) != placeholders(en[key]):
        problems.append(f"{where}: Platzhalter passen nicht: {key!r} / {en[key]!r}")
    if de.get(key) != key:
        problems.append(f"{where}: fehlt in de.lproj (scripts/check-l10n.sh --update): {key!r}")
problems += [f"en.lproj: nicht mehr im Code: {k!r}" for k in en if k not in keys]
problems += [f"de.lproj: nicht mehr im Code (--update): {k!r}" for k in de if k not in keys]

# Texte mit Umlaut oder „“, die weder `L("…")` noch ein SwiftUI-Text sind. Gespeicherte Werte stehen hier als Ausnahme.
STORED = {"Grün", "zähler", "{zähler}", "stichwörter", "ländercode", *"äöüÄÖÜß"}
for path in glob.glob("Sources/**/*.swift", recursive=True):
    if "/GridBench/" in path:
        continue
    source = open(path, encoding="utf-8").read()
    limit = preview_start(source)
    for i, line in enumerate(source.split("\n"), 1):
        code = re.sub(r"(^|\s)//.*", "", line)
        # Aufzählungswerte (`case x = "…"`) sind gespeicherte oder interne Werte.
        if i >= limit or (path, i) in translated or re.match(r'\s*case \w+ = "', line):
            continue
        for text in re.findall(r'"((?:[^"\\]|\\.)*)"', code):
            if re.search("[äöüßÄÖÜ„“]", text) and text not in STORED:
                problems.append(f"{path}:{i}: Text ohne L(…): {text!r}")

print("\n".join(problems) if problems else f"✓ {len(keys)} Texte, alle übersetzt")
sys.exit(1 if problems else 0)
