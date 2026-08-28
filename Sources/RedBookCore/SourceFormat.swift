/// Supported source formats for raw fallback content.
public enum SourceFormat: Sendable, Equatable {
    case org
    case markdown
    case unknown(String)
}
