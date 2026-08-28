/// A normalized inline-level document unit.
public enum Inline: Sendable, Equatable {
    case text(String)
    case emphasis([Inline])
    case strong([Inline])
    case code(String)
    case link(Link)
    case image(Image)
    case lineBreak(SourceSpan?)
    case raw(RawInline)
}
