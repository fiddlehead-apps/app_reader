import Foundation

/// A small folder of sample notes that shows what the app can do, for a first look without
/// a folder of one's own (and for App Review and screenshots). Written in German or English,
/// whichever the app runs in. The files live in the app's own container, so they need no
/// security-scoped bookmark.
enum SampleNotes {
    /// Writes the sample notes (again) and returns their folder. The folder is emptied first, so
    /// switching the app's language doesn't mix both sets. Nothing outside it is touched.
    static func install() throws -> URL {
        let folder = try FileManager.default
            .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appending(path: "Sample Notes", directoryHint: .isDirectory)
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
        let notes = Bundle.main.preferredLocalizations.first == "de" ? german : english
        for (path, text) in notes {
            let url = folder.appending(path: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url, options: .atomic)
        }
        return folder
    }

    /// Folders that start expanded, so the tree is visible at first glance.
    static var expandedPaths: Set<String> {
        Bundle.main.preferredLocalizations.first == "de" ? ["Listen", "Projekte"] : ["Lists", "Projects"]
    }

    /// The note pinned when the samples open.
    static var welcomePath: String {
        Bundle.main.preferredLocalizations.first == "de" ? "Willkommen.md" : "Welcome.md"
    }

    private static let fern = """
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 120" width="240" height="120">
      <path d="M20 100 C 70 100 100 80 120 50 S 170 20 190 40 S 200 75 180 78 S 165 62 176 56"
            fill="none" stroke="#4A7A12" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>
    </svg>
    """

    private static let english: [(String, String)] = [
        ("Welcome.md", """
        ---
        title: Welcome
        tags: sample, start
        ---
        # Welcome to Sola Reader

        Sola Reader shows a folder of **Markdown** notes as a tree and renders every note, \
        like this one. It only reads: your files are never changed.

        ![A fern unrolling](Images/fern.svg)

        ## Try it

        - Follow a link: [[Reading tips]] or [the garden plan](Projects/Garden/Plan).
        - Jump to a heading: [Tables and lists](#tables-and-lists).
        - Tap ☆ to pin a note, and find it again on the start screen.
        - Search names or contents with the search field in the folder list.

        ## Tables and lists

        | Feature | Works |
        | --- | --- |
        | Tables | yes |
        | Task lists | yes |
        | Wiki links | yes |

        - [x] Open the sample notes
        - [ ] Choose your own folder

        > Tip: front matter at the top of a file shows up as a folding *Metadata* box.
        """),
        ("Reading tips.md", """
        # Reading tips

        - **Font size:** the ⋯ menu makes text smaller or larger.
        - **Source:** *Show source* shows the plain Markdown.
        - **iCloud:** notes that are not downloaded yet show a cloud and load when you open them.
        - **Links:** relative links, links without `.md` and Obsidian-style wiki links in double \
        square brackets open inside the app. Web links open in Safari.

        Back to [[Welcome|the start]].
        """),
        ("Lists/Shopping.md", """
        # Shopping

        - [x] Coffee
        - [ ] Bread
        - [ ] Apples
        - [ ] Seeds for the [[Plan|garden]]
        """),
        ("Lists/Books.md", """
        # Books to read

        | Title | Author | Done |
        | --- | --- | --- |
        | Walden | Henry David Thoreau | ✓ |
        | The Overstory | Richard Powers | |
        | Braiding Sweetgrass | Robin Wall Kimmerer | |
        """),
        ("Projects/Garden/Plan.md", """
        # Garden plan

        ## Spring

        1. Sow tomatoes indoors.
        2. Plant out lettuce and peas.

        ## Summer

        Water in the morning. See the [shopping list](../../Lists/Shopping.md).

        ```text
        bed 1: tomatoes, basil
        bed 2: beans
        ```
        """),
        ("Images/fern.svg", fern),
    ]

    private static let german: [(String, String)] = [
        ("Willkommen.md", """
        ---
        title: Willkommen
        tags: beispiel, start
        ---
        # Willkommen bei Sola Reader

        Sola Reader zeigt einen Ordner mit **Markdown**-Notizen als Baum und stellt jede \
        Notiz schön dar, so wie diese. Die App liest nur: Deine Dateien werden nie verändert.

        ![Ein Farn, der sich entrollt](Bilder/farn.svg)

        ## Probier es aus

        - Folge einem Link: [[Lesetipps]] oder [zum Gartenplan](Projekte/Garten/Plan).
        - Spring zu einer Überschrift: [Tabellen und Listen](#tabellen-und-listen).
        - Tippe auf ☆, um eine Notiz anzuheften, und finde sie auf der Startseite wieder.
        - Durchsuche Namen oder Inhalte mit dem Suchfeld in der Ordnerliste.

        ## Tabellen und Listen

        | Funktion | Geht |
        | --- | --- |
        | Tabellen | ja |
        | Aufgabenlisten | ja |
        | Wiki-Links | ja |

        - [x] Beispielnotizen öffnen
        - [ ] Eigenen Ordner wählen

        > Tipp: Front Matter am Anfang einer Datei erscheint als einklappbarer Kasten *Metadaten*.
        """),
        ("Lesetipps.md", """
        # Lesetipps

        - **Schriftgröße:** Im Menü ⋯ wird der Text kleiner oder größer.
        - **Quelltext:** *Quelltext anzeigen* zeigt das reine Markdown.
        - **iCloud:** Noch nicht geladene Notizen zeigen eine Wolke und werden beim Öffnen geladen.
        - **Links:** Relative Links, Links ohne `.md` und Wiki-Links in doppelten eckigen \
        Klammern wie in Obsidian öffnen sich in der App. Web-Links öffnen sich in Safari.

        Zurück zum [[Willkommen|Anfang]].
        """),
        ("Listen/Einkaufen.md", """
        # Einkaufen

        - [x] Kaffee
        - [ ] Brot
        - [ ] Äpfel
        - [ ] Samen für den [[Plan|Garten]]
        """),
        ("Listen/Bücher.md", """
        # Bücher zum Lesen

        | Titel | Autor | Gelesen |
        | --- | --- | --- |
        | Walden | Henry David Thoreau | ✓ |
        | Die Wurzeln des Lebens | Richard Powers | |
        | Geflochtenes Süßgras | Robin Wall Kimmerer | |
        """),
        ("Projekte/Garten/Plan.md", """
        # Gartenplan

        ## Frühling

        1. Tomaten im Haus aussäen.
        2. Salat und Erbsen auspflanzen.

        ## Sommer

        Morgens gießen. Siehe [Einkaufsliste](../../Listen/Einkaufen.md).

        ```text
        Beet 1: Tomaten, Basilikum
        Beet 2: Bohnen
        ```
        """),
        ("Bilder/farn.svg", fern),
    ]
}
