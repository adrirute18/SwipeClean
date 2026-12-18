import Photos
import SwiftUI

enum MediaFilter: String, CaseIterable, Identifiable {
    case all = "Todo"
    case photos = "Solo fotos"
    case videos = "Solo vídeos"
    var id: String { rawValue }
}

enum SortOrder: String, CaseIterable, Identifiable {
    case newest = "Más recientes"
    case oldest = "Más antiguas"
    case random = "Aleatorio"
    var id: String { rawValue }
}

/// Estado de la app: cola de fotos por revisar, papelera y acciones.
@MainActor
@Observable
final class PhotoLibrary {
    var status: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)

    /// Fotos/vídeos pendientes de revisar (el primero es la tarjeta visible).
    private(set) var queue: [PHAsset] = []
    /// Marcados para borrar (aún no borrados de verdad).
    private(set) var trash: [PHAsset] = []
    private(set) var isDeleting = false

    var filter: MediaFilter = .all { didSet { reload() } }
    var order: SortOrder = .newest { didSet { reload() } }

    /// Resultado del último borrado, para mostrar un aviso.
    var lastDeletion: (count: Int, bytes: Int64)?

    private(set) var totalDeleted: Int = UserDefaults.standard.integer(forKey: "totalDeleted")
    private(set) var totalFreedBytes: Int64 = Int64(UserDefaults.standard.integer(forKey: "totalFreedBytes"))

    private var history: [(asset: PHAsset, deleted: Bool)] = []
    /// IDs que ya decidiste conservar (se guardan para no volver a mostrarlas).
    private var keptIDs: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "keptIDs") ?? [])

    var isAuthorized: Bool { status == .authorized || status == .limited }
    var canUndo: Bool { !history.isEmpty }
    var current: PHAsset? { queue.first }

    init() {
        if isAuthorized { reload() }
    }

    func requestAccess() async {
        status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        if isAuthorized { reload() }
    }

    func reload() {
        guard isAuthorized else { return }
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: order == .oldest)]
        let image = PHAssetMediaType.image.rawValue
        let video = PHAssetMediaType.video.rawValue
        switch filter {
        case .all: options.predicate = NSPredicate(format: "mediaType == %d OR mediaType == %d", image, video)
        case .photos: options.predicate = NSPredicate(format: "mediaType == %d", image)
        case .videos: options.predicate = NSPredicate(format: "mediaType == %d", video)
        }

        let result = PHAsset.fetchAssets(with: options)
        let all = result.count > 0 ? result.objects(at: IndexSet(integersIn: 0..<result.count)) : []
        let trashIDs = Set(trash.map(\.localIdentifier))
        var list = all.filter { !keptIDs.contains($0.localIdentifier) && !trashIDs.contains($0.localIdentifier) }
        if order == .random { list.shuffle() }
        queue = list
        history.removeAll()
    }

    // MARK: - Acciones de swipe

    func keep() {
        guard let asset = queue.first else { return }
        queue.removeFirst()
        keptIDs.insert(asset.localIdentifier)
        saveKept()
        history.append((asset, false))
    }

    func markForDeletion() {
        guard let asset = queue.first else { return }
        queue.removeFirst()
        trash.append(asset)
        history.append((asset, true))
    }

    func undo() {
        guard let last = history.popLast() else { return }
        if last.deleted {
            trash.removeAll { $0.localIdentifier == last.asset.localIdentifier }
        } else {
            keptIDs.remove(last.asset.localIdentifier)
            saveKept()
        }
        queue.insert(last.asset, at: 0)
    }

    /// Saca un elemento de la papelera y lo vuelve a poner el primero de la cola.
    func restore(_ asset: PHAsset) {
        trash.removeAll { $0.localIdentifier == asset.localIdentifier }
        history.removeAll { $0.asset.localIdentifier == asset.localIdentifier }
        queue.insert(asset, at: 0)
    }

    func resetProgress() {
        keptIDs.removeAll()
        saveKept()
        reload()
    }

    // MARK: - Borrado real

    /// Borra de la galería todo lo que hay en la papelera.
    /// iOS muestra su propia confirmación y los elementos van a "Eliminado recientemente".
    func emptyTrash() async {
        guard !trash.isEmpty, !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }

        let ids = trash.map(\.localIdentifier)
        let bytes = trash.reduce(Int64(0)) { $0 + Self.fileSize(of: $1) }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let assets = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
                PHAssetChangeRequest.deleteAssets(assets)
            }
            let deletedIDs = Set(ids)
            trash.removeAll()
            history.removeAll { deletedIDs.contains($0.asset.localIdentifier) }
            totalDeleted += ids.count
            totalFreedBytes += bytes
            UserDefaults.standard.set(totalDeleted, forKey: "totalDeleted")
            UserDefaults.standard.set(Int(totalFreedBytes), forKey: "totalFreedBytes")
            lastDeletion = (ids.count, bytes)
        } catch {
            // El usuario pulsó "No permitir" en el diálogo de iOS: no se borra nada.
        }
    }

    var trashSize: Int64 {
        trash.reduce(Int64(0)) { $0 + Self.fileSize(of: $1) }
    }

    static func fileSize(of asset: PHAsset) -> Int64 {
        PHAssetResource.assetResources(for: asset).reduce(Int64(0)) { total, resource in
            total + ((resource.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0)
        }
    }

    private func saveKept() {
        UserDefaults.standard.set(Array(keptIDs), forKey: "keptIDs")
    }
}

extension Int64 {
    var formattedBytes: String {
        ByteCountFormatter.string(fromByteCount: self, countStyle: .file)
    }
}
