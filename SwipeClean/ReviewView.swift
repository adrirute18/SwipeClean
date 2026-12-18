import Photos
import SwiftUI

/// Papelera: revisa lo marcado, recupera lo que quieras y borra el resto.
struct ReviewView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var size: Int64 = 0

    private let columns = [GridItem(.adaptive(minimum: 105), spacing: 3)]

    var body: some View {
        NavigationStack {
            Group {
                if library.trash.isEmpty {
                    ContentUnavailableView(
                        "Papelera vacía",
                        systemImage: "trash",
                        description: Text("Desliza a la izquierda las fotos que quieras borrar.")
                    )
                } else {
                    ScrollView {
                        Text("Toca una foto para recuperarla.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.top, 8)
                        LazyVGrid(columns: columns, spacing: 3) {
                            ForEach(library.trash, id: \.localIdentifier) { asset in
                                Button {
                                    withAnimation { library.restore(asset) }
                                } label: {
                                    thumbnail(asset)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.bottom, 120)
                    }
                    .safeAreaInset(edge: .bottom) { deleteButton }
                }
            }
            .navigationTitle("Papelera (\(library.trash.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task(id: library.trash.count) {
                size = library.trashSize
            }
        }
    }

    private func thumbnail(_ asset: PHAsset) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                AssetImage(asset: asset, size: CGSize(width: 130, height: 130), fill: true)
            }
            .overlay(alignment: .bottomLeading) {
                if asset.mediaType == .video {
                    Image(systemName: "video.fill")
                        .font(.caption)
                        .padding(5)
                        .shadow(radius: 2)
                }
            }
            .clipped()
            .contentShape(Rectangle())
    }

    private var deleteButton: some View {
        Button {
            Task {
                await library.emptyTrash()
                if library.trash.isEmpty { dismiss() }
            }
        } label: {
            VStack(spacing: 2) {
                if library.isDeleting {
                    ProgressView()
                } else {
                    Text("Borrar \(library.trash.count) elementos").font(.headline)
                    Text("≈ \(size.formattedBytes)").font(.caption)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
        .buttonStyle(.borderedProminent)
        .tint(.red)
        .disabled(library.isDeleting)
        .padding()
        .background(.bar)
    }
}
