import PhotoSortCore
import SwiftUI

/// Rechenlogik und Texte der Themen-Regler, ohne Ansicht.
enum ThemeMix {
    static let step = 5

    /// Kurzinfo eines Abschnitts: „auto“ bzw. „3 gesetzt“.
    static func summaryText(_ shares: ThemeShares) -> String {
        shares.isAutomatic ? L("auto") : L("\(shares.fixedThemes.count) gesetzt")
    }

    static func percentText(_ percent: Int) -> String {
        (Double(percent) / 100).formatted(.percent.precision(.fractionLength(0)))
    }

    static func valueText(_ percent: Int?) -> String { percent.map(percentText) ?? L("auto") }

    static func totalText(_ shares: ThemeShares) -> String {
        L("\(percentText(shares.totalPercent)) vergeben, \(percentText(100 - shares.totalPercent)) automatisch")
    }

    /// Anteil eines Themas an Must Have in Prozent; 0 ohne Ergebnis.
    static func actualPercent(_ theme: PhotoTheme, in summary: ThemeSummary?) -> Int {
        guard let summary else { return 0 }
        let total = summary.byTier[.mustHave]?.values.reduce(0, +) ?? 0
        guard total > 0 else { return 0 }
        return Int((Double(summary.count(theme, in: .mustHave)) * 100 / Double(total)).rounded())
    }

    /// Stellung des Reglers: der feste Anteil, sonst der tatsächliche, auf die Schrittweite gerundet.
    static func sliderValue(_ theme: PhotoTheme, shares: ThemeShares, summary: ThemeSummary?) -> Int {
        shares.percent(theme) ?? rounded(Double(actualPercent(theme, in: summary)))
    }

    static func rounded(_ value: Double) -> Int { Int((value / Double(step)).rounded()) * step }

    /// Setzt den Reglerwert. Meldet der Regler nur seine Stellung zurück, bleibt „automatisch“.
    static func drag(_ value: Double, _ theme: PhotoTheme, shares: inout ThemeShares, summary: ThemeSummary?) {
        let percent = rounded(value)
        guard percent != sliderValue(theme, shares: shares, summary: summary) else { return }
        shares.set(percent, for: theme)
    }

    /// Regler losgelassen: Wer ihn anfasst, legt den Anteil fest, auch wenn er stehen bleibt (z. B. auf 0 %).
    static func release(_ theme: PhotoTheme, shares: inout ThemeShares, summary: ThemeSummary?) {
        guard shares.percent(theme) == nil else { return }
        shares.set(sliderValue(theme, shares: shares, summary: summary), for: theme)
    }

    /// Zahl der gefundenen Fotos, wenn sie für den festen Anteil an Must Have nicht reicht.
    static func shortage(_ theme: PhotoTheme, shares: ThemeShares, summary: ThemeSummary?, targets: [CurationTier: Int]) -> Int? {
        guard let summary, let percent = shares.percent(theme) else { return nil }
        let found = summary.found[theme] ?? 0
        return found * 100 < percent * (targets[.mustHave] ?? 0) ? found : nil
    }

    static func shortageText(_ found: Int) -> String { L("nur \(found) gefunden") }

    static func countsText(_ theme: PhotoTheme, summary: ThemeSummary) -> String {
        "\(summary.count(theme, in: .mustHave)) (\(summary.found[theme] ?? 0))"
    }

    static func accessibilityValue(_ theme: PhotoTheme, shares: ThemeShares, summary: ThemeSummary?,
                                   targets: [CurationTier: Int]) -> String {
        var parts = [valueText(shares.percent(theme))]
        if let summary {
            parts.append(L("\(summary.count(theme, in: .mustHave)) in Must Have"))
            parts.append(shortage(theme, shares: shares, summary: summary, targets: targets).map(shortageText)
                ?? L("\(summary.found[theme] ?? 0) gefunden"))
        }
        return parts.joined(separator: ", ")
    }
}

/// Anteile je Thema: ein Regler je Zeile, in Inspektoren (`.compact`) und auf breiten Flächen (`.comfortable`).
struct ThemeMixView: View {
    enum Style { case compact, comfortable }

    @Binding var shares: ThemeShares
    let summary: ThemeSummary?
    let targets: [CurationTier: Int]
    let style: Style

    init(shares: Binding<ThemeShares>, summary: ThemeSummary?, targets: [CurationTier: Int], style: Style = .compact) {
        self._shares = shares
        self.summary = summary
        self.targets = targets
        self.style = style
    }

    private static let nameWidth = 160.0
    private static let valueWidth = 44.0
    private static let countsWidth = 150.0

    var body: some View {
        VStack(alignment: .leading, spacing: DK.Space.s) {
            ForEach(PhotoTheme.selectable, id: \.self) { theme in
                if style == .compact { compactRow(theme) } else { comfortableRow(theme) }
            }
            // Gemessen, siehe docs/Konzept-Assistent.md, Kapitel 4.
            Text("Blumen und Gebäude werden nur teilweise erkannt. Im Projekt lässt sich das Thema eines Fotos per Rechtsklick ändern.")
                .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if !shares.isAutomatic {
                Text(ThemeMix.totalText(shares))
                    .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Alle automatisch") { shares = ThemeShares() }
                    .controlSize(.small)
                    .help(Tip.Photobook.themeAllAuto)
            }
        }
    }

    private func compactRow(_ theme: PhotoTheme) -> some View {
        VStack(alignment: .leading, spacing: DK.Space.xs) {
            HStack(spacing: DK.Space.s) {
                name(theme)
                Spacer(minLength: DK.Space.xs)
                value(theme)
                if let summary { counts(theme, summary) }
            }
            HStack(spacing: DK.Space.s) {
                slider(theme)
                autoButton(theme)
            }
            shortage(theme)
        }
    }

    private func comfortableRow(_ theme: PhotoTheme) -> some View {
        HStack(spacing: DK.Space.m) {
            name(theme).frame(width: Self.nameWidth, alignment: .leading)
            slider(theme)
            value(theme).frame(width: Self.valueWidth, alignment: .trailing)
            autoButton(theme)
            Group {
                if ThemeMix.shortage(theme, shares: shares, summary: summary, targets: targets) != nil {
                    shortage(theme)
                } else if let summary {
                    counts(theme, summary)
                }
            }
            .frame(width: Self.countsWidth, alignment: .trailing)
        }
    }

    private func name(_ theme: PhotoTheme) -> some View {
        HStack(spacing: DK.Space.s) {
            Image(systemName: theme.symbol).foregroundStyle(DK.Text.secondary).frame(width: DK.Size.icon)
            Text(theme.title).lineLimit(1).truncationMode(.tail)
        }
        .accessibilityHidden(true)
    }

    private func value(_ theme: PhotoTheme) -> some View {
        Text(ThemeMix.valueText(shares.percent(theme)))
            .font(DK.Font.meta)
            .foregroundStyle(shares.percent(theme) == nil ? DK.Text.secondary : DK.Text.primary)
            .fixedSize()
            .accessibilityHidden(true)
    }

    /// Behält auch ohne festen Anteil seinen Platz, damit die Zeilen nicht springen.
    private func autoButton(_ theme: PhotoTheme) -> some View {
        let isFixed = shares.percent(theme) != nil
        return Button("auto") { shares.set(nil, for: theme) }
            .controlSize(.mini)
            .help(Tip.Photobook.themeAuto)
            .accessibilityLabel(L("\(theme.title) automatisch verteilen"))
            .opacity(isFixed ? 1 : 0)
            .disabled(!isFixed)
            .accessibilityHidden(!isFixed)
    }

    private func slider(_ theme: PhotoTheme) -> some View {
        Slider(value: Binding(
            get: { Double(ThemeMix.sliderValue(theme, shares: shares, summary: summary)) },
            set: { ThemeMix.drag($0, theme, shares: &shares, summary: summary) }
        ), in: 0...100, step: Double(ThemeMix.step)) { editing in
            if !editing { ThemeMix.release(theme, shares: &shares, summary: summary) }
        }
        .controlSize(.small)
        .opacity(shares.percent(theme) == nil ? DK.State.dimmed : 1)
        .help(Tip.Photobook.themeSlider)
        .accessibilityLabel(theme.title)
        .accessibilityValue(ThemeMix.accessibilityValue(theme, shares: shares, summary: summary, targets: targets))
    }

    private func counts(_ theme: PhotoTheme, _ summary: ThemeSummary) -> some View {
        Text(ThemeMix.countsText(theme, summary: summary))
            .font(DK.Font.meta).foregroundStyle(DK.Text.secondary)
            .fixedSize()
            .help(Tip.Photobook.themeCounts)
            .accessibilityHidden(true)
    }

    @ViewBuilder private func shortage(_ theme: PhotoTheme) -> some View {
        if let found = ThemeMix.shortage(theme, shares: shares, summary: summary, targets: targets) {
            Label(ThemeMix.shortageText(found), systemImage: "exclamationmark.triangle.fill")
                .font(DK.Font.micro).foregroundStyle(DK.Feedback.warning)
                .accessibilityHidden(true)
        }
    }
}

enum ThemeMixSample {
    static var shares: ThemeShares {
        var s = ThemeShares()
        s.set(40, for: .landscape)
        s.set(15, for: .birds)
        s.set(10, for: .insects)
        return s
    }

    static var summary: ThemeSummary {
        let counts: [(PhotoTheme, must: Int, rest: Int)] = [(.people, 22, 388), (.landscape, 40, 940), (.birds, 15, 105),
                                                            (.insects, 3, 0), (.plants, 8, 90)]
        var tiers: [CurationTier: [URL]] = [:], themes: [URL: PhotoTheme] = [:]
        for (theme, must, rest) in counts {
            for i in 0..<(must + rest) {
                let url = URL(filePath: "/Beispiel/\(theme.rawValue)_\(i).jpg", directoryHint: .notDirectory)
                tiers[i < must ? .mustHave : .rest, default: []].append(url)
                themes[url] = theme
            }
        }
        return ThemeSummary(tiers: tiers, themes: themes)
    }
}

private struct ThemeMixPreview: View {
    @State private var shares = ThemeMixSample.shares
    let style: ThemeMixView.Style
    var body: some View {
        ThemeMixView(shares: $shares, summary: ThemeMixSample.summary, targets: [.mustHave: 100], style: style)
            .font(DK.Font.body)
            .padding(DK.Space.m)
            .frame(width: style == .compact ? 300 : 620)
            .background(DK.Surface.panel)
    }
}

#Preview("Schmal, dunkel") { ThemeMixPreview(style: .compact).preferredColorScheme(.dark) }
#Preview("Breit, hell") { ThemeMixPreview(style: .comfortable).preferredColorScheme(.light) }
