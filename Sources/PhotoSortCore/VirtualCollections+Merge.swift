import Foundation

/// Drei-Wege-Abgleich der Sammlungsdatei: je Sammlung (`id`) und je Projekt-Angabe.
extension VirtualCollectionStore: MergeableStore {
    public init() { self.init(collections: []) }

    public static func read(from url: URL) -> VirtualCollectionStore? {
        var store = StoreFile.load(VirtualCollectionStore.self, from: url)
        store?.adoptTierTitles()
        return store
    }

    public static func merged(base: VirtualCollectionStore, ours: VirtualCollectionStore,
                              theirs: VirtualCollectionStore) -> VirtualCollectionStore {
        if ours == base { return theirs }
        if theirs == base || ours == theirs { return ours }
        // Umbenannte Projekte zuerst nachziehen, sonst gingen Angaben unter dem alten Namen verloren.
        var base = base, ours = ours, theirs = theirs
        for (old, new) in renamedGroups(base, ours) { base.renameKeys(old, new); theirs.renameKeys(old, new) }
        for (old, new) in renamedGroups(base, theirs) { base.renameKeys(old, new); ours.renameKeys(old, new) }

        var out = ours
        func byID(_ s: VirtualCollectionStore) -> [UUID: VirtualCollection] {
            Dictionary(s.collections.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        }
        let b = byID(base), o = byID(ours), t = byID(theirs)
        let merged = ThreeWay.dictionary(b, o, t, both: mergedCollection)
        // Reihenfolge: die Kennungen wie eine Liste; „geändert statt gelöscht“ kommt ans Ende.
        var order = ThreeWay.list(base.collections.map(\.id), ours.collections.map(\.id), theirs.collections.map(\.id))
            .filter { merged[$0] != nil }
        let listed = Set(order)
        order += (ours.collections + theirs.collections).map(\.id).filter { merged[$0] != nil && !listed.contains($0) }
        var seen = Set<UUID>()
        out.collections = order.compactMap { seen.insert($0).inserted ? merged[$0] : nil }

        out.targetCollectionID = ours.targetCollectionID != base.targetCollectionID
            ? ours.targetCollectionID : theirs.targetCollectionID
        out.joinDuplicateTiers(preferring: ours)
        out.separateTiers(preferring: ours)
        if let id = out.targetCollectionID, out.collection(id: id) == nil {
            out.targetCollectionID = out.collections.first?.id
        }

        let settings = ThreeWay.dictionary(base.groupSettings ?? [:], ours.groupSettings ?? [:], theirs.groupSettings ?? [:])
        var review: [String: [String: CurationTier]] = [:]
        let br = base.groupReview ?? [:], or = ours.groupReview ?? [:], tr = theirs.groupReview ?? [:]
        for g in Set(br.keys).union(or.keys).union(tr.keys) {
            review[g] = ThreeWay.value(br[g], or[g], tr[g]) { old, mine, other in
                ThreeWay.dictionary(old ?? [:], mine, other)
            }
        }
        let offline = ThreeWay.list(base.offlineGroups ?? [], ours.offlineGroups ?? [], theirs.offlineGroups ?? [])
        // Angaben zu Projekten, die der Abgleich gelöscht hat, fallen weg.
        let groups = Set(out.groupNames)
        let gone = Set(base.groupNames + ours.groupNames + theirs.groupNames).subtracting(groups)
        let kept = settings.filter { !gone.contains($0.key) }
        out.groupSettings = kept.isEmpty ? nil : kept
        let marks = review.filter { !gone.contains($0.key) }
        out.groupReview = marks.isEmpty && ours.groupReview == nil && theirs.groupReview == nil ? nil : marks
        let off = Set(offline).subtracting(gone)
        out.offlineGroups = off.isEmpty ? nil : off.sorted()
        return out
    }

    /// Beide Seiten haben dieselbe Sammlung geändert: Einträge elementweise, die übrigen Felder von uns,
    /// soweit wir sie geändert haben.
    private static func mergedCollection(_ base: VirtualCollection?, _ ours: VirtualCollection,
                                         _ theirs: VirtualCollection) -> VirtualCollection {
        var c = ours
        if let base {
            if ours.name == base.name { c.name = theirs.name }
            if ours.created == base.created { c.created = theirs.created }
            if ours.groupName == base.groupName { c.groupName = theirs.groupName }
            if ours.tier == base.tier { c.tier = theirs.tier }
        }
        c.items = ThreeWay.list(base?.items ?? [], ours.items, theirs.items)
        return c
    }

    private static func renamedGroups(_ base: VirtualCollectionStore, _ side: VirtualCollectionStore) -> [String: String] {
        let now = Dictionary(side.collections.map { ($0.id, $0.groupName) }, uniquingKeysWith: { a, _ in a })
        var out: [String: String] = [:]
        for c in base.collections {
            if let old = c.groupName, let new = now[c.id] ?? nil, new != old, !side.groupNames.contains(old) { out[old] = new }
        }
        return out
    }

    private mutating func renameKeys(_ old: String, _ new: String) {
        if let s = groupSettings?.removeValue(forKey: old) { groupSettings?[new] = s }
        if let r = groupReview?.removeValue(forKey: old) { groupReview?[new] = r }
        if isOffline(group: old) {
            setOffline(false, group: old)
            setOffline(true, group: new)
        }
        for i in collections.indices where collections[i].groupName == old {
            collections[i].groupName = new
            if let tier = collections[i].tier, collections[i].name == "\(old) – \(tier.title)" {
                collections[i].name = "\(new) – \(tier.title)"
            }
        }
    }

    /// Jede Stufe gibt es je Projekt einmal (z. B. wenn beide Seiten dasselbe Projekt neu angelegt haben).
    private mutating func joinDuplicateTiers(preferring ours: VirtualCollectionStore) {
        let mine = Set(ours.collections.map(\.id))
        var first: [String: UUID] = [:]
        // Unsere zuerst: Ihre Kennung bleibt.
        for c in collections.filter({ mine.contains($0.id) }) + collections.filter({ !mine.contains($0.id) }) {
            guard let g = c.groupName, let tier = c.tier else { continue }
            let key = "\(g)\u{0}\(tier.rawValue)"
            if let keep = first[key], let i = collections.firstIndex(where: { $0.id == keep }) {
                var seen = Set(collections[i].items)
                collections[i].items += c.items.filter { seen.insert($0).inserted }
                if targetCollectionID == c.id { targetCollectionID = keep }
                collections.removeAll { $0.id == c.id }
            } else {
                first[key] = c.id
            }
        }
    }

    /// Ein Foto liegt je Projekt in höchstens einer Stufe; bei Widerspruch gilt unsere.
    private mutating func separateTiers(preferring ours: VirtualCollectionStore) {
        for group in groupNames {
            let tiers = collections(inGroup: group).filter { $0.tier != nil }
            var count: [String: Int] = [:]
            for c in tiers { for p in c.items { count[p, default: 0] += 1 } }
            let double = Set(count.filter { $0.value > 1 }.keys)
            guard !double.isEmpty else { continue }
            var mine: [String: CurationTier] = [:]
            for c in ours.collections(inGroup: group) {
                guard let tier = c.tier else { continue }
                for p in c.items where double.contains(p) { mine[p] = mine[p] ?? tier }
            }
            var winner: [String: UUID] = [:]
            for p in double {
                let holding = tiers.filter { $0.items.contains(p) }
                winner[p] = (holding.first { $0.tier == mine[p] } ?? holding.first)?.id
            }
            for i in collections.indices where collections[i].groupName == group && collections[i].tier != nil {
                let id = collections[i].id
                collections[i].items.removeAll { double.contains($0) && winner[$0] != id }
            }
        }
    }
}
