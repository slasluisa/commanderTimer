import Foundation
import UIKit

struct ThemeImageAsset: Hashable {
    let id: String
    let relativePath: String
}

enum ThemeImageStoreError: LocalizedError {
    case invalidImageData

    var errorDescription: String? {
        switch self {
        case .invalidImageData:
            return "The selected image could not be processed."
        }
    }
}

@MainActor
final class ThemeImageStore {
    static let shared = ThemeImageStore()

    private let fileManager = FileManager.default
    private let imagesDirectoryName = "ThemeImages"

    private init() {}

    func storeImageData(_ data: Data, for playerID: UUID) throws -> String {
        let directory = try ensureImagesDirectory()
        let id = "\(playerID.uuidString.lowercased())-\(UUID().uuidString.lowercased()).jpg"
        let url = directory.appendingPathComponent(id)

        guard let image = UIImage(data: data),
            let normalized = image.jpegData(compressionQuality: 0.85)
        else {
            throw ThemeImageStoreError.invalidImageData
        }

        try normalized.write(to: url, options: .atomic)
        return id
    }

    func migrateLegacyImageData(_ data: Data, for playerID: UUID) throws -> String {
        try storeImageData(data, for: playerID)
    }

    func deleteImage(assetID: String?) {
        guard let url = url(for: assetID) else { return }
        do {
            try fileManager.removeItem(at: url)
        } catch {
            AppLogger.persistence.error(
                "Failed to delete theme image \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            DiagnosticsCenter.shared.recordFailure(
                category: "theme_image_delete",
                message: String(describing: error),
                metadata: ["assetID": assetID ?? "unknown", "file": url.lastPathComponent]
            )
        }
    }

    func uiImage(for assetID: String?) -> UIImage? {
        guard let url = url(for: assetID) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    func url(for assetID: String?) -> URL? {
        guard let assetID else { return nil }
        do {
            return try ensureImagesDirectory().appendingPathComponent(assetID)
        } catch {
            AppLogger.persistence.error(
                "Failed to resolve theme image directory for asset \(assetID, privacy: .public): \(String(describing: error), privacy: .public)"
            )
            DiagnosticsCenter.shared.recordFailure(
                category: "theme_image_directory",
                message: String(describing: error),
                metadata: ["assetID": assetID]
            )
            return nil
        }
    }

    private func ensureImagesDirectory() throws -> URL {
        let base = try AppPersistence.shared.ensureBaseDirectory()
        let directory = base.appendingPathComponent(imagesDirectoryName, isDirectory: true)
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }
}
