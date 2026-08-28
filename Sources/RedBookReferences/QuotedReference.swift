import RedBookCore

/// A rendered reference to content owned by another addressable target.
public struct QuotedReference: Sendable, Equatable {
    public var target: ReferenceTarget
    public var displayMode: QuoteDisplayMode
    public var citation: CitationStyle?
    public var span: SourceSpan?

    public init(
        target: ReferenceTarget,
        displayMode: QuoteDisplayMode,
        citation: CitationStyle? = nil,
        span: SourceSpan? = nil
    ) {
        self.target = target
        self.displayMode = displayMode
        self.citation = citation
        self.span = span
    }
}
