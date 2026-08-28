import RedBookCore

/// An org heading: a `*` run, an optional TODO keyword, a title, and optional trailing tags.
public struct OrgHeading: Sendable, Equatable {
    /// Number of leading `*` characters.
    public var level: Int
    /// Span of the `*` run.
    public var markerSpan: SourceSpan
    /// A recognized workflow keyword such as `TODO`, verbatim.
    public var todoKeyword: String?
    public var todoKeywordSpan: SourceSpan?
    public var title: [OrgInline]
    /// Covers the title text only; zero-width when the title is empty.
    public var titleSpan: SourceSpan
    /// Tag names without the surrounding colons, in source order.
    public var tags: [String]
    /// Covers the whole `:a:b:` run, when present.
    public var tagsSpan: SourceSpan?
    /// Line content only.
    public var span: SourceSpan
    /// Line content plus its terminator.
    public var fullSpan: SourceSpan

    public init(
        level: Int,
        markerSpan: SourceSpan,
        todoKeyword: String? = nil,
        todoKeywordSpan: SourceSpan? = nil,
        title: [OrgInline],
        titleSpan: SourceSpan,
        tags: [String] = [],
        tagsSpan: SourceSpan? = nil,
        span: SourceSpan,
        fullSpan: SourceSpan
    ) {
        self.level = level
        self.markerSpan = markerSpan
        self.todoKeyword = todoKeyword
        self.todoKeywordSpan = todoKeywordSpan
        self.title = title
        self.titleSpan = titleSpan
        self.tags = tags
        self.tagsSpan = tagsSpan
        self.span = span
        self.fullSpan = fullSpan
    }
}
