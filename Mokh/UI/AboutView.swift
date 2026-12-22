import SwiftUI

/// About Mokh: version, what happens to your data, links, and the licence notices the app must ship.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return String(localized: "Version \(short) (\(build))")
    }

    /// The OFL text bundled beside the font (Mokh/Fonts/OFL.txt).
    private let ofl: String? = Bundle.main.url(forResource: "OFL", withExtension: "txt")
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 4) {
                    Text("Mokh").font(Theme.text(.largeTitle, .heavy)).accessibilityAddTraits(.isHeader)
                    Text(version).font(Theme.text(.footnote)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                section("Your data") {
                    Text("Mokh collects nothing. There is no account, and the app makes no network requests. Your play history stays on this device.")
                        .font(Theme.text(.body))
                }

                section("Links") {
                    link("Privacy policy", "hand.raised", "https://mokh-app.pages.dev/privacy")
                    link("Support", "questionmark.circle", "https://mokh-app.pages.dev/support")
                    link("Source code", "chevron.left.forwardslash.chevron.right", "https://github.com/Tamzeni/mokh")
                    link("Email monder@tamzeni.com", "envelope", "mailto:monder@tamzeni.com")
                }

                section("Licences") {
                    notice("Mokh", "MIT License", Self.mit("Copyright (c) 2026 Revaluar Technology LTD"))
                    Text("The Mokh name and app icon are not covered by the licence.")
                        .font(Theme.text(.footnote)).foregroundStyle(.secondary)
                    Divider()
                    Text("Acknowledgements").font(Theme.text(.subheadline, .semibold))
                    notice("Vortex", "MIT License", Self.mit("Copyright (c) 2024 Paul Hudson."))
                    notice("Pow", "MIT License", Self.mit("Copyright (c) 2023 Emerge Tools, Inc."))
                    notice("Rubik font", "SIL Open Font License 1.1",
                           "Copyright 2015 The Rubik Project Authors (https://github.com/googlefonts/rubik)\n\n"
                           + (ofl ?? "The full licence text ships in the app bundle as OFL.txt."))
                }
            }
            .padding()
            .readableWidth(700, when: sizeClass == .regular)
        }
        .accessibilityIdentifier("about.screen")
        .background(Backdrop())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }.accessibilityIdentifier("about.done")
            }
        }
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(Theme.title(20)).accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func link(_ title: LocalizedStringKey, _ symbol: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            Label(title, systemImage: symbol).font(Theme.text(.body, .medium))
        }
    }

    private func notice(_ name: String, _ licence: String, _ text: String) -> some View {
        DisclosureGroup {
            Text(verbatim: text)
                .font(Theme.text(.caption))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(Theme.text(.body, .semibold))
                Text(licence).font(Theme.text(.footnote)).foregroundStyle(.secondary)
            }
        }
        .tint(.primary)
    }

    /// The MIT License text, verbatim, under the given copyright line.
    private static func mit(_ copyright: String) -> String {
        """
        MIT License

        \(copyright)

        Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
        """
    }
}

#Preview {
    NavigationStack { AboutView() }
}
