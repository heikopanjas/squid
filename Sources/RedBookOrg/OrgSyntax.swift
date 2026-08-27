import RedBookCore

/// A loss-preserving org-mode syntax tree placeholder.
public struct OrgSyntaxTree: Sendable, Equatable {
    public var source: String
    public var diagnostics: [Diagnostic]

    public init(source: String, diagnostics: [Diagnostic] = []) {
        self.source = source
        self.diagnostics = diagnostics
    }
}
