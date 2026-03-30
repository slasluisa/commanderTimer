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
              let normalized = image.jpegData(compressionQuality: 0.85) else {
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
        try? fileManager.removeItem(at: url)
    }

    func uiImage(for assetID: String?) -> UIImage? {
        guard let url = url(for: assetID) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    func url(for assetID: String?) -> URL? {
        guard let assetID else { return nil }
        return try? ensureImagesDirectory().appendingPathComponent(assetID)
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
