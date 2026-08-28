import Testing
@testable import RedBookStyle

struct StyleRuleTests {

    @Test
    func defaultsToNilTextAndBlockStyle() {
        let rule = StyleRule(selector: .document)
        #expect(rule.textStyle == nil)
        #expect(rule.blockStyle == nil)
    }

    @Test
    func explicitValuesAreRetained() {
        let rule = StyleRule(selector: .heading(level: 2), textStyle: TextStyle(fontFamily: "Georgia", fontSize: 24), blockStyle: BlockStyle(marginBefore: 4))
        #expect(rule.selector == .heading(level: 2))
        #expect(rule.textStyle?.fontFamily == "Georgia")
        #expect(rule.blockStyle?.marginBefore == 4)
    }

    @Test
    func equatable() {
        let a = StyleRule(selector: .paragraph)
        let b = StyleRule(selector: .paragraph)
        let c = StyleRule(selector: .quote)
        #expect(a == b)
        #expect(a != c)
    }

    @Test
    func selectorCasesAreDistinctAndHashable() {
        let selectors: Set<StyleSelector> = [
            .document, .paragraph, .heading(level: 1), .heading(level: 2), .codeBlock,
            .inlineCode, .emphasis, .strong, .underline, .strikethrough, .quote,
            .list(depth: 0), .list(depth: 1),
            .orgTodoKeyword("TODO"), .orgTodoKeyword("DONE"), .orgPropertyDrawer
        ]
        #expect(selectors.count == 16)
        #expect(StyleSelector.heading(level: 1) != StyleSelector.heading(level: 2))
        #expect(StyleSelector.orgTodoKeyword("TODO") != StyleSelector.orgTodoKeyword("DONE"))
    }
}
