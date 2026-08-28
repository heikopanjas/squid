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
