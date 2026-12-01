import SwiftUI

struct RootView: View {
    @Environment(Library.self) private var library
    @Environment(\.scenePhase) private var scenePhase
    @State private var router = Router()

    var body: some View {
        @Bindable var library = library
        Group {
            if library.rootURL != nil {
                NavigationStack(path: $router.path) {
                    FolderView(relativePath: "")
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            case .folder(let path): FolderView(relativePath: path)
                            case .file(let path): DocumentView(relativePath: path)
                            }
                        }
                }
                .environment(router)
            } else {
                WelcomeView()
            }
        }
        .fileImporter(isPresented: $library.isPickingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result {
                router.popToRoot()
                library.setRoot(url)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await library.reload() } }
        }
        #if DEBUG
        .task { openDebugScreen() }
        #endif
    }

    #if DEBUG
    /// For screenshots in the simulator: `-debugOpen <path>` opens the sample notes and shows
    /// that file or folder (relative to the sample folder); `-debugOpen /` shows their root.
    private func openDebugScreen() {
        guard let path = UserDefaults.standard.string(forKey: "debugOpen") else { return }
        library.openSamples()
        let relative = FileItem.resolve(path, relativeTo: "")
        if !relative.isEmpty { router.open(Route(relativePath: relative)) }
    }
    #endif
}

/// First screen, shown until a folder is chosen. Same layout as the start screens of the other Sola apps.
struct WelcomeView: View {
    @Environment(Library.self) private var library

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    BookIllustration()
                        .padding(.leading, -6)
                        .padding(.bottom, 28)

                    Text("Read your notes.")
                        .font(.system(size: 52, weight: .heavy))
                        .tracking(-1.5)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(Color.ink)
                        .padding(.bottom, 16)
                        .accessibilityAddTraits(.isHeader)

                    Text("Choose a folder of Markdown notes – in iCloud Drive, on this device or anywhere in the Files app – and browse it as a tree.")
                        .font(.system(size: 18))
                        .lineSpacing(4)
                        .foregroundStyle(Color.muted)
                        .frame(maxWidth: 330, alignment: .leading)
                        .padding(.bottom, 32)

                    VStack(spacing: 12) {
                        Button {
                            library.isPickingFolder = true
                        } label: {
                            Label("Choose folder", systemImage: "folder")
                        }
                        .buttonStyle(BigButtonStyle(primary: true))

                        Button {
                            library.openSamples()
                        } label: {
                            Label("Try the sample notes", systemImage: "text.book.closed")
                        }
                        .buttonStyle(BigButtonStyle(primary: false))
                    }

                    if let error = library.restoreError {
                        Text(error)
                            .font(.system(size: 16))
                            .lineSpacing(3)
                            .foregroundStyle(Color.danger)
                            .padding(.top, 18)
                    }

                    Text("Your notes are only read, never changed. Nothing is uploaded.")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.muted)
                        .padding(.top, 26)
                }
                .frame(maxWidth: 420, alignment: .leading)
                .padding(.horizontal, 22)
                .padding(.vertical, 32)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geo.size.height)
            }
        }
        .background(Color.bg)
    }
}
