import RedBookCore

/// The output of normalizing a syntax tree: the semantic document plus any
/// diagnostics produced along the way.
///
/// Tree diagnostics come first, then normalization diagnostics, each in
/// source order — callers relying on diagnostic order should not need to sort.
public struct NormalizationResult: Sendable, Equatable {
    public var document: Document
    public var diagnostics: [Diagnostic]

    public init(document: Document, diagnostics: [Diagnostic] = []) {
        self.document = document
        self.diagnostics = diagnostics
    }
}
