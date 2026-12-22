// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Photo_sort",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "PhotoSortCore", targets: ["PhotoSortCore"]),
        .library(name: "PhotoExport", targets: ["PhotoExport"]),
        .library(name: "PhotoExportUI", targets: ["PhotoExportUI"]),
        .library(name: "PhotoSortUI", targets: ["PhotoSortUI"]),
        .executable(name: "Photo_sort", targets: ["Photo_sort"]),
    ],
    targets: [
        // Plattformunabhängiger Sichten- & Import-Kern (Foundation, ImageIO, AVFoundation, Vision).
        .target(name: "PhotoSortCore"),
        // Wiederverwendbares Export-Modul (Rezepte, Formate, Farbräume, Schärfung, IPTC) für Photo_sort & Landscape Post.
        .target(name: "PhotoExport", dependencies: ["PhotoSortCore"]),
        // Wiederverwendbare SwiftUI-Export-Oberfläche (Rezept-Editor & Export-Dialog).
        .target(name: "PhotoExportUI", dependencies: ["PhotoExport", "PhotoSortCore"]),
        // Wiederverwendbare SwiftUI-Komponenten (Raster, Lupe, Sterne, Import-Grid & Import-Dialog).
        .target(name: "PhotoSortUI", dependencies: ["PhotoSortCore", "PhotoExport", "PhotoExportUI"]),
        // Eigenständige macOS-App zum schnellen Sichten und Importieren.
        .executableTarget(name: "Photo_sort", dependencies: ["PhotoSortCore", "PhotoSortUI"]),
        // Messprogramm Raster (E3): synthetische Zellen, Auto-Scroll, Frame-Zeiten.
        .executableTarget(name: "GridBench", dependencies: ["PhotoSortCore", "PhotoSortUI"]),
        // Unit-Tests für den Kern und das Export-Modul.
        .testTarget(name: "PhotoSortCoreTests", dependencies: ["PhotoSortCore", "PhotoExport"]),
        // Tests für die Modelle der Oberfläche (SelectionModel, Undo/Redo).
        .testTarget(name: "PhotoSortUITests", dependencies: ["PhotoSortUI", "PhotoSortCore"]),
    ],
    swiftLanguageModes: [.v5]
)
