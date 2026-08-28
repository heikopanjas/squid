import Testing
import RedBookCore
@testable import RedBookOrg

struct OrgInlineParserTests {

    private func parse(_ text: String) -> [OrgInline] {
        return OrgInlineParser.parse(Substring(text), startingAt: .start)
    }

    @Test
    func plainTextWithNoLinksYieldsOneTextNode() {
        let result = self.parse("hello world")
        #expect(result == [.text(OrgText(text: "hello world", span: SourceSpan(start: .start, end: SourceLocation(utf8Offset: 11, line: 1, column: 12))))])
    }

    @Test
    func emptyTextYieldsNoNodes() {
        #expect(self.parse("").isEmpty == true)
    }

    @Test
    func linkWithNoLabel() {
        let result = self.parse("[[target]]")
        #expect(result.count == 1)
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.target == "target")
        #expect(link.label.isEmpty == true)
        #expect(link.labelSpan == nil)
    }

    @Test
    func linkWithLabel() throws {
        let result = self.parse("[[target][label]]")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.target == "target")
        let labelSpan = try #require(link.labelSpan)
        #expect(link.label == [.text(OrgText(text: "label", span: labelSpan))])
    }

    @Test
    func linkWithEmptyLabelHasNilLabelSpanAndEmptyLabel() {
        let result = self.parse("[[target][]]")
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.label.isEmpty == true)
        #expect(link.labelSpan == nil)
    }

    @Test
    func linkAtStartOfRegion() {
        let result = self.parse("[[t]] after")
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
        let result = self.parse("before [[t]]")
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
    func linkFillingTheWholeRegionYieldsNoSurroundingText() {
        let result = self.parse("[[t]]")
        #expect(result.count == 1)
        guard case .link = result[0] else {
            Issue.record("expected .link")
            return
        }
    }

    @Test
    func severalLinksInOneRegion() {
        let result = self.parse("[[a]] and [[b]]")
        #expect(result.count == 3)
        guard case .link(let first) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(first.target == "a")
        guard case .text(let middle) = result[1] else {
            Issue.record("expected .text")
            return
        }
        #expect(middle.text == " and ")
        guard case .link(let second) = result[2] else {
            Issue.record("expected .link")
            return
        }
        #expect(second.target == "b")
    }

    @Test
    func linkCanSpanAnEmbeddedLineBreak() throws {
        let result = self.parse("see [[file:a.org][multi\nline]] label")
        guard case .link(let link) = result[1] else {
            Issue.record("expected .link")
            return
        }
        let labelSpan = try #require(link.labelSpan)
        #expect(link.label == [.text(OrgText(text: "multi\nline", span: labelSpan))])
    }

    @Test
    func unterminatedOpenBracketFallsBackToLiteralText() {
        let result = self.parse("not [[a link")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "not [[a link")
    }

    @Test
    func targetWithoutClosingBracketIsLiteralText() {
        let result = self.parse("[[unterminated")
        #expect(result == [.text(OrgText(text: "[[unterminated", span: SourceSpan(start: .start, end: SourceLocation(utf8Offset: 14, line: 1, column: 15))))])
    }

    @Test
    func labelWithoutClosingBracketIsLiteralText() {
        let result = self.parse("[[t][unterminated")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[[t][unterminated")
    }

    @Test
    func labelMissingFinalClosingBracketIsLiteralText() {
        // Target closes, label closes once, but the second required `]` is missing.
        let result = self.parse("[[t][label]x")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[[t][label]x")
    }

    @Test
    func targetClosedButNeitherLabelNorDoubleCloseFollows() {
        // `[[t]` followed by something that is neither `]` nor `[`.
        let result = self.parse("[[t]x")
        #expect(result.count == 1)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[[t]x")
    }

    @Test
    func singleOpenBracketIsLiteralText() {
        let result = self.parse("a [ b")
        #expect(result == [.text(OrgText(text: "a [ b", span: SourceSpan(start: .start, end: SourceLocation(utf8Offset: 5, line: 1, column: 6))))])
    }

    @Test
    func retryAfterFailedLinkCanStillFindARealLinkLater() {
        let result = self.parse("[[unterminated then [[real]]")
        #expect(result.count == 2)
        guard case .text(let text) = result[0] else {
            Issue.record("expected .text")
            return
        }
        #expect(text.text == "[[unterminated then ")
        guard case .link(let link) = result[1] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.target == "real")
    }

    @Test
    func startingAtSeedsAbsoluteSpans() {
        let seed = SourceLocation(utf8Offset: 100, line: 5, column: 3)
        let result = OrgInlineParser.parse(Substring("[[t]]"), startingAt: seed)
        guard case .link(let link) = result[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.span.start == seed)
    }
}
