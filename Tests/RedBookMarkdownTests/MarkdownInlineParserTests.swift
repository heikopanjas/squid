import Testing
import RedBookCore
@testable import RedBookMarkdown

struct MarkdownInlineParserTests {

    private func parse(_ text: String) -> [MarkdownInline] {
        return MarkdownInlineParser.parse(Substring(text), startingAt: .start)
    }

    @Test
    func plainTextWithNoLinksYieldsOneTextNode() {
        let result = self.parse("hello world")
        #expect(result == [.text(MarkdownText(text: "hello world", span: SourceSpan(start: .start, end: SourceLocation(utf8Offset: 11, line: 1, column: 12))))])
    }

    @Test
    func emptyTextYieldsNoNodes() {
        #expect(self.parse("").isEmpty == true)
    }

    @Test
    func simpleLink() {
        let result = self.parse("[label](dest)")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.label == [.text(MarkdownText(text: "label", span: link.labelSpan))])
        #expect(link.destination == "dest")
        #expect(link.title == nil)
    }

    @Test
    func linkWithTitleInDoubleQuotes() {
        let result = self.parse("[a](b \"c\")")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.destination == "b")
        #expect(link.title == "c")
    }

    @Test
    func linkWithTitleInSingleQuotes() {
        let result = self.parse("[a](b 'c')")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.title == "c")
    }

    @Test
    func linkWithTitleInParens() {
        let result = self.parse("[a](b (c))")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.title == "c")
    }

    @Test
    func linkWithAngleBracketDestination() {
        let result = self.parse("[a](<b c>)")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.destination == "b c")
    }

    @Test
    func linkWithEmptyAngleBracketDestination() {
        let result = self.parse("[a](<>)")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.destination == "")
    }

    @Test
    func linkDestinationWithBalancedParens() {
        let result = self.parse("[a](b(c)d)")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.destination == "b(c)d")
    }

    @Test
    func emptyLabelHasEmptyLabelArray() {
        let result = self.parse("[](dest)")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.label.isEmpty == true)
    }

    @Test
    func imageMarkerIsNotParsedAsALink() {
        let result = self.parse("![alt](src)")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "![alt](src)")
    }

    @Test
    func linkAtStartOfRegion() {
        let result = self.parse("[a](b) after")
        #expect(result.count == 2)
        guard case .link = result[0] else {
            Issue.record("expected .link")
            return
        }
        guard case .text(let text) = result[1] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == " after")
    }

    @Test
    func linkAtEndOfRegion() {
        let result = self.parse("before [a](b)")
        #expect(result.count == 2)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "before ")
        guard case .link = result[1] else {
            Issue.record("expected .link")
            return
        }
    }

    @Test
    func severalLinksInOneRegion() {
        let result = self.parse("[a](x) and [b](y)")
        #expect(result.count == 3)
        guard case .link(let first) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(first.destination == "x")
        guard case .text(let middle) = result[1] else {
            Issue.record("expected .text")
            return
        }
        #expect(middle.text == " and ")
        guard case .link(let second) = result[2] else {
            Issue.record("expected .link")
            return
        }
        #expect(second.destination == "y")
    }

    @Test
    func labelWithNestedBalancedBrackets() {
        let result = self.parse("[a [nested] b](dest)")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.label == [.text(MarkdownText(text: "a [nested] b", span: link.labelSpan))])
    }

    @Test
    func escapedBracketInLabelDoesNotCloseIt() {
        let result = self.parse("[a\\]b](dest)")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.label == [.text(MarkdownText(text: "a\\]b", span: link.labelSpan))])
    }

    @Test
    func escapedDelimiterInTitleDoesNotCloseIt() {
        let result = self.parse("[a](b \"has \\\" quote\")")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.title == "has \\\" quote")
    }

    @Test
    func labelCanSpanAnEmbeddedLineBreak() {
        let result = self.parse("see [multi\nline](dest) label")
        guard case .link(let link) = result[1] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.label == [.text(MarkdownText(text: "multi\nline", span: link.labelSpan))])
    }

    // MARK: - Malformed links fall back to literal text

    @Test
    func unterminatedLabelIsLiteralText() {
        let result = self.parse("[unterminated")
        #expect(result == [.text(MarkdownText(text: "[unterminated", span: SourceSpan(start: .start, end: SourceLocation(utf8Offset: 13, line: 1, column: 14))))])
    }

    @Test
    func labelWithoutFollowingParenIsLiteralText() {
        let result = self.parse("[a]no paren")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[a]no paren")
    }

    @Test
    func whitespaceBetweenLabelAndParenIsLiteralText() {
        let result = self.parse("[a] (dest)")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[a] (dest)")
    }

    @Test
    func unterminatedAngleBracketDestinationIsLiteralText() {
        let result = self.parse("[a](<dest")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[a](<dest")
    }

    @Test
    func unterminatedTitleIsLiteralText() {
        let result = self.parse("[a](b \"unterminated)")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[a](b \"unterminated)")
    }

    @Test
    func missingClosingParenIsLiteralText() {
        let result = self.parse("[a](b")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[a](b")
    }

    @Test
    func retryAfterFailedLinkCanStillFindARealLinkLater() {
        let result = self.parse("[a] no paren then [b](y)")
        #expect(result.count == 2)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[a] no paren then ")
        guard case .link(let link) = result[1] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.destination == "y")
    }

    @Test
    func startingAtSeedsAbsoluteSpans() {
        let seed = SourceLocation(utf8Offset: 100, line: 5, column: 3)
        let result = MarkdownInlineParser.parse(Substring("[a](b)"), startingAt: seed)
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.span.start == seed)
    }
}
