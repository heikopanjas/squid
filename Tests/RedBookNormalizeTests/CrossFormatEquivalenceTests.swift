import Testing
import RedBookCore
import RedBookMarkdown
import RedBookOrg
@testable import RedBookNormalize

/// An org fixture and a Markdown fixture expressing the same content must
/// normalize to equal `Document`s once spans are stripped. This is the
/// architecture's thesis statement: two source formats, one semantic model.
struct CrossFormatEquivalenceTests {

    private func normalizeOrg(_ source: String) throws -> Document {
        let tree = try OrgParser().parse(source)
        return stripSpans(Normalizer().normalize(org: tree).document)
    }

    private func normalizeMarkdown(_ source: String) throws -> Document {
        let tree = try MarkdownParser().parse(source)
        return stripSpans(Normalizer().normalize(markdown: tree).document)
    }

    @Test
    func headingAndParagraphAreEquivalentAcrossFormats() throws {
        let org = try self.normalizeOrg("* Title\n\nBody text.")
        let markdown = try self.normalizeMarkdown("# Title\n\nBody text.")
        #expect(org == markdown)
    }

    @Test
    func codeBlockWithLanguageIsEquivalentAcrossFormats() throws {
        let org = try self.normalizeOrg("#+BEGIN_SRC swift\nlet x = 1\n#+END_SRC")
        let markdown = try self.normalizeMarkdown("```swift\nlet x = 1\n```")
        #expect(org == markdown)
    }

    @Test
    func linkWithLabelIsEquivalentAcrossFormats() throws {
        let org = try self.normalizeOrg("[[https://example.com][Example]]")
        let markdown = try self.normalizeMarkdown("[Example](https://example.com)")
        #expect(org == markdown)
    }

    @Test
    func unrecognizedConstructBecomesEquivalentRawBlockShapeAcrossFormats() throws {
        // Different `format` tag is expected and correct — each raw block
        // remembers which source language it came from.
        let org = try self.normalizeOrg("- item")
        let markdown = try self.normalizeMarkdown("- item")
        guard case .raw(let orgRaw) = org.blocks[0], case .raw(let markdownRaw) = markdown.blocks[0] else {
            Issue.record("expected .raw on both sides")
            return
        }
        #expect(orgRaw.text == markdownRaw.text)
        #expect(orgRaw.format == .org)
        #expect(markdownRaw.format == .markdown)
    }

    @Test
    func multipleBlocksInOneDocumentAreEquivalentAcrossFormats() throws {
        let org = try self.normalizeOrg("* Heading\n\nParagraph.\n\n#+BEGIN_SRC swift\ncode\n#+END_SRC")
        let markdown = try self.normalizeMarkdown("# Heading\n\nParagraph.\n\n```swift\ncode\n```")
        #expect(org == markdown)
    }

    @Test
    func emphasisStrongAndCodeAreEquivalentAcrossFormats() throws {
        let org = try self.normalizeOrg("*b* /i/ ~c~")
        let markdown = try self.normalizeMarkdown("**b** *i* `c`")
        #expect(org == markdown)
    }

    // Two documented asymmetries, not tested here:
    // - org's `_underline_` and `+strike+` have no simplified-Markdown
    //   counterpart (Markdown has no strikethrough/underline marker in this
    //   phase), so they cannot be cross-format compared.
    // - Markdown's no-intraword-`_` rule means "snake_case" normalizes
    //   differently across formats: org has no such rule (its guard is
    //   purely about the adjacent character, not alphanumeric-ness), so
    //   `_snake_` alone would already diverge. This is a real, accepted gap
    //   in the "one semantic model" thesis this suite otherwise verifies.
}
