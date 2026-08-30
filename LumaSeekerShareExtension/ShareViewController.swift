//
//  ShareViewController.swift
//  LumaSeekerShareExtension
//
//  Created by Howard-Zjun on 2026/8/30.
//

import Social
import UniformTypeIdentifiers
import UIKit

final class ShareViewController: SLComposeServiceViewController {

    private let appGroupIdentifier = "group.com.ZJExplore.LumaSeeker"
    private let sharedImagesDirectoryName = "SharedImages"

    override func isContentValid() -> Bool {
        true
    }

    override func didSelectPost() {
        prepareSharedImage { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }

                switch result {
                case let .success(fileURL):
                    self.openLumaSeeker(with: fileURL)
                case let .failure(error):
                    self.extensionContext?.cancelRequest(withError: error)
                }
            }
        }
    }

    override func configurationItems() -> [Any]! {
        return []
    }

}

private extension ShareViewController {

    func prepareSharedImage(completion: @escaping (Result<URL, Error>) -> Void) {
        guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem,
              let itemProvider = extensionItem.attachments?.first(where: {
                  $0.hasItemConformingToTypeIdentifier(UTType.image.identifier)
              }),
              let typeIdentifier = itemProvider.registeredTypeIdentifiers.first(where: {
                  UTType($0)?.conforms(to: .image) == true
              }) else {
            completion(.failure(ShareExtensionError.imageNotFound))
            return
        }

        itemProvider.loadFileRepresentation(forTypeIdentifier: typeIdentifier) { [weak self] sourceURL, _ in
            guard let self else { return }

            guard let sourceURL else {
                self.saveDataRepresentation(from: itemProvider, typeIdentifier: typeIdentifier, completion: completion)
                return
            }

            do {
                completion(.success(try self.copySharedImage(from: sourceURL)))
            } catch {
                completion(.failure(error))
            }
        }
    }

    func saveDataRepresentation(
        from itemProvider: NSItemProvider,
        typeIdentifier: String,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        itemProvider.loadDataRepresentation(forTypeIdentifier: typeIdentifier) { [weak self] data, error in
            guard let self else { return }

            if let error {
                completion(.failure(error))
                return
            }
            guard let data else {
                completion(.failure(ShareExtensionError.imageLoadingFailed))
                return
            }
            do {
                completion(.success(try self.saveSharedImageData(data)))
            } catch {
                completion(.failure(error))
            }
        }
    }

    func openLumaSeeker(with fileURL: URL) {
        guard var components = URLComponents(string: "lumaseeker://analyze-shared-image") else {
            removeSharedImage(at: fileURL)
            extensionContext?.cancelRequest(withError: ShareExtensionError.deepLinkCreationFailed)
            return
        }
        components.queryItems = [URLQueryItem(name: "fileName", value: fileURL.lastPathComponent)]
        guard let deepLink = components.url else {
            removeSharedImage(at: fileURL)
            extensionContext?.cancelRequest(withError: ShareExtensionError.deepLinkCreationFailed)
            return
        }

        extensionContext?.open(deepLink) { [weak self] success in
            DispatchQueue.main.async {
                guard let self else { return }
                guard success else {
                    self.removeSharedImage(at: fileURL)
                    self.extensionContext?.cancelRequest(withError: ShareExtensionError.appLaunchFailed)
                    return
                }
                self.extensionContext?.completeRequest(returningItems: nil)
            }
        }
    }

    func copySharedImage(from sourceURL: URL) throws -> URL {
        let destinationURL = try makeSharedImageFileURL()
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        return destinationURL
    }

    func saveSharedImageData(_ imageData: Data) throws -> URL {
        let fileURL = try makeSharedImageFileURL()
        try imageData.write(to: fileURL, options: .atomic)
        return fileURL
    }

    func makeSharedImageFileURL() throws -> URL {
        guard let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) else {
            throw ShareExtensionError.sharedContainerUnavailable
        }

        let directoryURL = containerURL.appendingPathComponent(sharedImagesDirectoryName, isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        return directoryURL.appendingPathComponent(UUID().uuidString)
    }

    func removeSharedImage(at fileURL: URL) {
        try? FileManager.default.removeItem(at: fileURL)
    }
}

private enum ShareExtensionError: LocalizedError {
    case imageNotFound
    case imageLoadingFailed
    case sharedContainerUnavailable
    case deepLinkCreationFailed
    case appLaunchFailed

    var errorDescription: String? {
        switch self {
        case .imageNotFound:
            return "No image was provided to the share extension."
        case .imageLoadingFailed:
            return "The shared image could not be loaded."
        case .sharedContainerUnavailable:
            return "The shared container is unavailable."
        case .deepLinkCreationFailed:
            return "The LumaSeeker deep link could not be created."
        case .appLaunchFailed:
            return "LumaSeeker could not be opened."
        }
    }
}
