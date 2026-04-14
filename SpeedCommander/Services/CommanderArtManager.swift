import UIKit

// MARK: - Commander Art Manager

/// Fetches and caches commander card art from Scryfall for use as tile backgrounds.
@MainActor
final class CommanderArtManager: ObservableObject {
    static let shared = CommanderArtManager()

    /// In-memory cache keyed by commander name (lowercased).
    @Published private(set) var artImages: [String: UIImage] = [:]

    /// Tracks in-flight fetches to avoid duplicate requests.
    private var activeTasks: [String: Task<Void, Never>] = [:]

    private let fileManager = FileManager.default

    private init() {}

    /// Returns cached art for the given commander name, or nil if not yet loaded.
    func art(for commanderName: String) -> UIImage? {
        guard !commanderName.isEmpty else { return nil }
        let key = commanderName.lowercased()

        // Check memory cache
        if let image = artImages[key] {
            return image
        }

        // Check disk cache
        if let image = loadFromDisk(key: key) {
            artImages[key] = image
            return image
        }

        return nil
    }

    /// Starts fetching art for a commander name if not already cached or in-flight.
    func fetchArtIfNeeded(for commanderName: String) {
        guard !commanderName.isEmpty else { return }
        let key = commanderName.lowercased()

        if artImages[key] != nil { return }
        if let diskImage = loadFromDisk(key: key) {
            artImages[key] = diskImage
            return
        }

        if activeTasks[key] != nil { return }

        activeTasks[key] = Task { [weak self] in
            defer { self?.activeTasks.removeValue(forKey: key) }

            do {
                let card = try await ScryfallService.shared.namedCard(exact: commanderName)

                guard let artURL = card.artCropImageURL else {
                    AppLogger.networking.info("No art_crop URL for commander: \(commanderName, privacy: .public)")
                    return
                }

                let (data, _) = try await URLSession.shared.data(from: artURL)

                guard let image = UIImage(data: data) else {
                    AppLogger.networking.error("Invalid image data for commander: \(commanderName, privacy: .public)")
                    return
                }

                self?.saveToDisk(image: image, key: key)
                self?.artImages[key] = image

            } catch is CancellationError {
                // Task cancelled
            } catch {
                AppLogger.networking.error("Failed to fetch commander art for \(commanderName, privacy: .public): \(String(describing: error), privacy: .public)")
            }
        }
    }

    // MARK: - Disk Cache

    private func cacheDirectory() -> URL? {
        guard let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = caches.appendingPathComponent("CommanderArt", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private func cacheURL(for key: String) -> URL? {
        let safeKey = key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key
        return cacheDirectory()?.appendingPathComponent("\(safeKey).jpg")
    }

    private func loadFromDisk(key: String) -> UIImage? {
        guard let url = cacheURL(for: key),
              fileManager.fileExists(atPath: url.path) else {
            return nil
        }
        return UIImage(contentsOfFile: url.path)
    }

    private func saveToDisk(image: UIImage, key: String) {
        guard let url = cacheURL(for: key),
              let data = image.jpegData(compressionQuality: 0.8) else {
            return
        }
        try? data.write(to: url, options: .atomic)
    }
}
