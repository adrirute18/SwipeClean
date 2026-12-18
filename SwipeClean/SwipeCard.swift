import Photos
import SwiftUI
import UIKit

enum SwipeDirection: Equatable {
    case left, right
}

struct SwipeCard: View {
    let asset: PHAsset
    let isTop: Bool
    /// Los botones de abajo ponen aquí una dirección para lanzar la tarjeta.
    @Binding var trigger: SwipeDirection?
    let onSwiped: (SwipeDirection) -> Void

    @State private var offset: CGSize = .zero
    @State private var isFlying = false

    private let threshold: CGFloat = 110

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(white: 0.1)

                if asset.mediaType == .video && isTop {
                    VideoCard(asset: asset, size: geo.size)
                } else {
                    AssetImage(asset: asset, size: geo.size)
                }

                stamps
                info
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(borderColor, lineWidth: 4)
            )
            .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
            .offset(offset)
            .rotationEffect(.degrees(Double(offset.width / 20)), anchor: .bottom)
            .gesture(drag(width: geo.size.width))
            .allowsHitTesting(isTop)
            .onChange(of: trigger) { _, newValue in
                guard isTop, let newValue else { return }
                trigger = nil
                fly(newValue, width: geo.size.width)
            }
        }
        .scaleEffect(isTop ? 1 : 0.94)
        .opacity(isTop ? 1 : 0.6)
        .animation(.spring(duration: 0.3), value: isTop)
    }

    // MARK: - Partes

    private var progress: CGFloat { max(-1, min(1, offset.width / threshold)) }

    private var borderColor: Color {
        if progress < -0.2 { return .red.opacity(Double(-progress)) }
        if progress > 0.2 { return .green.opacity(Double(progress)) }
        return .clear
    }

    private var stamps: some View {
        ZStack {
            stamp("BORRAR", color: .red)
                .rotationEffect(.degrees(15))
                .opacity(Double(max(0, -progress)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            stamp("MANTENER", color: .green)
                .rotationEffect(.degrees(-15))
                .opacity(Double(max(0, progress)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(30)
    }

    private func stamp(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 34, weight: .black, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(color, lineWidth: 4))
            .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
    }

    private var info: some View {
        VStack {
            Spacer()
            HStack(spacing: 8) {
                if asset.mediaType == .video {
                    Label(durationText, systemImage: "video.fill")
                }
                if let date = asset.creationDate {
                    Text(date.formatted(date: .long, time: .shortened))
                }
                Spacer()
                if asset.isFavorite {
                    Image(systemName: "heart.fill").foregroundStyle(.pink)
                }
            }
            .font(.footnote.weight(.semibold))
            .padding(12)
            .background(.ultraThinMaterial)
        }
    }

    private var durationText: String {
        let total = Int(asset.duration.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    // MARK: - Gestos

    private func drag(width: CGFloat) -> some Gesture {
        DragGesture()
            .onChanged { value in
                guard !isFlying else { return }
                offset = value.translation
            }
            .onEnded { value in
                guard !isFlying else { return }
                let predicted = value.predictedEndTranslation.width
                if value.translation.width < -threshold || predicted < -threshold * 3 {
                    fly(.left, width: width)
                } else if value.translation.width > threshold || predicted > threshold * 3 {
                    fly(.right, width: width)
                } else {
                    withAnimation(.spring(duration: 0.35, bounce: 0.4)) { offset = .zero }
                }
            }
    }

    private func fly(_ direction: SwipeDirection, width: CGFloat) {
        guard !isFlying else { return }
        isFlying = true
        UIImpactFeedbackGenerator(style: direction == .left ? .rigid : .soft).impactOccurred()
        withAnimation(.easeIn(duration: 0.22)) {
            offset = CGSize(width: direction == .left ? -width * 1.6 : width * 1.6, height: offset.height + 40)
        } completion: {
            onSwiped(direction)
        }
    }
}
