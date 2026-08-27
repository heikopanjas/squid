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

/// A style rule containing typography and block layout decisions.
public struct StyleRule: Sendable, Equatable {
    public var selector: StyleSelector
    public var textStyle: TextStyle?
    public var blockStyle: BlockStyle?

    public init(selector: StyleSelector, textStyle: TextStyle? = nil, blockStyle: BlockStyle? = nil) {
        self.selector = selector
        self.textStyle = textStyle
        self.blockStyle = blockStyle
    }
}
