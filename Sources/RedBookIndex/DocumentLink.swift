import RedBookCore

/// A structural link discovered in a document.
public struct DocumentLink: Sendable, Equatable {
    public var source: DocumentID
    public var target: LinkTarget
    public var label: String?
    public var span: SourceSpan?

    public init(source: DocumentID, target: LinkTarget, label: String? = nil, span: SourceSpan? = nil) {
        self.source = source
        self.target = target
        self.label = label
        self.span = span
    }
}
