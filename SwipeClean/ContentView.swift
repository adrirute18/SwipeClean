import Photos
import SwiftUI

struct ContentView: View {
    @Environment(PhotoLibrary.self) private var library

    var body: some View {
        if library.isAuthorized {
            SwipeScreen()
        } else if library.status == .notDetermined {
            WelcomeView()
        } else {
            DeniedView()
        }
    }
}

// MARK: - Pantalla principal

struct SwipeScreen: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(\.scenePhase) private var scenePhase
    @State private var trigger: SwipeDirection?
    @State private var showReview = false

    var body: some View {
        @Bindable var library = library

        NavigationStack {
            VStack(spacing: 18) {
                Text("\(library.queue.count) por revisar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ZStack {
                    if library.queue.isEmpty {
                        doneView
                    } else {
                        ForEach(Array(library.queue.prefix(2).enumerated()).reversed(), id: \.element.localIdentifier) { index, asset in
                            SwipeCard(asset: asset, isTop: index == 0, trigger: $trigger) { direction in
                                switch direction {
                                case .left: library.markForDeletion()
                                case .right: library.keep()
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)

                controls
            }
            .padding(.bottom)
            .navigationTitle("SwipeClean")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { optionsMenu }
                ToolbarItem(placement: .topBarTrailing) { trashButton }
            }
            .sheet(isPresented: $showReview) {
                ReviewView()
            }
            .alert(
                "¡Listo!",
                isPresented: Binding(get: { library.lastDeletion != nil }, set: { if !$0 { library.lastDeletion = nil } })
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                if let deletion = library.lastDeletion {
                    Text("Has borrado \(deletion.count) elementos y liberado unos \(deletion.bytes.formattedBytes).\n\nRecuerda vaciar \"Eliminado recientemente\" en Fotos para recuperar el espacio ya.")
                }
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 36) {
            circleButton("xmark", color: .red, size: 70) { trigger = .left }
            circleButton("arrow.uturn.backward", color: .yellow, size: 52) {
                withAnimation(.spring) { library.undo() }
            }
            .disabled(!library.canUndo)
            .opacity(library.canUndo ? 1 : 0.4)
            circleButton("heart.fill", color: .green, size: 70) { trigger = .right }
        }
        .disabled(library.queue.isEmpty)
    }

    private func circleButton(_ icon: String, color: Color, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(color)
                .frame(width: size, height: size)
                .background(Color(white: 0.15), in: Circle())
        }
    }

    private var trashButton: some View {
        Button { showReview = true } label: {
            HStack(spacing: 4) {
                Image(systemName: "trash")
                if !library.trash.isEmpty {
                    Text("\(library.trash.count)").monospacedDigit()
                }
            }
            .foregroundStyle(library.trash.isEmpty ? Color.primary : Color.red)
        }
    }

    private var optionsMenu: some View {
        @Bindable var library = library
        return Menu {
            Picker("Mostrar", selection: $library.filter) {
                ForEach(MediaFilter.allCases) { Text($0.rawValue).tag($0) }
            }
            Picker("Orden", selection: $library.order) {
                ForEach(SortOrder.allCases) { Text($0.rawValue).tag($0) }
            }
            Divider()
            Button("Volver a mostrar las conservadas", systemImage: "arrow.counterclockwise") {
                library.resetProgress()
            }
            Text("Total: \(library.totalDeleted) borrados · \(library.totalFreedBytes.formattedBytes)")
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
    }

    private var doneView: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(.green)
            Text("¡Todo revisado!").font(.title2.bold())
            if library.trash.isEmpty {
                Text("No hay nada pendiente de borrar.").foregroundStyle(.secondary)
            } else {
                Button("Revisar papelera (\(library.trash.count))") { showReview = true }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Permisos

struct WelcomeView: View {
    @Environment(PhotoLibrary.self) private var library

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "hand.draw.fill")
                .font(.system(size: 80))
                .foregroundStyle(.tint)
            Text("SwipeClean").font(.largeTitle.bold())
            VStack(alignment: .leading, spacing: 12) {
                Label("Desliza a la izquierda para borrar", systemImage: "arrow.left")
                    .foregroundStyle(.red)
                Label("Desliza a la derecha para mantener", systemImage: "arrow.right")
                    .foregroundStyle(.green)
                Label("Nada se borra hasta que confirmas en la papelera", systemImage: "trash")
                    .foregroundStyle(.secondary)
            }
            .font(.headline)
            Spacer()
            Button {
                Task { await library.requestAccess() }
            } label: {
                Text("Dar acceso a mis fotos")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }
}

struct DeniedView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.fill").font(.system(size: 60))
            Text("Sin acceso a Fotos").font(.title2.bold())
            Text("Activa el acceso en Ajustes > SwipeClean > Fotos > Acceso completo.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Abrir Ajustes") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }
}
