// md2help.swift – kleiner Markdown-Konverter für das Photo_sort-Handbuch.
// Aufruf: swift scripts/md2help.swift <eingabe.md> <ausgabeordner>
//
// Unterstützt genau den Umfang von docs/Benutzerhandbuch.md:
// Überschriften mit {#kennung}, Absätze, Listen (auch geschachtelt), Pipe-Tabellen,
// >-Hinweisblöcke, **fett**, *kursiv*, `code`, ```-Blöcke, Links (auch #anker), ---,
// `[Bild: …]`-Platzhalter. Alles andere bricht mit Zeilennummer ab.
//
// Ausgabe: je "## n. …"-Kapitel eine Seite (<kennung>.html), index.html, hilfe.css.
import Foundation

/// Sprache der Ausgabe: drittes Argument, sonst Deutsch.
let english = CommandLine.arguments.dropFirst(3).first == "en"
let bookTitle = english ? "Photo_sort Help" : "Photo_sort-Hilfe"
let contentsTitle = english ? "Contents" : "Inhalt"

struct Line { let n: Int; let s: String }

func fail(_ msg: String, _ line: Int) -> Never {
    FileHandle.standardError.write(Data("md2help: Zeile \(line): \(msg)\n".utf8))
    exit(1)
}

func esc(_ s: String) -> String {
    s.replacingOccurrences(of: "&", with: "&amp;")
     .replacingOccurrences(of: "<", with: "&lt;")
     .replacingOccurrences(of: ">", with: "&gt;")
     .replacingOccurrences(of: "\"", with: "&quot;")
}

// MARK: - Kennungen und Seiten

var anchorPage: [String: String] = [:]   // Kennung -> Seitenname (ohne .html)
var seenIDs = Set<String>()

struct Heading { let level: Int; let text: String; let id: String }

/// Zerlegt "Text {#id}" in Text und Kennung.
func splitHeading(_ raw: String, line: Int) -> (String, String) {
    guard let r = raw.range(of: #"\s*\{#([a-z0-9-]+)\}\s*$"#, options: .regularExpression) else {
        fail("Überschrift ohne Kennung {#…}: \(raw)", line)
    }
    let idPart = String(raw[r])
    let id = idPart.trimmingCharacters(in: .whitespaces).dropFirst(2).dropLast()
    return (String(raw[raw.startIndex..<r.lowerBound]), String(id))
}

// MARK: - Inline

func inline(_ text: String, line: Int, pageOf: (String) -> String? = { anchorPage[$0] }) -> String {
    var codes: [String] = []
    var out = ""
    var rest = Substring(text)
    while let i = rest.firstIndex(of: "`") {
        out += rest[rest.startIndex..<i]
        let after = rest[rest.index(after: i)...]
        guard let j = after.firstIndex(of: "`") else { fail("Nicht geschlossener Code-Span", line) }
        codes.append(String(after[after.startIndex..<j]))
        out += "\u{1}\(codes.count - 1)\u{2}"
        rest = after[after.index(after: j)...]
    }
    out += rest
    var s = esc(out)
    // Links
    let linkRe = try! NSRegularExpression(pattern: #"\[([^\]]+)\]\(([^)\s]+)\)"#)
    var result = ""
    var last = s.startIndex
    for m in linkRe.matches(in: s, range: NSRange(s.startIndex..., in: s)) {
        let r = Range(m.range, in: s)!
        let label = String(s[Range(m.range(at: 1), in: s)!])
        let url = String(s[Range(m.range(at: 2), in: s)!])
        result += s[last..<r.lowerBound]
        if url.hasPrefix("#") {
            let id = String(url.dropFirst())
            guard let page = pageOf(id) else { fail("Unbekannter interner Link #\(id)", line) }
            result += "<a href=\"\(page).html#\(id)\">\(label)</a>"
        } else if url.hasPrefix("http://") || url.hasPrefix("https://") {
            result += "<a href=\"\(url)\">\(label)</a>"
        } else {
            fail("Nicht unterstütztes Linkziel: \(url)", line)
        }
        last = r.upperBound
    }
    result += s[last...]
    s = result
    s = s.replacingOccurrences(of: #"\*\*(?=\S)(.+?)(?<=\S)\*\*"#, with: "<strong>$1</strong>", options: .regularExpression)
    s = s.replacingOccurrences(of: #"(?<![\*\w])\*(?=[^\s*])([^*]+?)(?<=[^\s*])\*(?![\*\w])"#, with: "<em>$1</em>", options: .regularExpression)
    if s.contains("*") { fail("Unbekannte Inline-Syntax (übrig gebliebenes *): \(text)", line) }
    for (k, c) in codes.enumerated() {
        s = s.replacingOccurrences(of: "\u{1}\(k)\u{2}", with: "<code>\(esc(c))</code>")
    }
    return s
}

// MARK: - Blöcke

func indentOf(_ s: String) -> Int { s.prefix(while: { $0 == " " }).count }
func isBlank(_ s: String) -> Bool { s.trimmingCharacters(in: .whitespaces).isEmpty }

func listMarker(_ s: String) -> (ordered: Bool, start: Int, width: Int, text: String)? {
    if let m = s.range(of: #"^- +"#, options: .regularExpression) {
        return (false, 1, 2, String(s[m.upperBound...]))
    }
    if let m = s.range(of: #"^\d+\. +"#, options: .regularExpression) {
        let num = Int(s.prefix(while: { $0.isNumber }))!
        return (true, num, 3, String(s[m.upperBound...]))
    }
    return nil
}

func isTableRow(_ s: String) -> Bool { s.hasPrefix("|") }

func splitRow(_ s: String, line: Int) -> [String] {
    var t = s.trimmingCharacters(in: .whitespaces)
    guard t.hasPrefix("|"), t.hasSuffix("|"), t.count > 1 else { fail("Tabellenzeile ohne führendes und schließendes |", line) }
    t.removeFirst(); t.removeLast()
    return t.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
}

func startsBlock(_ s: String) -> Bool {
    s.hasPrefix("#") || s.hasPrefix("```") || s.hasPrefix(">") || s == "---" || isTableRow(s) || listMarker(s) != nil
}

/// Wandelt Zeilen in HTML-Blöcke um. `headings` sammelt Überschriften (nur auf oberster Ebene erlaubt).
func parseBlocks(_ lines: [Line], top: Bool, quote: Bool = false, headings: inout [Heading]) -> [String] {
    var blocks: [String] = []
    var i = 0
    while i < lines.count {
        let l = lines[i]
        let s = l.s
        if isBlank(s) { i += 1; continue }
        if s == "---" { blocks.append("<hr>"); i += 1; continue }
        if s.hasPrefix("```") {
            var code: [String] = []
            i += 1
            while i < lines.count, !lines[i].s.hasPrefix("```") { code.append(lines[i].s); i += 1 }
            if i >= lines.count { fail("Nicht geschlossener Codeblock", l.n) }
            i += 1
            blocks.append("<pre><code>\(esc(code.joined(separator: "\n")))</code></pre>")
            continue
        }
        if s.hasPrefix("#") {
            guard top else { fail("Überschrift an unerwarteter Stelle", l.n) }
            let hashes = s.prefix(while: { $0 == "#" }).count
            guard hashes == 3, s.dropFirst(3).hasPrefix(" ") else { fail("Nur ###-Überschriften innerhalb eines Kapitels erlaubt", l.n) }
            let (text, id) = splitHeading(String(s.dropFirst(4)), line: l.n)
            guard seenIDs.insert(id).inserted else { fail("Doppelte Kennung {#\(id)}", l.n) }
            anchorPage[id] = currentPage
            headings.append(Heading(level: 3, text: text, id: id))
            blocks.append("<h2 id=\"\(id)\"><a name=\"\(id)\"></a>\(inline(text, line: l.n))</h2>")
            i += 1
            continue
        }
        if s.hasPrefix(">") {
            var inner: [Line] = []
            while i < lines.count, lines[i].s.hasPrefix(">") {
                var t = String(lines[i].s.dropFirst())
                if t.hasPrefix(" ") { t.removeFirst() }
                inner.append(Line(n: lines[i].n, s: t))
                i += 1
            }
            var dummy: [Heading] = []
            let body = parseBlocks(inner, top: false, quote: true, headings: &dummy).joined(separator: "\n")
            let cls = body.contains("⚠️") ? "hinweis warnung" : "hinweis"
            blocks.append("<blockquote class=\"\(cls)\">\n\(body)\n</blockquote>")
            continue
        }
        if isTableRow(s) {
            guard i + 1 < lines.count, lines[i + 1].s.range(of: #"^\|[\s:|-]+\|$"#, options: .regularExpression) != nil else {
                fail("Tabelle ohne Trennzeile", l.n)
            }
            let header = splitRow(s, line: l.n)
            var rows: [[String]] = []
            var j = i + 2
            while j < lines.count, isTableRow(lines[j].s) {
                let cells = splitRow(lines[j].s, line: lines[j].n)
                guard cells.count == header.count else { fail("Tabellenzeile hat \(cells.count) statt \(header.count) Zellen", lines[j].n) }
                rows.append(cells); j += 1
            }
            var h = "<table>\n"
            if header.contains(where: { !$0.isEmpty }) {
                h += "<thead><tr>" + header.map { "<th>\(inline($0, line: l.n))</th>" }.joined() + "</tr></thead>\n"
            } else {
                h += "<thead><tr>" + header.map { _ in "<th></th>" }.joined() + "</tr></thead>\n"
            }
            h += "<tbody>\n"
            for (k, r) in rows.enumerated() {
                h += "<tr>" + r.map { "<td>\(inline($0, line: lines[i + 2 + k].n))</td>" }.joined() + "</tr>\n"
            }
            h += "</tbody>\n</table>"
            blocks.append(h)
            i = j
            continue
        }
        if let first = listMarker(s) {
            var items: [[Line]] = []
            var cur: [Line] = [Line(n: l.n, s: first.text)]
            let w = first.width
            i += 1
            var closed = false
            while i < lines.count, !closed {
                let t = lines[i]
                if isBlank(t.s) {
                    // Weiter nur, wenn die nächste nicht leere Zeile eingerückt ist oder ein Listenpunkt gleicher Art folgt.
                    var j = i
                    while j < lines.count, isBlank(lines[j].s) { j += 1 }
                    if j < lines.count, indentOf(lines[j].s) >= 2 || listMarker(lines[j].s)?.ordered == first.ordered {
                        cur.append(Line(n: t.n, s: "")); i += 1; continue
                    }
                    closed = true; break
                }
                if indentOf(t.s) >= 2 {
                    cur.append(Line(n: t.n, s: String(t.s.dropFirst(min(w, indentOf(t.s)))))); i += 1; continue
                }
                if let m = listMarker(t.s), m.ordered == first.ordered {
                    while let last = cur.last, isBlank(last.s) { cur.removeLast() }
                    items.append(cur)
                    cur = [Line(n: t.n, s: m.text)]
                    i += 1; continue
                }
                closed = true
            }
            while let last = cur.last, isBlank(last.s) { cur.removeLast() }
            items.append(cur)
            let tag = first.ordered ? "ol" : "ul"
            var h = first.ordered && first.start != 1 ? "<ol start=\"\(first.start)\">\n" : "<\(tag)>\n"
            for item in items {
                var dummy: [Heading] = []
                var inner = parseBlocks(item, top: false, headings: &dummy)
                if let f = inner.first, f.hasPrefix("<p>"), f.hasSuffix("</p>") {
                    inner[0] = String(f.dropFirst(3).dropLast(4))
                }
                h += "<li>" + inner.joined(separator: "\n") + "</li>\n"
            }
            h += "</\(tag)>"
            blocks.append(h)
            continue
        }
        // Absatz
        var para: [Line] = [l]
        i += 1
        while i < lines.count, !isBlank(lines[i].s), !startsBlock(lines[i].s) { para.append(lines[i]); i += 1 }
        let joined = para.map { $0.s.trimmingCharacters(in: .whitespaces) }
        if joined.count == 1, let m = joined[0].wholeMatch(of: #/!\[([^\]]+)\]\((bilder\/[A-Za-z0-9-]+\.png)\)/#) {
            blocks.append("<p class=\"foto\"><img src=\"\(m.2)\" alt=\"\(esc(String(m.1)))\"></p>")
        } else if joined.count == 1, joined[0].hasPrefix("`[Bild:"), joined[0].hasSuffix("]`") {
            let label = String(joined[0].dropFirst(2).dropLast(2))
            blocks.append("<div class=\"bild\">\(esc(label))</div>")
        } else if joined.contains(where: { $0.contains("[Bild:") && !$0.contains("`[Bild:") }) {
            fail("Bild-Platzhalter muss in Backticks als eigener Absatz stehen", l.n)
        } else {
            let text = joined.map { inline($0, line: l.n) }.joined(separator: quote ? "<br>\n" : "\n")
            blocks.append("<p>\(text)</p>")
        }
    }
    return blocks
}

// MARK: - Seiten

var currentPage = "index"

struct Chapter {
    let title: String
    let id: String
    var lines: [Line]
    var html = ""
    var sections: [Heading] = []
}

let css = """
:root { color-scheme: light dark; --fg:#1d1d1f; --bg:#ffffff; --muted:#6e6e73; --line:#d2d2d7;
  --accent:#0a66d6; --box:#f5f5f7; --warn:#fff4e0; --warnline:#e8a33d; }
@media (prefers-color-scheme: dark) {
  :root { --fg:#f5f5f7; --bg:#1e1e1e; --muted:#a1a1a6; --line:#3a3a3c; --accent:#4da3ff;
    --box:#2a2a2c; --warn:#3a2f1c; --warnline:#b9802a; }
}
html { font: 15px/1.5 -apple-system, "SF Pro Text", system-ui, sans-serif; }
body { margin: 0; padding: 0 28px 48px; max-width: 760px; color: var(--fg); background: var(--bg); }
h1 { font-size: 1.9em; margin: 1.1em 0 .4em; }
h2 { font-size: 1.3em; margin: 1.6em 0 .4em; }
a { color: var(--accent); text-decoration: none; } a:hover { text-decoration: underline; }
code { font: 0.92em ui-monospace, "SF Mono", Menlo, monospace; background: var(--box); padding: 1px 5px; border-radius: 4px; }
pre { background: var(--box); padding: 10px 14px; border-radius: 8px; overflow-x: auto; }
pre code { background: none; padding: 0; }
table { border-collapse: collapse; margin: 1em 0; width: 100%; }
th, td { border: 1px solid var(--line); padding: 6px 10px; text-align: left; vertical-align: top; }
th { background: var(--box); }
blockquote.hinweis { margin: 1em 0; padding: 8px 14px; background: var(--box); border-left: 4px solid var(--line); border-radius: 4px; }
blockquote.warnung { background: var(--warn); border-left-color: var(--warnline); }
blockquote p { margin: .3em 0; }
hr { border: 0; border-top: 1px solid var(--line); margin: 1.5em 0; }
.foto img { max-width: 100%; max-height: 560px; border-radius: 8px; }
.bild { margin: 1em 0; padding: 36px 16px; text-align: center; color: var(--muted); background: var(--box);
  border: 1px dashed var(--line); border-radius: 8px; }
nav.kopf, nav.fuss { display: flex; justify-content: space-between; gap: 12px; padding: 10px 0; font-size: .95em; }
nav.kopf { border-bottom: 1px solid var(--line); position: sticky; top: 0; background: var(--bg); }
/* Sprungziele nicht unter der festen Kopfzeile verstecken. */
[id], a[name] { scroll-margin-top: 60px; }
nav.fuss { border-top: 1px solid var(--line); margin-top: 2em; }
nav span.leer { color: var(--muted); }
ul.inhalt { list-style: none; padding-left: 0; } ul.inhalt li { margin: .35em 0; }
ul.inhalt ul { list-style: none; padding-left: 1.2em; font-size: .93em; color: var(--muted); }
"""

func nav(prev: (String, String)?, next: (String, String)?, cls: String) -> String {
    let p = prev.map { "<a href=\"\($0.0).html\">&larr; \(esc($0.1))</a>" } ?? "<span class=\"leer\">&nbsp;</span>"
    let n = next.map { "<a href=\"\($0.0).html\">\(esc($0.1)) &rarr;</a>" } ?? "<span class=\"leer\">&nbsp;</span>"
    return "<nav class=\"\(cls)\">\(p)<a href=\"index.html\">\(contentsTitle)</a>\(n)</nav>"
}

func page(title: String, appleTitle: String, body: String) -> String {
    """
    <!DOCTYPE html>
    <html lang="\(english ? "en" : "de")">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="AppleTitle" content="\(esc(appleTitle))">
    <meta name="robots" content="anchors">
    <title>\(esc(title))</title>
    <link rel="stylesheet" href="hilfe.css">
    </head>
    <body>
    \(body)
    </body>
    </html>

    """
}

// MARK: - Hauptprogramm

let args = CommandLine.arguments
guard (3...4).contains(args.count) else {
    FileHandle.standardError.write(Data("Aufruf: swift scripts/md2help.swift <eingabe.md> <ausgabeordner> [en]\n".utf8))
    exit(2)
}
guard let source = try? String(contentsOfFile: args[1], encoding: .utf8) else {
    FileHandle.standardError.write(Data("md2help: Kann \(args[1]) nicht lesen\n".utf8)); exit(2)
}
let outDir = args[2]
let all = source.components(separatedBy: "\n").enumerated().map { Line(n: $0.offset + 1, s: $0.element) }

// Grobe Zerlegung: Titel, Einleitung, übersprungener Inhalt, Kapitel.
var docTitle = bookTitle
var intro: [Line] = []
var chapters: [Chapter] = []
var mode = 0   // 0 Einleitung, 1 Inhalt (überspringen), 2 Kapitel
for l in all {
    if l.s.hasPrefix("# ") && !l.s.hasPrefix("## ") {
        if mode != 0 || docTitle != bookTitle { fail("Zweite Überschrift 1. Ebene", l.n) }
        docTitle = String(l.s.dropFirst(2)); continue
    }
    if l.s.hasPrefix("## ") {
        let raw = String(l.s.dropFirst(3))
        if raw == contentsTitle { mode = 1; continue }
        guard raw.range(of: #"^\d+\. "#, options: .regularExpression) != nil else { fail("Kapitelüberschrift muss mit „n. “ beginnen: \(raw)", l.n) }
        let (title, id) = splitHeading(raw, line: l.n)
        guard seenIDs.insert(id).inserted else { fail("Doppelte Kennung {#\(id)}", l.n) }
        anchorPage[id] = id
        chapters.append(Chapter(title: title, id: id, lines: []))
        mode = 2; continue
    }
    switch mode {
    case 0: intro.append(l)
    case 1: break
    default: chapters[chapters.count - 1].lines.append(l)
    }
}
if chapters.isEmpty { fail("Keine Kapitel (## n. …) gefunden", 1) }

// Kapitel zuerst durchlaufen, damit alle Kennungen für interne Links bekannt sind (zwei Durchläufe).
for pass in 0..<2 {
    if pass == 1 { seenIDs.removeAll(); for c in chapters { seenIDs.insert(c.id) } }
    for k in chapters.indices {
        currentPage = chapters[k].id
        var lines = chapters[k].lines
        while let last = lines.last, isBlank(last.s) || last.s == "---" { lines.removeLast() }
        var hs: [Heading] = []
        let blocks: [String]
        if pass == 0 {
            // Im ersten Durchlauf unbekannte interne Links nicht prüfen: vorübergehend alle zulassen.
            blocks = parseBlocksLenient(lines, headings: &hs)
        } else {
            blocks = parseBlocks(lines, top: true, headings: &hs)
        }
        chapters[k].sections = hs
        chapters[k].html = blocks.joined(separator: "\n")
    }
}

/// Erster Durchlauf: sammelt nur die Kennungen; Link-Auflösung wird erst im zweiten Durchlauf geprüft.
func parseBlocksLenient(_ lines: [Line], headings: inout [Heading]) -> [String] {
    let saved = anchorPage
    defer { _ = saved }
    // Links auf noch unbekannte Kennungen würden abbrechen; deshalb Links im ersten Durchlauf entschärfen.
    let softened = lines.map { Line(n: $0.n, s: $0.s.replacingOccurrences(of: #"\]\(#[^)]*\)"#, with: "](https://x)", options: .regularExpression)) }
    return parseBlocks(softened, top: true, headings: &headings)
}

try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
func write(_ name: String, _ content: String) {
    do { try content.write(toFile: outDir + "/" + name, atomically: true, encoding: .utf8) }
    catch { FileHandle.standardError.write(Data("md2help: Schreiben von \(name) fehlgeschlagen: \(error)\n".utf8)); exit(1) }
}
write("hilfe.css", css)

for (k, c) in chapters.enumerated() {
    let prev = k > 0 ? (chapters[k - 1].id, chapters[k - 1].title) : nil
    let next = k + 1 < chapters.count ? (chapters[k + 1].id, chapters[k + 1].title) : nil
    var body = nav(prev: prev, next: next, cls: "kopf") + "\n"
    body += "<h1 id=\"\(c.id)\"><a name=\"\(c.id)\"></a>\(inline(c.title, line: 0))</h1>\n"
    body += c.html + "\n"
    body += nav(prev: prev, next: next, cls: "fuss")
    write("\(c.id).html", page(title: "\(c.title) – \(bookTitle)", appleTitle: c.title, body: body))
}

// Startseite
currentPage = "index"
var dummy: [Heading] = []
var idx = "<h1><a name=\"inhalt\"></a>\(esc(docTitle))</h1>\n"
idx += parseBlocks(intro, top: false, headings: &dummy).joined(separator: "\n") + "\n"
idx += "<h2>\(contentsTitle)</h2>\n<ul class=\"inhalt\">\n"
for c in chapters {
    idx += "<li><a href=\"\(c.id).html\">\(inline(c.title, line: 0))</a>"
    if !c.sections.isEmpty {
        idx += "\n<ul>" + c.sections.map { "<li><a href=\"\(c.id).html#\($0.id)\">\(inline($0.text, line: 0))</a></li>" }.joined() + "</ul>\n"
    }
    idx += "</li>\n"
}
idx += "</ul>"
write("index.html", page(title: bookTitle, appleTitle: bookTitle, body: idx))
print("md2help: \(chapters.count) Kapitel, \(anchorPage.count) Kennungen -> \(outDir)")
