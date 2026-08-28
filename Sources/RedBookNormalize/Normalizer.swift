import Foundation
import RedBookCore
import RedBookMarkdown
import RedBookOrg

/// Converts source-specific syntax trees into RedBook's normalized semantic model.
///
/// Normalization is total: a construct the model can't represent yet becomes
/// `Block.raw` plus, where the source was genuinely malformed (an
/// unterminated code block), a diagnostic — never a failure. `throws` is not
/// used here, matching `Parser`'s own contract that malformation degrades to
/// diagnostics rather than aborting.
///
/// `Document.metadata` stays empty in this phase: no metadata keywords or
/// front matter are in scope yet. That is expected, not a bug.
public struct Normalizer: Sendable {
    public init() {}

    public func normalize(org syntaxTree: OrgSyntaxTree) -> NormalizationResult {
        var diagnostics = syntaxTree.diagnostics
        var blocks: [Block] = []
        for node in syntaxTree.nodes {
            guard let (block, nodeDiagnostics) = self.normalizeOrgNode(node) else {
                continue
            }
            blocks.append(block)
            diagnostics.append(contentsOf: nodeDiagnostics)
        }
        return NormalizationResult(document: Document(blocks: blocks), diagnostics: diagnostics)
    }

    public func normalize(markdown syntaxTree: MarkdownSyntaxTree) -> NormalizationResult {
        var diagnostics = syntaxTree.diagnostics
        var blocks: [Block] = []
        for node in syntaxTree.nodes {
            guard let (block, nodeDiagnostics) = self.normalizeMarkdownNode(node) else {
                continue
            }
            blocks.append(block)
            diagnostics.append(contentsOf: nodeDiagnostics)
        }
        return NormalizationResult(document: Document(blocks: blocks), diagnostics: diagnostics)
    }

    /// `nil` unless `raw` parses to a URL with an explicit scheme — `URL(string:)`
    /// alone accepts junk like `"*Heading"` as a relative reference. Path/`id:`/
    /// section resolution belongs to the future document index, not here.
    func resolveURL(_ raw: String) -> URL? {
        guard let url = URL(string: raw), url.scheme != nil else {
            return nil
        }
        return url
    }

    /// Rewrites `\r\n`/`\r` to `\n` throughout `text`, applied to both prose
    /// and code block text so `Document` equality is line-ending independent.
    /// The syntax tree stays byte-exact; only the semantic model normalizes.
    func normalizeLineEndings(_ text: String) -> String {
        // `text.contains("\r")` would miss this: "\r\n" is a single Swift
        // Character (grapheme cluster), so Character-level substring search
        // never matches a bare "\r" against it. Check UTF-8 bytes instead.
        guard text.utf8.contains(0x0D) == true else {
            return text
        }
        var result = ""
        for line in SourceLine.split(text) {
            result += line.text
            result += line.terminator.isEmpty == true ? "" : "\n"
        }
        return result
    }
}
