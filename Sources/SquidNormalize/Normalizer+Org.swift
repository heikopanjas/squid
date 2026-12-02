import SquidCore
import SquidOrg

extension Normalizer {
    /// `nil` for `.blank` trivia — everything else maps to exactly one `Block`.
    func normalizeOrgNode(_ node: OrgNode) -> (Block, [Diagnostic])? {
        switch node {
            case .heading(let heading):
                let block = Block.heading(
                    Heading(
                        level: heading.level,
                        title: self.normalizeOrgInlines(heading.title),
                        todoKeyword: heading.todoKeyword,
                        tags: heading.tags,
                        span: heading.span
                    ))
                return (block, [])

            case .paragraph(let paragraph):
                let block = Block.paragraph(Paragraph(inlines: self.normalizeOrgInlines(paragraph.inlines), span: paragraph.span))
                return (block, [])

            case .sourceBlock(let sourceBlock):
                var diagnostics: [Diagnostic] = []
                if sourceBlock.endSpan == nil {
                    diagnostics.append(
                        Diagnostic(
                            severity: .warning,
                            message: "unterminated #+BEGIN_SRC block",
                            span: sourceBlock.beginSpan
                        ))
                }
                let block = Block.codeBlock(
                    CodeBlock(
                        language: sourceBlock.language,
                        info: sourceBlock.headerArguments.isEmpty == true ? nil : sourceBlock.headerArguments,
                        text: self.normalizeLineEndings(sourceBlock.strippedBody),
                        span: sourceBlock.span
                    ))
                return (block, diagnostics)

            case .list(let list):
                var diagnostics: [Diagnostic] = []
                let items = list.items.map { item -> ListItem in
                    var itemBlocks: [Block] = []
                    for node in item.blocks {
                        guard let (itemBlock, nodeDiagnostics) = self.normalizeOrgNode(node) else {
                            continue
                        }
                        itemBlocks.append(itemBlock)
                        diagnostics.append(contentsOf: nodeDiagnostics)
                    }
                    return ListItem(blocks: itemBlocks, span: item.span)
                }
                let kind: ListKind
                switch list.kind {
                    case .unordered:
                        kind = .unordered
                    case .ordered(_, let start):
                        kind = .ordered(start: start)
                }
                let block = Block.list(ListBlock(kind: kind, items: items, span: list.span))
                return (block, diagnostics)

            case .blank:
                return nil

            case .unknown(let unknown):
                // Self-describing as raw source; no diagnostic — one note per
                // unsupported construct would be deafening on a real file.
                let block = Block.raw(RawBlock(format: .org, text: unknown.text, span: unknown.span))
                return (block, [])
        }
    }

    func normalizeOrgInlines(_ inlines: [OrgInline]) -> [Inline] {
        return inlines.map(self.normalizeOrgInline)
    }

    private func normalizeOrgInline(_ inline: OrgInline) -> Inline {
        switch inline {
            case .text(let text):
                return .text(self.normalizeLineEndings(text.text))

            case .link(let link):
                // An empty `label` means the source had no description — do not
                // synthesize `[.text(target)]`; falling back to the destination
                // is a presentation decision for the style layer, not the parser.
                return .link(
                    Link(
                        destination: self.resolveURL(link.target),
                        rawDestination: link.target,
                        label: self.normalizeOrgInlines(link.label),
                        span: link.span
                    ))

            case .emphasis(let emphasis):
                let children = self.normalizeOrgInlines(emphasis.children)
                switch emphasis.marker {
                    case .asterisk:
                        return .strong(children)
                    case .slash:
                        return .emphasis(children)
                    case .underscore:
                        return .underline(children)
                    case .plus:
                        return .strikethrough(children)
                }

            case .literal(let literal):
                // Both `~` and `=` mean the same thing semantically — a single
                // verbatim code span — so there is no marker switch here.
                return .code(self.normalizeLineEndings(literal.text))
        }
    }
}
