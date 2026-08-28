/// A normalized heading with explicit level and inline title content.
public struct Heading: Sendable, Equatable {
    public var level: Int
    public var title: [Inline]
    /// A source-format workflow keyword such as org's `TODO` or `DONE`. `nil` when absent
    /// or not applicable to the source format.
    public var todoKeyword: String?
    /// Format-specific tags attached to the heading, without their delimiters, in source order.
    public var tags: [String]
    public var span: SourceSpan?

    public init(
        level: Int,
        title: [Inline],
        todoKeyword: String? = nil,
        tags: [String] = [],
        span: SourceSpan? = nil
    ) {
        self.level = level
        self.title = title
        self.todoKeyword = todoKeyword
        self.tags = tags
        self.span = span
    }
}
