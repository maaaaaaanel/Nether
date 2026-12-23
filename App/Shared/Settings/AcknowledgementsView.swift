import SwiftUI

struct AcknowledgementsView: View {
    var body: some View {
        List(Licence.all) { licence in
            NavigationLink {
                LicenceView(licence: licence)
            } label: {
                LabeledContent(licence.name, value: licence.terms)
            }
        }
        #if os(iOS)
        .navigationTitle("Acknowledgements")
        #endif
    }
}

struct LicenceView: View {
    let licence: Licence
    @State private var paragraphs: [String] = []

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Text(licence.name)
                    .font(.title2.bold())
                Text(licence.note)
                Text(licence.source)
                    .foregroundStyle(.secondary)
                ForEach(paragraphs.indices, id: \.self) { index in
                    Text(paragraphs[index])
                        .font(.footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        // Apple TV scrolls by moving focus, so every paragraph has to accept it.
                        #if os(tvOS)
                        .focusable()
                        #endif
                }
            }
            .padding()
        }
        .task { paragraphs = loadParagraphs() }
    }

    private func loadParagraphs() -> [String] {
        licence.files.flatMap { name -> [String] in
            guard let url = Bundle.main.url(forResource: name, withExtension: "txt"),
                let text = try? String(contentsOf: url, encoding: .utf8)
            else { return ["Missing licence text: \(name)"] }
            return text.replacing("\r\n", with: "\n")
                .components(separatedBy: "\n\n")
                .map { $0.trimmingCharacters(in: .newlines) }
                .filter { !$0.isEmpty }
        }
    }
}
