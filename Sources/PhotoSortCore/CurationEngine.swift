import Accelerate
import Foundation

/// 5-Phasen-Engine zum Clustern, Bewerten und tagesbalancierten Verteilen in Must Have / Nice / Additional / Rest.
public enum CurationEngine {
    private static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private static let dayTitleFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = AppLanguage.isEnglish ? "EEE, d MMM yyyy" : "EE, dd.MM.yyyy"
        f.locale = AppLanguage.locale
        return f
    }()

    public static func dayKey(for date: Date?) -> String {
        guard let date else { return "0000-00-00" }
        return dayKeyFormatter.string(from: date)
    }

    public static func dayTitle(for key: String) -> String {
        if key == "0000-00-00" { return L("Ohne Datum") }
        guard let d = dayKeyFormatter.date(from: key) else { return key }
        return dayTitleFormatter.string(from: d)
    }

    /// Leitet aus mehreren Ordnernamen automatisch einen sauberen Projekt-Gruppennamen ab
    /// (z. B. `Reise-058_2026-05-15_Madeira` + `Reise-059_2026-05-14_Madeira` → `Madeira`).
    public static func suggestedProjectName(from folders: [URL]) -> String {
        guard !folders.isEmpty else { return L("Fotobuch-Vorauswahl") }

        let generic: Set<String> = ["capture", "selects", "output", "trash", "variants", "videos", "dcim"]
        let meaningfulNames: [String] = folders.map { dir in
            let last = dir.lastPathComponent
            if generic.contains(last.lowercased()) {
                let parent = dir.deletingLastPathComponent().lastPathComponent
                if !parent.isEmpty && parent != "/" { return parent }
            }
            return last
        }

        // Häufigstes sinnvolles Wort / Nachsatz nach dem letzten `_` suchen (z. B. `Madeira`)
        let suffixes: [String] = meaningfulNames.compactMap { name in
            let parts = name.split(separator: "_").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count >= 2, let tail = parts.last, tail.count >= 3 {
                return tail
            }
            return nil
        }
        if !suffixes.isEmpty {
            var counts: [String: Int] = [:]
            for s in suffixes { counts[s, default: 0] += 1 }
            if let best = counts.max(by: { $0.value < $1.value }), best.value >= 2 || folders.count == 1 {
                return best.key
            }
        }
        return meaningfulNames.first ?? L("Fotobuch-Vorauswahl")
    }

    /// Schnelle euklidische Distanz zwischen zwei Float32-FeaturePrints via Accelerate (`vDSP`).
    static func featureDistance(_ a: Data, _ b: Data) -> Float? {
        let countA = a.count / MemoryLayout<Float>.size
        let countB = b.count / MemoryLayout<Float>.size
        guard countA > 0, countA == countB else { return nil }
        var distSq: Float = 0
        a.withUnsafeBytes { bufA in
            b.withUnsafeBytes { bufB in
                guard let ptrA = bufA.bindMemory(to: Float.self).baseAddress,
                      let ptrB = bufB.bindMemory(to: Float.self).baseAddress else { return }
                vDSP_distancesq(ptrA, 1, ptrB, 1, &distSq, vDSP_Length(countA))
            }
        }
        return sqrt(max(0, distSq))
    }

    /// Berechnet die 4 Sammlungs-Stufen rein im Speicher (dauert bei 4.000 Fotos < 30 ms).
    public static func curate(records allRecords: [PhotoCurationRecord], options: CurationOptions) -> CurationResult {
        // Phase 0: Zeitraum-Filter (EXIF-Aufnahmedatum) – ausgeschlossene Fotos landen in keiner Stufe.
        let records = options.limitToDateRange ? allRecords.filter { options.passesDateRange($0) } : allRecords
        let excludedByDate = allRecords.count - records.count
        guard !records.isEmpty else {
            return CurationResult(
                tiers: [.mustHave: [], .nice: [], .additional: [], .rest: []],
                dayBreakdowns: [],
                clustersByURL: [:],
                totalAnalyzed: allRecords.count,
                utilityCount: 0,
                clusterCount: 0,
                excludedByDateCount: excludedByDate
            )
        }

        let sorted = records.sorted { a, b in
            let da = a.date ?? .distantFuture
            let db = b.date ?? .distantFuture
            if da != db { return da < db }
            return a.url.lastPathComponent < b.url.lastPathComponent
        }

        // Phase 1: Ausschuss / Abgelehnte abtrennen
        var forcedRest: [PhotoCurationRecord] = []
        var candidates: [PhotoCurationRecord] = []
        var utilityCount = 0

        for rec in sorted {
            // Sterne-Schema: 1★ und Abgelehnt = Ausschuss → immer Rest.
            let isRejected = options.respectRatings && CurationOptions.isRejectRating(rec.userStars)
            let isUtil = options.utilityToRest && rec.metrics.isUtility && !(options.respectRatings && rec.userStars >= 3)
            if rec.metrics.isUtility { utilityCount += 1 }
            if isRejected || isUtil {
                forcedRest.append(rec)
            } else {
                candidates.append(rec)
            }
        }

        // Phase 2: Motiv-Clustering (Zeitfenster + vDSP FeaturePrint-Distanz)
        struct Cluster {
            var members: [PhotoCurationRecord]
            var representativeFP: Data?
            var lastDate: Date?
            var dayKey: String
        }

        var clusters: [Cluster] = []
        // Letztes Foto einer Fokus-/Belichtungsreihe (2★/4★) und sein Cluster.
        var lastBracket: (cluster: Int, date: Date?, day: String)?
        do {
            for rec in candidates {
                let fp = rec.metrics.featurePrintData
                let dKey = dayKey(for: rec.date)
                var matchedIdx: Int? = nil

                // Reihen (2★/4★ kurz hintereinander) gehören immer zusammen – unabhängig vom Bildinhalt,
                // denn Belichtungsreihen unterscheiden sich in der Helligkeit, Fokusreihen in der Schärfe.
                let isBracket = options.respectRatings && CurationOptions.isBracketRating(rec.userStars)
                if isBracket, let lb = lastBracket, lb.day == dKey,
                   let a = rec.date, let b = lb.date, abs(a.timeIntervalSince(b)) <= options.bracketSeriesWindow {
                    matchedIdx = lb.cluster
                }

                if matchedIdx == nil, options.clusterSimilarMotifs, let fp, !clusters.isEmpty {
                    search: for idx in stride(from: clusters.count - 1, through: max(0, clusters.count - 12), by: -1) {
                        let cl = clusters[idx]
                        guard cl.dayKey == dKey else { continue }
                        if let t1 = rec.date, let t0 = cl.lastDate, abs(t1.timeIntervalSince(t0)) > options.motifTimeWindow {
                            continue
                        }
                        // Mit den letzten Mitgliedern vergleichen (nicht nur dem ersten Bild), damit
                        // sich langsam verändernde Serien (Schwenk, Autofahrt) als ein Motiv erkannt werden.
                        for member in cl.members.suffix(8).reversed() {
                            guard let mfp = member.metrics.featurePrintData,
                                  let dist = featureDistance(mfp, fp) else { continue }
                            let dt: TimeInterval? = {
                                guard let a = rec.date, let b = member.date else { return nil }
                                return abs(a.timeIntervalSince(b))
                            }()
                            if dist <= options.motifThreshold(secondsApart: dt) {
                                matchedIdx = idx
                                break search
                            }
                        }
                    }
                }

                let clusterIdx: Int
                if let idx = matchedIdx {
                    clusters[idx].members.append(rec)
                    if let d = rec.date { clusters[idx].lastDate = d }
                    clusterIdx = idx
                } else {
                    clusters.append(Cluster(members: [rec], representativeFP: fp, lastDate: rec.date, dayKey: dKey))
                    clusterIdx = clusters.count - 1
                }
                lastBracket = isBracket ? (clusterIdx, rec.date, dKey) : nil
            }
        }

        var clustersByURL: [URL: [URL]] = [:]
        for cl in clusters where cl.members.count > 1 {
            let urls = cl.members.map(\.url)
            for u in urls { clustersByURL[u] = urls }
        }

        // Phase 3: Scoring & Ranking innerhalb jedes Motiv-Clusters
        struct ScoredItem {
            let record: PhotoCurationRecord
            let dayKey: String
            let clusterIndex: Int
            let rankInCluster: Int
            let effectiveScore: Double
            let pinnedMustHave: Bool
        }

        var scored: [ScoredItem] = []
        scored.reserveCapacity(candidates.count)

        for (clusterIndex, cl) in clusters.enumerated() {
            // Kamera vor Handy nur beim selben Motiv: Zeigen Kamera und Handy dasselbe, gewinnt meist das RAW.
            let mixedSources = cl.members.contains(where: \.isRAW) && cl.members.contains(where: { !$0.isRAW })
            let rawBonus = (options.preferRAWOverJPEG && mixedSources) ? 0.2 : 0
            let ranked = cl.members
                .map { rec -> (PhotoCurationRecord, Double) in
                    (rec, baseScore(for: rec, options: options) + (rec.isRAW ? rawBonus : 0))
                }
                .sorted { $0.1 > $1.1 }

            for (rank, pair) in ranked.enumerated() {
                let rec = pair.0
                let rawScore = pair.1
                // Nur 5★ sind fest gesetzt – und pro Motiv nur das beste Bild. 4★ zählen über den Score
                // (stark bevorzugt), damit eine durchgehend gut bewertete Serie Must Have nicht flutet.
                let pinned = options.respectRatings && rec.userStars >= 5 && rank == 0
                let clusterPenalty: Double
                if cl.members.count == 1 || pinned {
                    clusterPenalty = 0
                } else {
                    switch rank {
                    case 0: clusterPenalty = 0
                    case 1: clusterPenalty = 0.45
                    case 2: clusterPenalty = 0.85
                    default: clusterPenalty = 1.40 + Double(rank - 3) * 0.15
                    }
                }
                scored.append(ScoredItem(
                    record: rec,
                    dayKey: cl.dayKey,
                    clusterIndex: clusterIndex,
                    rankInCluster: rank,
                    effectiveScore: rawScore - (rec.isRAW ? rawBonus : 0) - clusterPenalty,
                    pinnedMustHave: pinned
                ))
            }
        }

        // Phase 4: Tages-balancierte Verteilung auf Must Have / Nice / Additional / Rest
        var assigned: [URL: CurationTier] = [:]
        for rec in forcedRest {
            assigned[rec.url] = .rest
        }

        let targetMust = max(0, options.mustHaveCount)
        let targetNice = max(0, options.niceCount)
        let targetAdd = max(0, options.additionalCount)

        var mustHaveSelected: [ScoredItem] = []
        var pool: [ScoredItem] = []
        for item in scored {
            if item.pinnedMustHave {
                mustHaveSelected.append(item)
                assigned[item.record.url] = .mustHave
            } else {
                pool.append(item)
            }
        }

        /// Bereits gewählte Fotos je Stufe (für Motiv- und Vielfalts-Regeln).
        var tierMembers: [CurationTier: [ScoredItem]] = [.mustHave: mustHaveSelected]

        /// Fairer Handy-Anteil: Anteil der Motive, deren bestes Bild ein Handyfoto ist
        /// (Motive zählen, nicht Fotos – 20 Handy-Serienbilder sind ein Motiv).
        let primaries = scored.filter { $0.rankInCluster == 0 }
        let automaticPhoneShare: Double = primaries.isEmpty ? 0
            : Double(primaries.filter { $0.record.isPhone }.count) / Double(primaries.count)
        let phoneShare = options.phoneShareOverride.map { max(0, min(1, $0)) } ?? automaticPhoneShare

        /// Höchstzahl Fotos desselben Motivs je Stufe (Must Have / Nice: 1, Additional: 2).
        func maxPerCluster(_ tier: CurationTier) -> Int {
            switch tier {
            case .mustHave, .nice: 1
            case .additional: 2
            case .rest: Int.max
            }
        }

        /// Darf `item` in `tier`, ohne ein fast gleiches Bild zu doppeln?
        func fitsVariety(_ item: ScoredItem, tier: CurationTier, clusterCounts: [Int: Int]) -> Bool {
            if (clusterCounts[item.clusterIndex] ?? 0) >= maxPerCluster(tier) { return false }
            guard options.clusterSimilarMotifs, tier == .mustHave || tier == .nice,
                  let fp = item.record.metrics.featurePrintData,
                  let date = item.record.date else { return true }
            for other in tierMembers[tier] ?? [] where other.dayKey == item.dayKey {
                guard let od = other.record.date,
                      abs(od.timeIntervalSince(date)) <= options.motifDiversityWindow,
                      let ofp = other.record.metrics.featurePrintData,
                      let dist = featureDistance(ofp, fp) else { continue }
                if dist < options.motifDiversityDistance { return false }
            }
            return true
        }

        func pick(count: Int, into tier: CurationTier, preferPrimaryMotifs: Bool) {
            guard count > 0, !pool.isEmpty else { return }

            let eligible: [ScoredItem]
            if preferPrimaryMotifs && options.clusterSimilarMotifs {
                eligible = pool.sorted { a, b in
                    if (a.rankInCluster == 0) != (b.rankInCluster == 0) {
                        return a.rankInCluster == 0
                    }
                    return a.effectiveScore > b.effectiveScore
                }
            } else {
                eligible = pool.sorted { $0.effectiveScore > $1.effectiveScore }
            }

            var chosen = Set<URL>()
            var clusterCounts: [Int: Int] = [:]
            var phoneCount = 0
            for m in tierMembers[tier] ?? [] {
                clusterCounts[m.clusterIndex, default: 0] += 1
                if m.record.isPhone { phoneCount += 1 }
            }
            // Quoten je Quelle für die gesamte Stufe (inkl. bereits fest gesetzter 5★).
            let tierTotal = count + (tierMembers[tier]?.count ?? 0)
            let phoneQuota = Int((Double(tierTotal) * phoneShare).rounded())
            let cameraQuota = tierTotal - phoneQuota
            var cameraCount = (tierMembers[tier]?.count ?? 0) - phoneCount
            var themes = ThemeQuota(options.themeShares, size: tierTotal)
            for m in tierMembers[tier] ?? [] { themes?.take(m.record.theme) }

            func fitsSource(_ item: ScoredItem) -> Bool {
                item.record.isPhone ? phoneCount < phoneQuota : cameraCount < cameraQuota
            }

            func fitsTheme(_ item: ScoredItem) -> Bool {
                themes?.fits(item.record.theme) ?? true
            }

            func take(_ item: ScoredItem) {
                chosen.insert(item.record.url)
                clusterCounts[item.clusterIndex, default: 0] += 1
                tierMembers[tier, default: []].append(item)
                if item.record.isPhone { phoneCount += 1 } else { cameraCount += 1 }
                themes?.take(item.record.theme)
            }

            /// Füllt die freien Plätze nach Score mit allem, was `accepts` erfüllt.
            func fill(_ accepts: (ScoredItem) -> Bool) {
                guard chosen.count < count else { return }
                for item in eligible where !chosen.contains(item.record.url) {
                    if accepts(item) {
                        take(item)
                        if chosen.count >= count { break }
                    }
                }
            }

            if options.balanceByDay {
                let byDay = Dictionary(grouping: eligible, by: \.dayKey)
                let days = byDay.keys.sorted()
                if days.count > 1 {
                    var weights: [String: Double] = [:]
                    var totalWeight: Double = 0
                    for d in days {
                        let list = byDay[d] ?? []
                        let uniqueCount = max(1, list.filter { $0.rankInCluster == 0 }.count)
                        let w = sqrt(Double(uniqueCount))
                        weights[d] = w
                        totalWeight += w
                    }
                    for d in days {
                        let quota = Int((Double(count) * (weights[d] ?? 0) / max(totalWeight, 0.001)).rounded(.down))
                        guard quota > 0, let list = byDay[d] else { continue }
                        var taken = 0
                        for item in list where taken < quota {
                            if fitsSource(item), fitsTheme(item), fitsVariety(item, tier: tier, clusterCounts: clusterCounts) {
                                take(item)
                                taken += 1
                            }
                        }
                    }
                }
            }

            // Auffüllen nach Score. Aufgegeben werden der Reihe nach: Tage, Quellen-Quote, Themen-Quote und erst zuletzt
            // die Vielfalt (ein fast gleiches Bild füllt keinen Anteil).
            fill { fitsSource($0) && fitsTheme($0) && fitsVariety($0, tier: tier, clusterCounts: clusterCounts) }
            fill { fitsTheme($0) && fitsVariety($0, tier: tier, clusterCounts: clusterCounts) }
            if let rank = themes?.fallbackRank {
                for level in ThemeQuota.fallbackRanks {
                    fill { rank($0.record.theme) == level && fitsVariety($0, tier: tier, clusterCounts: clusterCounts) }
                }
                fill { fitsTheme($0) }
                for level in ThemeQuota.fallbackRanks { fill { rank($0.record.theme) == level } }
            }
            fill { _ in true }

            for u in chosen {
                assigned[u] = tier
            }
            pool.removeAll { chosen.contains($0.record.url) }
        }

        let remainingMust = max(0, targetMust - mustHaveSelected.count)
        pick(count: remainingMust, into: .mustHave, preferPrimaryMotifs: true)
        pick(count: targetNice, into: .nice, preferPrimaryMotifs: false)
        pick(count: targetAdd, into: .additional, preferPrimaryMotifs: false)

        for item in pool {
            assigned[item.record.url] = .rest
        }

        // Phase 5: Chronologisch pro Stufe sortieren & Tages-Statistik erzeugen
        var tiers: [CurationTier: [URL]] = [.mustHave: [], .nice: [], .additional: [], .rest: []]
        var dayStats: [String: (total: Int, must: Int, nice: Int, add: Int, rest: Int)] = [:]

        for rec in sorted {
            let tier = assigned[rec.url] ?? .rest
            tiers[tier, default: []].append(rec.url)

            let dk = dayKey(for: rec.date)
            var st = dayStats[dk] ?? (0, 0, 0, 0, 0)
            st.total += 1
            switch tier {
            case .mustHave: st.must += 1
            case .nice: st.nice += 1
            case .additional: st.add += 1
            case .rest: st.rest += 1
            }
            dayStats[dk] = st
        }

        let breakdowns = dayStats.keys.sorted().map { dk -> CurationDayBreakdown in
            let st = dayStats[dk]!
            return CurationDayBreakdown(
                dayKey: dk,
                title: dayTitle(for: dk),
                total: st.total,
                mustHave: st.must,
                nice: st.nice,
                additional: st.add,
                rest: st.rest
            )
        }

        var phoneCounts: [CurationTier: Int] = [:]
        for rec in sorted where rec.isPhone {
            phoneCounts[assigned[rec.url] ?? .rest, default: 0] += 1
        }

        return CurationResult(
            tiers: tiers,
            dayBreakdowns: breakdowns,
            clustersByURL: clustersByURL,
            totalAnalyzed: allRecords.count,
            utilityCount: utilityCount,
            clusterCount: clusters.count,
            excludedByDateCount: excludedByDate,
            automaticPhoneShare: automaticPhoneShare,
            appliedPhoneShare: phoneShare,
            phonePhotoCount: sorted.filter(\.isPhone).count,
            phoneCountsByTier: phoneCounts
        )
    }

    static func baseScore(for rec: PhotoCurationRecord, options: CurationOptions) -> Double {
        let m = rec.metrics
        let normAesthetic = max(0.0, min(1.0, (Double(m.aestheticScore) + 1.0) / 2.0))
        let normSharpness = max(0.0, min(1.0, Double(m.sharpness)))
        let normExposure = max(0.0, min(1.0, Double(m.exposureQuality)))

        var score = normAesthetic * 0.48 + normSharpness * 0.28 + normExposure * 0.16

        if options.preferFaces && m.faceCount > 0 {
            score += 0.08 + Double(m.faceQuality) * 0.12
        }
        // Kein pauschaler RAW-Bonus mehr: Kamera vor Handy gilt nur innerhalb desselben Motivs (siehe Ranking).
        if options.respectRatings {
            // Sterne-Schema: 5★ ausgezeichnet, 3★ Standard, 4★/2★ Reihen-Fotos (zählen wie Standard,
            // 4★ minimal vor 2★ als Vertreter der Reihe), 1★ Ausschuss (landet vorher schon in Rest).
            // Unbewertet (0) = Standard wie 3★: „nicht gesichtet“ heißt nicht „schlechter“ (z. B. Handyfotos).
            switch rec.userStars {
            case 5: score += 2.0
            case 4, 3, 0: score += 0.45
            case 2: score += 0.40
            default: break
            }
        }
        return score
    }
}
