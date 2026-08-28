/// A selector that identifies which document elements a style rule applies to.
public enum StyleSelector: Sendable, Hashable {
    case document
    case paragraph
    case heading(level: Int)
    case codeBlock
    case inlineCode
    case quote
    case list(depth: Int)
    case orgTodoKeyword(String)
    case orgPropertyDrawer
}
