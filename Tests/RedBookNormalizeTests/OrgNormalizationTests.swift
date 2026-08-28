import Testing
import RedBookCore
import RedBookOrg
@testable import RedBookNormalize

struct OrgNormalizationTests {

    private func normalize(_ source: String) throws -> NormalizationResult {
        let tree = try OrgParser().parse(source)
        return Normalizer().normalize(org: tree)
    }

    @Test
    func headingWithTodoAndTagsNormalizes() throws {
        let result = try self.normalize("* TODO Ship it :work:urgent:")
        #expect(result.document.blocks.count == 1)
        guard case .heading(let heading) = result.document.blocks[0] else {
            Issue.record("expected .heading")
            return
        }
        #expect(heading.level == 1)
        #expect(heading.todoKeyword == "TODO")
        #expect(heading.tags == ["work", "urgent"])
        #expect(heading.title == [.text("Ship it")])
    }

    @Test
    func paragraphNormalizesToTextInline() throws {
        let result = try self.normalize("hello world")
        guard case .paragraph(let paragraph) = result.document.blocks[0] else {
            Issue.record("expected .paragraph")
            return
        }
        #expect(paragraph.inlines == [.text("hello world")])
    }

    @Test
    func sourceBlockNormalizesWithStrippedBodyAndInfo() throws {
        let result = try self.normalize("#+BEGIN_SRC swift :results none\n  let x = 1\n#+END_SRC")
        guard case .codeBlock(let codeBlock) = result.document.blocks[0] else {
            Issue.record("expected .codeBlock")
            return
        }
        #expect(codeBlock.language == "swift")
        #expect(codeBlock.info == "swift :results none")
        #expect(codeBlock.text == "  let x = 1\n")
        #expect(result.diagnostics.isEmpty == true)
    }

    @Test
    func unterminatedSourceBlockProducesWarningDiagnostic() throws {
        let result = try self.normalize("#+BEGIN_SRC swift\nlet x = 1")
        #expect(result.diagnostics.count == 1)
        #expect(result.diagnostics[0].severity == .warning)
        guard case .codeBlock(let codeBlock) = result.document.blocks[0] else {
            Issue.record("expected .codeBlock")
            return
        }
        #expect(codeBlock.text == "let x = 1")
    }

    @Test
    func sourceBlockWithNoHeaderArgumentsHasNilInfo() throws {
        let result = try self.normalize("#+BEGIN_SRC\nbody\n#+END_SRC")
        guard case .codeBlock(let codeBlock) = result.document.blocks[0] else {
            Issue.record("expected .codeBlock")
            return
        }
        #expect(codeBlock.info == nil)
        #expect(codeBlock.language == nil)
    }

    @Test
    func crlfBodyWithNoFinalTerminatorNormalizesWithoutAddingOne() throws {
        let result = try self.normalize("#+BEGIN_SRC swift\r\nlet x = 1\r\nlet y = 2")
        guard case .codeBlock(let codeBlock) = result.document.blocks[0] else {
            Issue.record("expected .codeBlock")
            return
        }
        #expect(codeBlock.text == "let x = 1\nlet y = 2")
    }

    @Test
    func unknownLineNormalizesToRawBlockWithNoDiagnostic() throws {
        let result = try self.normalize("- a list item")
        #expect(result.diagnostics.isEmpty == true)
        guard case .raw(let raw) = result.document.blocks[0] else {
            Issue.record("expected .raw")
            return
        }
        #expect(raw.format == .org)
        #expect(raw.text == "- a list item")
    }

    @Test
    func blankLinesProduceNoBlocks() throws {
        let result = try self.normalize("a\n\n\nb")
        #expect(result.document.blocks.count == 2)
    }

    @Test
    func linkWithNoLabelHasEmptyLabelNotSynthesizedText() throws {
        let result = try self.normalize("[[target]]")
        guard case .paragraph(let paragraph) = result.document.blocks[0] else {
            Issue.record("expected .paragraph")
            return
        }
        guard case .link(let link) = paragraph.inlines[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.label.isEmpty == true)
        #expect(link.rawDestination == "target")
    }

    @Test
    func linkWithSchemeResolvesToURL() throws {
        let result = try self.normalize("[[https://example.com][Example]]")
        guard case .paragraph(let paragraph) = result.document.blocks[0] else {
            Issue.record("expected .paragraph")
            return
        }
        guard case .link(let link) = paragraph.inlines[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.destination?.scheme == "https")
        #expect(link.label == [.text("Example")])
    }

    @Test
    func linkWithoutSchemeDoesNotResolveToURL() throws {
        let result = try self.normalize("[[*Heading][Heading]]")
        guard case .paragraph(let paragraph) = result.document.blocks[0] else {
            Issue.record("expected .paragraph")
            return
        }
        guard case .link(let link) = paragraph.inlines[0] else {
            Issue.record("expected .link")
            return
        }
        #expect(link.destination == nil)
        #expect(link.rawDestination == "*Heading")
    }

    @Test
    func crlfLineEndingsAreNormalizedToLF() throws {
        let result = try self.normalize("#+BEGIN_SRC swift\r\nlet x = 1\r\nlet y = 2\r\n#+END_SRC")
        guard case .codeBlock(let codeBlock) = result.document.blocks[0] else {
            Issue.record("expected .codeBlock")
            return
        }
        #expect(codeBlock.text == "let x = 1\nlet y = 2\n")
    }

    @Test
    func multiLineParagraphSoftBreakStaysAsNewlineInText() throws {
        let result = try self.normalize("line one\nline two")
        guard case .paragraph(let paragraph) = result.document.blocks[0] else {
            Issue.record("expected .paragraph")
            return
        }
        #expect(paragraph.inlines == [.text("line one\nline two")])
    }

    @Test(arguments: [
        ("*bold*", Inline.strong([.text("bold")])),
        ("/italic/", Inline.emphasis([.text("italic")])),
        ("_underline_", Inline.underline([.text("underline")])),
        ("+strike+", Inline.strikethrough([.text("strike")]))
    ])
    func eachEmphasisMarkerNormalizesToItsInlineCase(source: String, expected: Inline) throws {
        let result = try self.normalize(source)
        guard case .paragraph(let paragraph) = result.document.blocks[0] else {
            Issue.record("expected .paragraph")
            return
        }
        #expect(paragraph.inlines == [expected])
    }

    @Test(arguments: ["~code~", "=code="])
    func bothLiteralMarkersNormalizeToCode(source: String) throws {
        let result = try self.normalize(source)
        guard case .paragraph(let paragraph) = result.document.blocks[0] else {
            Issue.record("expected .paragraph")
            return
        }
        #expect(paragraph.inlines == [.code("code")])
    }

    @Test
    func documentMetadataStaysEmpty() throws {
        let result = try self.normalize("* Title\n\nBody.")
        #expect(result.document.metadata == Metadata())
    }

    @Test
    func diagnosticsOrderTreeDiagnosticsBeforeNormalizationDiagnostics() {
        // Hand-built tree, not a parser output: a pre-existing tree
        // diagnostic plus a node that triggers a normalization diagnostic.
        let span = SourceSpan(start: .start, end: .start)
        let treeDiagnostic = Diagnostic(severity: .note, message: "tree note")
        let unterminated = OrgSourceBlock(
            headerArguments: "swift", headerArgumentsSpan: nil, body: "x", bodySpan: nil,
            indentation: 0, beginSpan: span, endSpan: nil, span: span, fullSpan: span
        )
        let tree = OrgSyntaxTree(source: "x", nodes: [.sourceBlock(unterminated)], diagnostics: [treeDiagnostic])
        let result = Normalizer().normalize(org: tree)
        #expect(result.diagnostics.count == 2)
        #expect(result.diagnostics[0] == treeDiagnostic)
        #expect(result.diagnostics[1].severity == .warning)
    }
}
