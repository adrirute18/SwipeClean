import AVFoundation
import Photos
import SwiftUI
import UIKit

/// Carga imágenes y vídeos desde la fototeca (incluido iCloud).
@MainActor
enum MediaLoader {
    static func image(for asset: PHAsset, pixelSize: CGSize, fill: Bool) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat // una sola respuesta
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: pixelSize,
                contentMode: fill ? .aspectFill : .aspectFit,
                options: options
            ) { @Sendable image, _ in
                continuation.resume(returning: image)
            }
        }
    }

    static func video(for asset: PHAsset) async -> AVAsset? {
        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .automatic
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { @Sendable avAsset, _, _ in
                continuation.resume(returning: avAsset)
            }
        }
    }
}

struct AssetImage: View {
    let asset: PHAsset
    let size: CGSize
    var fill: Bool = false

    @Environment(\.displayScale) private var scale
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: fill ? .fill : .fit)
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: asset.localIdentifier) {
            let pixels = CGSize(width: size.width * scale, height: size.height * scale)
            image = await MediaLoader.image(for: asset, pixelSize: pixels, fill: fill)
        }
    }
}

/// Vídeo en bucle, silenciado por defecto, con botón de sonido.
struct VideoCard: View {
    let asset: PHAsset
    let size: CGSize

    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var muted = true

    var body: some View {
        ZStack(alignment: .topTrailing) {
            AssetImage(asset: asset, size: size)
            if let player {
                PlayerLayerView(player: player)
            }
            Button {
                muted.toggle()
                player?.isMuted = muted
            } label: {
                Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.headline)
                    .padding(10)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .padding(14)
        }
        .task(id: asset.localIdentifier) {
            guard let avAsset = await MediaLoader.video(for: asset) else { return }
            let queuePlayer = AVQueuePlayer()
            looper = AVPlayerLooper(player: queuePlayer, templateItem: AVPlayerItem(asset: avAsset))
            queuePlayer.isMuted = muted
            queuePlayer.play()
            player = queuePlayer
        }
        .onDisappear {
            player?.pause()
        }
    }
}

struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.isUserInteractionEnabled = false
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ view: PlayerUIView, context: Context) {
        view.playerLayer.player = player
    }

    final class PlayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
