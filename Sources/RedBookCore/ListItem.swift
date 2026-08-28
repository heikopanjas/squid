/// A normalized list item containing nested blocks.
public struct ListItem: Sendable, Equatable {
    public var blocks: [Block]
    public var span: SourceSpan?

    public init(blocks: [Block], span: SourceSpan? = nil) {
        self.blocks = blocks
        self.span = span
    }
}
