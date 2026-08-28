import Testing
import RedBookCore
@testable import RedBookOrg

struct OrgRoundTripTests {

    private static let fixtures: [String] = [
        "",
        "* Title",
        "* TODO Ship it :work:urgent:\n\nSome body text.\n",
        "paragraph one\nstill one\n\nparagraph two",
        "#+BEGIN_SRC swift :results none\nlet x = 1\nlet y = 2\n#+END_SRC\n",
        "#+BEGIN_SRC swift\nunterminated body",
        "- a list item\n| a | table |\n:PROPERTIES:\n:END:\n# comment\n",
        "* One\n** Two\n*** Three\n\nText under three.\n",
        "* See [[file:a.org][A]] :ref:\n\nParagraph with [[a link]] inline and [[unterminated\n",
        "no trailing newline",
        "trailing newline\n",
        "\n\n\n",
        "  #+BEGIN_SRC swift\n  indented body\n  #+END_SRC",
        "A *bold* /italic/ ~code~ =verbatim= _underline_ +strike+ paragraph.\n",
        "- one\n  - nested\n- two\n\n1. ordered\n2. items\n",
    ]

    @Test(arguments: Self.fixtures)
    func reconstructedSourceMatchesOriginal(source: String) {
        let tree = OrgBlockParser(configuration: .default).parseTree(source)
        #expect(tree.reconstructedSource == source)
    }

    @Test(arguments: Self.fixtures)
    func nodeSpansAreValidCharacterBoundaries(source: String) {
        let tree = OrgBlockParser(configuration: .default).parseTree(source)
        for node in tree.nodes {
            #expect(tree.text(of: node.fullSpan) != nil)
        }
    }

    @Test(arguments: ["\n", "\r\n", "\r"])
    func roundTripsAcrossLineEndingStyles(terminator: String) {
        let source = "* Heading" + terminator + "Body" + terminator + terminator + "#+BEGIN_SRC swift" + terminator + "x" + terminator + "#+END_SRC" + terminator
        let tree = OrgBlockParser(configuration: .default).parseTree(source)
        #expect(tree.reconstructedSource == source)
    }
}

private extension OrgBlockParser {
    func parseTree(_ source: String) -> OrgSyntaxTree {
        return OrgSyntaxTree(source: source, nodes: self.parse(source))
    }
}
