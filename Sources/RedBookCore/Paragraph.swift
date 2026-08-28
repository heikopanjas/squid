/// A normalized paragraph.
public struct Paragraph: Sendable, Equatable {
    public var inlines: [Inline]
    public var span: SourceSpan?

    public init(inlines: [Inline], span: SourceSpan? = nil) {
        self.inlines = inlines
        self.span = span
    }
}
