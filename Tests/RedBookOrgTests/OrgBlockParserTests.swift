import Testing
import RedBookCore
@testable import RedBookOrg

struct OrgBlockParserTests {

    private func parse(_ source: String, configuration: OrgParserConfiguration = .default) -> [OrgNode] {
        return OrgBlockParser(configuration: configuration).parse(source)
    }

    // MARK: - Blank lines

    @Test
    func emptySourceProducesNoNodes() {
        #expect(self.parse("").isEmpty == true)
    }

    @Test
    func blankLinesBetweenParagraphsBecomeOneBlankNode() {
        let nodes = self.parse("a\n\n\nb")
        #expect(nodes.count == 3)
        guard case .blank(let blank) = nodes[1] else {
            Issue.record("expected .blank")
            return
        }
        #expect(blank.lineCount == 2)
    }

    // MARK: - Headings

    @Test
    func simpleHeadingHasLevelAndTitle() {
        let nodes = self.parse("* Title")
        #expect(nodes.count == 1)
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.level == 1)
        #expect(heading.title == [.text(OrgText(text: "Title", span: heading.titleSpan))])
        #expect(heading.todoKeyword == nil)
        #expect(heading.tags.isEmpty == true)
    }

    @Test
    func headingLevelCountsStars() {
        let nodes = self.parse("*** Deep")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.level == 3)
    }

    @Test
    func starAtColumnOneWithoutSpaceIsNotAHeading() {
        // R6: `*bold*` at line start is a paragraph, not a heading.
        let nodes = self.parse("*bold*")
        #expect(nodes.count == 1)
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func todoKeywordWithNoTitleYieldsEmptyTitle() {
        // R6/R7: `* TODO` with nothing after gives an empty title with the keyword set.
        let nodes = self.parse("* TODO")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.todoKeyword == "TODO")
        #expect(heading.title.isEmpty == true)
    }

    @Test
    func unconfiguredCapitalizedWordIsNotATodoKeyword() {
        // R7: an arbitrary leading ALL-CAPS word is not a keyword.
        let nodes = self.parse("* API design")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.todoKeyword == nil)
        #expect(heading.title == [.text(OrgText(text: "API design", span: heading.titleSpan))])
    }

    @Test
    func customTodoKeywordsAreRespected() {
        let configuration = OrgParserConfiguration(todoKeywords: ["WAITING"])
        let nodes = self.parse("* WAITING on review", configuration: configuration)
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.todoKeyword == "WAITING")
        #expect(heading.title == [.text(OrgText(text: "on review", span: heading.titleSpan))])
    }

    @Test
    func colonInTitleDoesNotParseAsTags() {
        // R8: `* Note: something` must not parse tags.
        let nodes = self.parse("* Note: something")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags.isEmpty == true)
        #expect(heading.title == [.text(OrgText(text: "Note: something", span: heading.titleSpan))])
    }

    @Test
    func trailingTagsAreParsedSeparatelyFromTitle() throws {
        // R8: exactly one tag, title excludes it. The title itself contains
        // a real link, parsed by the inline parser.
        let nodes = self.parse("* See [[file:a.org][A]] :ref:")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags == ["ref"])
        #expect(heading.title.count == 2)
        guard case .text(let text) = heading.title[0] else {
            Issue.record("expected leading .text")
            return
        }
        #expect(text.text == "See ")
        guard case .link(let link) = heading.title[1] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.target == "file:a.org")
        let labelSpan = try #require(link.labelSpan)
        #expect(link.label == [.text(OrgText(text: "A", span: labelSpan))])
    }

    @Test
    func multipleTagsAreParsedInOrder() {
        let nodes = self.parse("* TODO Ship it :work:urgent:")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.todoKeyword == "TODO")
        #expect(heading.tags == ["work", "urgent"])
        #expect(heading.title == [.text(OrgText(text: "Ship it", span: heading.titleSpan))])
    }

    @Test
    func tagsOnlyHeadingHasEmptyTitle() {
        let nodes = self.parse("* :onlytag:")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags == ["onlytag"])
        #expect(heading.title.isEmpty == true)
    }

    @Test
    func malformedTagsRunIsTreatedAsTitleText() {
        let nodes = self.parse("* Title ::")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags.isEmpty == true)
        #expect(heading.title == [.text(OrgText(text: "Title ::", span: heading.titleSpan))])
    }

    @Test
    func trailingSpacesAfterTitleAreIncludedButDoNotPreventEndOfLine() {
        let nodes = self.parse("* Title  ")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags.isEmpty == true)
        #expect(heading.title == [.text(OrgText(text: "Title  ", span: heading.titleSpan))])
    }

    @Test
    func tagsRunWithEmptySegmentIsInvalid() {
        let nodes = self.parse("* Title :a::b:")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags.isEmpty == true)
        #expect(heading.title == [.text(OrgText(text: "Title :a::b:", span: heading.titleSpan))])
    }

    @Test
    func tagCharsetAllowsLettersDigitsUnderscoreAtHashPercent() {
        let nodes = self.parse("* Title :a1_b@c#d%e:")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags == ["a1_b@c#d%e"])
    }

    @Test
    func tagWithDisallowedCharacterIsInvalid() {
        let nodes = self.parse("* Title :bad!tag:")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.tags.isEmpty == true)
        #expect(heading.title == [.text(OrgText(text: "Title :bad!tag:", span: heading.titleSpan))])
    }

    @Test
    func emptyHeadingWithNoSpaceHasNoTitle() {
        let nodes = self.parse("**")
        guard case .heading(let heading) = nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.level == 2)
        #expect(heading.title.isEmpty == true)
        #expect(heading.todoKeyword == nil)
    }

    // MARK: - Paragraphs

    @Test
    func singleLineParagraph() {
        let nodes = self.parse("hello world")
        guard case .paragraph(let paragraph) = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
        #expect(paragraph.inlines == [.text(OrgText(text: "hello world", span: paragraph.span))])
    }

    @Test
    func multiLineParagraphPreservesInteriorNewline() {
        let nodes = self.parse("line one\nline two")
        #expect(nodes.count == 1)
        guard case .paragraph(let paragraph) = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
        #expect(paragraph.inlines == [.text(OrgText(text: "line one\nline two", span: paragraph.span))])
    }

    @Test
    func paragraphStopsBeforeHeading() {
        let nodes = self.parse("text\n* Heading")
        #expect(nodes.count == 2)
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
        guard case .heading = nodes[1] else {
            Issue.record("expected .heading")
            return
        }
    }

    // MARK: - Source blocks

    @Test
    func sourceBlockCapturesLanguageAndBody() {
        let nodes = self.parse("#+BEGIN_SRC swift\nlet x = 1\n#+END_SRC")
        #expect(nodes.count == 1)
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.language == "swift")
        #expect(block.headerArguments == "swift")
        #expect(block.body == "let x = 1\n")
        #expect(block.endSpan != nil)
    }

    @Test
    func sourceBlockIsCaseInsensitive() {
        let nodes = self.parse("#+begin_src js\nconsole.log(1)\n#+end_src")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.language == "js")
    }

    @Test
    func sourceBlockWithHeaderArgumentsExposesFullInfoString() {
        let nodes = self.parse("#+BEGIN_SRC swift :results none\nlet x = 1\n#+END_SRC")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.headerArguments == "swift :results none")
        #expect(block.language == "swift")
    }

    @Test
    func sourceBlockWithNoHeaderArgumentsHasNilLanguage() {
        let nodes = self.parse("#+BEGIN_SRC\nbody\n#+END_SRC")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.headerArguments == "")
        #expect(block.headerArgumentsSpan == nil)
        #expect(block.language == nil)
    }

    @Test
    func unterminatedSourceBlockHasNilEndSpanAndConsumesRestOfFile() {
        let nodes = self.parse("#+BEGIN_SRC swift\nlet x = 1\nlet y = 2")
        #expect(nodes.count == 1)
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.endSpan == nil)
        #expect(block.body == "let x = 1\nlet y = 2")
    }

    @Test
    func sourceBlockStrippedBodyRemovesOpeningIndentation() {
        let nodes = self.parse("  #+BEGIN_SRC swift\n  let x = 1\n  let y = 2\n  #+END_SRC")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.indentation == 2)
        #expect(block.strippedBody == "let x = 1\nlet y = 2\n")
    }

    @Test
    func sourceBlockStrippedBodyHandlesShortLinesGracefully() {
        let nodes = self.parse("    #+BEGIN_SRC swift\n  short\n#+END_SRC")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.indentation == 4)
        #expect(block.strippedBody == "short\n")
    }

    @Test
    func sourceBlockZeroIndentationReturnsBodyUnchanged() {
        let nodes = self.parse("#+BEGIN_SRC swift\nlet x = 1\n#+END_SRC")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.indentation == 0)
        #expect(block.strippedBody == block.body)
    }

    @Test
    func endSrcWithTrailingSpaceStillTerminatesTheBlock() {
        let nodes = self.parse("#+BEGIN_SRC swift\nbody\n#+END_SRC  ")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.endSpan != nil)
        #expect(block.body == "body\n")
    }

    @Test
    func endSrcWithTrailingCharactersIsNotAnEndMarker() {
        let nodes = self.parse("#+BEGIN_SRC swift\n#+END_SRCX\n#+END_SRC")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.body == "#+END_SRCX\n")
    }

    @Test
    func sourceBlockWithNoBodyAndNoEndMarkerFallsBackToBeginSpan() {
        let nodes = self.parse("#+BEGIN_SRC swift")
        #expect(nodes.count == 1)
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.endSpan == nil)
        #expect(block.body == "")
        #expect(block.span.end == block.beginSpan.end)
        #expect(block.fullSpan.end == block.beginSpan.end)
    }

    @Test
    func emptySourceBlockHasNilBodySpan() {
        let nodes = self.parse("#+BEGIN_SRC\n#+END_SRC")
        guard case .sourceBlock(let block) = nodes[0] else {
            Issue.record("expected .sourceBlock")
            return
        }
        #expect(block.bodySpan == nil)
        #expect(block.body == "")
    }

    // MARK: - Unknown (out-of-scope) lines

    @Test
    func unorderedListMarkersAreUnknown() {
        for source in ["- item", "+ item"] {
            let nodes = self.parse(source)
            guard case .unknown = nodes[0] else {
                Issue.record("expected .unknown for \(source)")
                continue
            }
        }
    }

    @Test
    func orderedListMarkersAreUnknown() {
        for source in ["1. item", "2) item"] {
            let nodes = self.parse(source)
            guard case .unknown = nodes[0] else {
                Issue.record("expected .unknown for \(source)")
                continue
            }
        }
    }

    @Test
    func hyphenNotFollowedBySpaceIsNotAListMarker() {
        let nodes = self.parse("-not-a-list")
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func digitsNotFollowedByMarkerAreParagraph() {
        let nodes = self.parse("2026 was a year")
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func digitDotNotFollowedBySpaceIsNotAnOrderedListMarker() {
        let nodes = self.parse("1.notalist")
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func digitDotAtEndOfLineIsNotAnOrderedListMarker() {
        let nodes = self.parse("1.")
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func lineOfOnlyDigitsWithNoMarkerCharIsParagraph() {
        let nodes = self.parse("12345")
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func isOutOfScopeBlockStarterIsFalseForAnAllSpaceLine() {
        // Unreachable through parse() — a whitespace-only line is always
        // classified `.blank` before this function is ever consulted — but
        // the function's own contract (no non-space content => false) is
        // worth pinning directly.
        let line = SourceLine.split("   ")[0]
        #expect(OrgBlockParser.isOutOfScopeBlockStarter(line) == false)
    }

    @Test
    func tableRowsAreUnknown() {
        let nodes = self.parse("| a | b |")
        guard case .unknown = nodes[0] else {
            Issue.record("expected .unknown")
            return
        }
    }

    @Test
    func propertyDrawerLinesAreUnknown() {
        for source in [":PROPERTIES:", ":END:", ":CUSTOM_ID: foo"] {
            let nodes = self.parse(source)
            guard case .unknown = nodes[0] else {
                Issue.record("expected .unknown for \(source)")
                continue
            }
        }
    }

    @Test
    func malformedColonLineIsParagraph() {
        let nodes = self.parse(":not a drawer")
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func otherKeywordLinesAreUnknown() {
        let nodes = self.parse("#+TITLE: My Document")
        guard case .unknown = nodes[0] else {
            Issue.record("expected .unknown")
            return
        }
    }

    @Test
    func commentLinesAreUnknown() {
        for source in ["# a comment", "#"] {
            let nodes = self.parse(source)
            guard case .unknown = nodes[0] else {
                Issue.record("expected .unknown for \(source)")
                continue
            }
        }
    }

    @Test
    func hashWithoutSpaceIsParagraph() {
        let nodes = self.parse("#hashtag")
        guard case .paragraph = nodes[0] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    @Test
    func indentedStarListMarkerIsUnknown() {
        let nodes = self.parse("  * nested item")
        guard case .unknown = nodes[0] else {
            Issue.record("expected .unknown")
            return
        }
    }

    @Test
    func continuationAfterUnknownLineIsASeparateParagraph() {
        // Documented imperfection: a continuation line after an out-of-scope
        // starter is not merged into it.
        let nodes = self.parse("- item\n  continued")
        #expect(nodes.count == 2)
        guard case .unknown = nodes[0] else {
            Issue.record("expected .unknown")
            return
        }
        guard case .paragraph = nodes[1] else {
            Issue.record("expected .paragraph")
            return
        }
    }

    // MARK: - OrgParser (public entry point)

    @Test
    func orgParserProducesNodesAndPreservesSource() throws {
        let source = "* Title\n\nBody text."
        let tree = try OrgParser().parse(source)
        #expect(tree.source == source)
        #expect(tree.nodes.count == 3)
    }

    @Test
    func orgParserDefaultConfigurationRecognizesStandardKeywords() throws {
        let tree = try OrgParser().parse("* DONE Ship it")
        guard case .heading(let heading) = tree.nodes[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.todoKeyword == "DONE")
    }
}
