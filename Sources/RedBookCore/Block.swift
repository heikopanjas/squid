/// A normalized block-level document unit.
public enum Block: Sendable, Equatable {
    case heading(Heading)
    case paragraph(Paragraph)
    case list(ListBlock)
    case codeBlock(CodeBlock)
    case quote([Block])
    case table(Table)
    case thematicBreak(SourceSpan?)
    case raw(RawBlock)
}

/// A normalized heading with explicit level and inline title content.
public struct Heading: Sendable, Equatable {
    public var level: Int
    public var title: [Inline]
    public var span: SourceSpan?

    public init(level: Int, title: [Inline], span: SourceSpan? = nil) {
        self.level = level
        self.title = title
        self.span = span
    }
}

/// A normalized paragraph.
public struct Paragraph: Sendable, Equatable {
    public var inlines: [Inline]
    public var span: SourceSpan?

    public init(inlines: [Inline], span: SourceSpan? = nil) {
        self.inlines = inlines
        self.span = span
    }
}

/// A normalized list with ordered or unordered items.
public struct ListBlock: Sendable, Equatable {
    public var kind: ListKind
    public var items: [ListItem]
    public var span: SourceSpan?

    public init(kind: ListKind, items: [ListItem], span: SourceSpan? = nil) {
        self.kind = kind
        self.items = items
        self.span = span
    }
}

/// The source-independent list marker category.
public enum ListKind: Sendable, Equatable {
    case ordered
    case unordered
}

/// A normalized list item containing nested blocks.
public struct ListItem: Sendable, Equatable {
    public var blocks: [Block]
    public var span: SourceSpan?

    public init(blocks: [Block], span: SourceSpan? = nil) {
        self.blocks = blocks
        self.span = span
    }
}

/// A normalized fenced or indented code block.
public struct CodeBlock: Sendable, Equatable {
    public var language: String?
    public var text: String
    public var span: SourceSpan?

    public init(language: String? = nil, text: String, span: SourceSpan? = nil) {
        self.language = language
        self.text = text
        self.span = span
    }
}

/// A normalized table placeholder for future richer table semantics.
public struct Table: Sendable, Equatable {
    public var rows: [[String]]
    public var span: SourceSpan?

    public init(rows: [[String]], span: SourceSpan? = nil) {
        self.rows = rows
        self.span = span
    }
}

/// A source-specific block retained when no normalized equivalent exists yet.
public struct RawBlock: Sendable, Equatable {
    public var format: SourceFormat
    public var text: String
    public var span: SourceSpan?

    public init(format: SourceFormat, text: String, span: SourceSpan? = nil) {
        self.format = format
        self.text = text
        self.span = span
    }
}

/// Supported source formats for raw fallback content.
public enum SourceFormat: Sendable, Equatable {
    case org
    case markdown
    case unknown(String)
}
