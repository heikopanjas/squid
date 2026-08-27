import RedBookCore

/// A loss-preserving Markdown syntax tree placeholder.
public struct MarkdownSyntaxTree: Sendable, Equatable {
    public var source: String
    public var diagnostics: [Diagnostic]

    public init(source: String, diagnostics: [Diagnostic] = []) {
        self.source = source
        self.diagnostics = diagnostics
    }
}
