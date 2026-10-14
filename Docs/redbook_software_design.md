# RedBook Software Design

**Structured document engine for org-mode and Markdown**

**Planned extension: verbatim general text and source code with optional LSP analysis**

*Author: Heiko*

---

## Overview

RedBook is a Swift 6 structured-document engine for transforming org-mode and Markdown documents into internal representations that can power a highly customizable editor.

The planned extension brings general text and standalone source code into the same document-processing architecture. General text remains verbatim; source code gains optional language analysis through the Language Server Protocol (LSP). These capabilities are design targets and are not implemented in v0.4.0. The extension concerns the reusable engine; a native editing surface remains separate work.

RedBook is not merely a Markdown editor, an org-mode clone, or a graph-note application. Its central purpose is to provide a document engine with:

- loss-preserving parsing
- normalized document semantics
- precise typography
- rich font and spacing control
- cross-document linking
- referenceable fragments
- quoted inclusions
- future editor integration

The guiding separation is:

```text
source syntax ≠ document meaning ≠ visual appearance
```

A heading in the source document should not imply a fixed font, size, weight, or spacing. The document model should describe that something is a heading; the style and layout layers decide how it is rendered.

## Core Architecture

The org-mode and Markdown processing pipeline is:

```text
Source text
  ↓
Format-specific parser
  ↓
Loss-preserving syntax tree
  ↓
Normalized semantic document model
  ↓
Style / typography engine
  ↓
Editor / renderer
```

The major layers are:

- Parser
- Syntax AST
- Semantic AST
- Style engine
- Document index
- Reference graph
- Editor model
- Renderer

RedBook should remain format-aware without being format-bound. org-mode and Markdown are input/source formats, but the editor should operate on RedBook's internal document model.

The planned shared architecture retains an authoritative source document before deriving format-specific representations:

```text
Source document: exact text, format/language identity, URI, revision
  ├─ Org / Markdown → loss-preserving syntax tree → normalized Document
  ├─ General text   → verbatim content           → normalized Document
  └─ Source code    → whole-file code content    → normalized Document
                   → optional language server  → source-range annotations

Document + available annotations → style engine → editor / renderer
```

Language-server results enrich the document asynchronously. They do not replace the source text or require every supported language to produce a local syntax tree. Content remains usable when analysis is unavailable.

## Swift Package Layout

A possible Swift package structure:

```text
RedBook/
  Sources/
    RedBookCore/
      Document.swift
      Block.swift
      Inline.swift
      SourceSpan.swift

    RedBookOrg/
      OrgParser.swift
      OrgSyntax.swift

    RedBookMarkdown/
      MarkdownParser.swift
      MarkdownSyntax.swift

    RedBookNormalize/
      Normalizer.swift

    RedBookStyle/
      StyleRule.swift
      TextStyle.swift
      BlockStyle.swift

    RedBookIndex/
      DocumentIndex.swift
      DocumentLink.swift

    RedBookReferences/
      FragmentID.swift
      QuotedReference.swift
      ReferenceTarget.swift

    RedBookEditor/
      EditorModel.swift
```

This keeps parsing, semantics, typography, indexing, references, and editor behavior separate.

The extension proposes an optional `RedBookLSP` module for language-server communication and lifecycle management. It consumes shared source and analysis models from `RedBookCore`; the core must remain independent of LSP transport, server processes, and language-specific tooling. This module is not yet declared in `Package.swift`. The existing parser, normalization, style, index, reference, and editor boundaries remain in place.

## Two-Layer AST Design

RedBook should keep source representation separate from normalized meaning. Org-mode and Markdown use the two AST layers below. General text and source code share the source-document foundation without requiring a format-specific syntax tree.

### Shared source document (planned)

A source document owns exact source text, format identity, optional programming-language identity, document URI, and revision. It is the authority for source extraction, analysis requests, and future rewriting. Existing syntax trees should be associated with the source revision they describe.

Preserve tabs, blank lines, trailing spaces, and original line terminators. The semantic model is a derived projection: existing org-mode and Markdown normalization changes line endings and drops blank-line trivia, so it cannot reconstruct the original source. Language servers must receive the original source rather than normalized text. This design operates on decoded text; file encoding and binary-file support are outside this extension.

### Loss-preserving syntax tree

The first layer is format-specific and should preserve the original source as much as practical.

Examples:

```text
OrgSyntaxTree
MarkdownSyntaxTree
```

This layer should keep:

- exact source ranges
- raw text
- whitespace and trivia where relevant
- comments
- org drawers
- Markdown fence info strings
- heading markers
- metadata syntax
- source-specific constructs

This layer is necessary for round-tripping, diagnostics, editor features, and safe rewriting.

### Normalized semantic AST

The second layer is RedBook's normalized document model.

Example:

```swift
public struct Document: Sendable, Equatable {
    public var metadata: Metadata
    public var blocks: [Block]
}
```

Core block model:

```swift
public enum Block: Sendable, Equatable {
    case heading(Heading)
    case paragraph([Inline])
    case list(ListBlock)
    case codeBlock(CodeBlock)
    case quote([Block])
    case table(Table)
    case thematicBreak
    case raw(RawBlock)
}
```

Inline model:

```swift
public enum Inline: Sendable, Equatable {
    case text(String)
    case emphasis([Inline])
    case strong([Inline])
    case code(String)
    case link(Link)
    case image(Image)
    case lineBreak
    case raw(RawInline)
}
```

The semantic AST should be suitable for analysis, rendering, indexing, and editor operations.

### Verbatim content and analysis annotations (planned)

General text needs an explicit verbatim content representation that retains whitespace and line layout. Do not infer headings, links, lists, emphasis, or prose paragraphs from it. Keep its content exact rather than applying the existing prose normalization rules.

Standalone source code can initially project into one `CodeBlock` containing the complete file and language identity. Preserve its whitespace and keep the original source document available regardless of any normalization used for presentation. This reuses the existing code-content model without inventing a universal programming-language AST.

Represent document symbols, token classifications, and analysis diagnostics as optional annotations over source ranges, associated with a source revision. Symbols may form an outline and expose declaration regions; functions and classes do not need to become prose blocks. LSP document symbols and semantic tokens are selected analysis results, not a complete loss-preserving syntax tree. A local parser may be added later where complete syntax or offline analysis is required.

## Source Locations

Use explicit, serializable source locations instead of relying only on `String.Index`.

```swift
public struct SourceLocation: Sendable, Equatable {
    public let utf8Offset: Int
    public let line: Int
    public let column: Int
}

public struct SourceSpan: Sendable, Equatable {
    public let start: SourceLocation
    public let end: SourceLocation
}
```

This helps with:

- diagnostics
- testing
- indexing
- editor selections
- persistence
- debugging
- source-to-AST mapping

### External position mapping (planned)

RedBook's scanner currently uses UTF-8 byte offsets, one-based lines, and one-based grapheme-cluster columns. LSP positions use zero-based lines and offsets in a negotiated encoding, with UTF-16 as the default. These columns cannot be copied directly into `SourceLocation`. See the [LSP position specification](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.18/types/position.md).

A reusable position map must convert between external positions and canonical source byte ranges for the exact source revision. Handle UTF-8 and UTF-16, emoji, combining characters, CRLF/CR/LF, and end-of-file positions. External ranges can end inside a grapheme cluster; preserve their byte boundaries rather than silently rounding them to Swift `Character` boundaries. Adapters must account for the current source-slicing helpers' character-boundary restriction.

Build the line index once per source snapshot and reuse it across analysis results. Avoid rescanning the entire file separately for each symbol, token, or diagnostic.

## Swift 6 Design Choices

RedBook should use mostly value types:

- `struct`
- `enum`
- `Sendable`
- `Equatable`

Public AST nodes should behave predictably and preferably be immutable or value-semantic.

Prefer enums over protocol-heavy node hierarchies:

```swift
public enum Block: Sendable, Equatable {
    case heading(Heading)
    case paragraph(Paragraph)
}
```

Avoid unnecessary existential node protocols such as:

```swift
protocol BlockNode {}
```

unless there is a clear need.

Parser internals may use mutable state, but the produced AST should be safe to pass around, compare, cache, and analyze.

## Parser Architecture

Start with hand-written parsers rather than parser combinators.

Reasons:

- org-mode is irregular
- recursive document structures are easier to debug manually
- Swift parser combinators can become allocation-heavy
- complex generic parser combinators may hurt compile times
- diagnostics are easier to control in handwritten parsers

A parser protocol could be:

```swift
public protocol Parser {
    associatedtype Output

    func parse(_ source: String) throws -> Output
}
```

Concrete parsers can use mutable scanner types internally.

### Optional LSP analysis (planned)

Keep the handwritten org-mode and Markdown parsers. Programming-language analysis can be delegated to external language servers through `RedBookLSP`, avoiding a separate parser implementation for every language. LSP standardizes language-service requests and responses; it does not standardize full syntax-tree export. See the [LSP overview](https://microsoft.github.io/language-server-protocol/) and [protocol specification](https://github.com/Microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.17/specification.md).

The initial integration covers:

- JSON-RPC transport, initialization, capability negotiation, and shutdown
- caller-provided server executable, workspace root, and configuration
- document open/change/close synchronization, supporting full or incremental updates according to server capabilities
- document symbols for outlines, semantic tokens for classification, and diagnostics
- asynchronous requests, cancellation, and server-failure handling

Request only supported features. Accept hierarchical `DocumentSymbol` results or flat `SymbolInformation` results without inferring a hierarchy from the latter's ranges or container names. Token classifications are optional and need not cover every source character. See the [document symbols specification](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.18/language/documentSymbol.md) and [semantic tokens specification](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.18/language/semanticTokens.md).

Server startup, unavailable capabilities, malformed source, and analysis failure must not prevent access to preserved text. Completion, formatting, refactoring, and a native editing surface are outside the initial analysis scope.

### Analysis revisions (planned)

Associate analysis with the document URI and source revision it describes. Capture the revision when dispatching a request and prevent a late response for an older revision from replacing current annotations. Use diagnostic versions when supplied by the server; unversioned notifications require lifecycle-aware handling rather than an assumption that they describe the latest snapshot.

Source replacement invalidates affected analysis and position maps. Preserve the source independently of analysis caches, and expose unavailable or stale analysis explicitly. Restarting a server requires synchronizing the current source again before accepting fresh analysis.

## org-mode Scope

org-mode is the harder input format.

Important org-specific constructs include:

- headings
- TODO keywords
- tags
- planning lines
- property drawers
- drawers
- source/code blocks
- metadata keywords
- links
- tables
- timestamps
- clock entries
- Babel-related blocks

Do not implement all of org-mode at once.

**Initial subset:**

- headings
- paragraphs
- lists
- code blocks
- metadata
- links
- property drawers

**Later subset:**

- tables
- timestamps
- clock entries
- macros
- LaTeX fragments
- Babel execution metadata
- dynamic blocks

## Markdown Scope

Markdown support should normalize into the same semantic AST where possible, while preserving Markdown-specific source details in the syntax tree.

Important Markdown constructs:

- ATX headings
- Setext headings
- paragraphs
- emphasis
- strong emphasis
- inline code
- fenced code blocks
- indented code blocks
- block quotes
- lists
- links
- images
- thematic breaks
- tables, if a table extension is supported
- front matter, if supported

Markdown extensions should be modeled explicitly rather than hidden inside generic raw strings whenever they are important to editor behavior.

## Typography and Style Engine

Typography is a first-class concern.

The semantic document model must not hardcode visual choices. Styling should be user data, not application policy.

Example text style:

```swift
public struct TextStyle: Sendable, Equatable {
    public var fontFamily: String
    public var fontSize: Double
    public var fontWeight: FontWeight
    public var lineHeight: LineHeight
    public var tracking: Double
    public var paragraphSpacingBefore: Double
    public var paragraphSpacingAfter: Double
}
```

Example selectors:

```swift
public enum StyleSelector: Sendable, Hashable {
    case document
    case paragraph
    case heading(level: Int)
    case codeBlock
    case inlineCode
    case quote
    case list(depth: Int)
    case orgTodoKeyword(String)
    case orgPropertyDrawer
}
```

Example style rule:

```swift
public struct StyleRule: Sendable, Equatable {
    public var selector: StyleSelector
    public var textStyle: TextStyle
    public var blockStyle: BlockStyle
}
```

The core principle:

```text
Same document. Different presentations. No document rewrite required.
```

For the planned extension, verbatim text receives user-controlled typography and source-code token classifications can select theme rules. Language servers describe token roles; they must not decide fonts, colors, weight, or spacing. Analysis changes presentation annotations without rewriting source content.

## Rendering Direction

Avoid making this the main architecture:

```text
AST → HTML → WebView → CSS
```

That route can be flexible, but it risks losing precise native editor control.

Preferred macOS direction:

```text
RedBook AST
  ↓
Style engine
  ↓
AttributedString / NSAttributedString
  ↓
TextKit 2 or custom layout
```

This keeps control over:

- fonts
- line height
- paragraph spacing
- selection
- editing behavior
- native input handling
- layout precision

## Cross-Document Links

RedBook should support links between documents, without imposing org-roam, zettelkasten, daily notes, or graph-first workflows.

The requirement is:

```text
Documents can link to other documents.
RedBook understands those links structurally.
```

Example model:

```swift
public struct DocumentID: Sendable, Hashable {
    public let rawValue: String
}

public struct DocumentLink: Sendable, Equatable {
    public var source: DocumentID
    public var target: LinkTarget
    public var label: String?
    public var span: SourceSpan
}

public enum LinkTarget: Sendable, Equatable {
    case document(DocumentID)
    case path(String)
    case url(URL)
    case unresolved(String)
}
```

Markdown example:

```markdown
[Design Notes](design.md)
```

org-mode example:

```org
[[design.org][Design Notes]]
```

Document index:

```swift
public struct DocumentIndex: Sendable {
    public var documentsByID: [DocumentID: DocumentSummary]
    public var linksBySource: [DocumentID: [DocumentLink]]
    public var linksByTarget: [DocumentID: [DocumentLink]]
}
```

This enables:

- opening linked documents
- showing backlinks
- detecting broken links
- renaming or moving documents safely

General text and source files should participate in document identity and indexing through the same shared source-document model. Do not infer document links from arbitrary text or treat programming-language symbol references as Markdown/org links. Richer code navigation can later use additional LSP capabilities and its own normalized relationships. The current index types are data structures; automatic indexing and resolution still require implementation.

## Referenceable Fragments and Quoted Inclusions

RedBook should distinguish:

```text
document structure ≠ reference model ≠ rendered quotation
```

A paragraph, heading, list item, quote, table, or code block may be referenceable, but "block" should not become the universal content primitive.

This avoids forcing the editor into a Roam-style nested-block model and preserves typographic integrity.

The key distinction is:

```text
Blocks are layout/document units.
Fragments are addressable semantic regions.
Quotes are rendered references to those regions.
```

For the planned extension, verbatim text ranges and LSP symbol regions can also be referenced or quoted. Extract quotations from authoritative source ranges so code indentation and line layout survive. The [LSP document symbol model](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.18/language/documentSymbol.md) supplies declaration and selection ranges, but neither ranges nor symbol names guarantee durable identity across edits.

Keep temporary navigation locations separate from persistent `FragmentID` values. Durable code-fragment references need an identity and reconciliation policy before automatic updates can be promised; moved, renamed, or deleted symbols must not silently retarget a quotation. The current reference types provide model concepts, while resolution and durable identity reconciliation remain implementation work.

Example fragment identity:

```swift
public struct FragmentID: Sendable, Hashable {
    public let rawValue: String
}
```

Reference targets:

```swift
public enum ReferenceTarget: Sendable, Equatable {
    case document(DocumentID)
    case section(DocumentID, HeadingID)
    case fragment(DocumentID, FragmentID)
    case url(URL)
    case unresolved(String)
}
```

Quoted inclusions:

```swift
public struct QuotedReference: Sendable, Equatable {
    public var target: ReferenceTarget
    public var displayMode: QuoteDisplayMode
    public var citation: CitationStyle?
    public var span: SourceSpan
}

public enum QuoteDisplayMode: Sendable, Equatable {
    case inline
    case blockQuote
    case excerpt(maxLength: Int?)
    case full
}
```

Possible future source syntax:

```markdown
> ![[Design Notes#Typography]]
```

```org
#+QUOTE: [[Design Notes#Typography]]
```

Possible behavior:

- reference another document
- quote a section
- embed an excerpt
- show backlinks
- navigate to source
- update quoted content when source changes
- detect broken references

This gives RedBook some Roam-like reuse capability without making block references the foundation of the editor.

## Comparison to Roam-like Systems

RedBook can support Roam-like features, but it should not be designed as a Roam clone.

Roam-style systems are typically:

```text
graph-first outliners
```

RedBook should be:

```text
structured-document-first, typography-aware, source-preserving
```

Roam-like features that RedBook may support later:

- backlinks
- linked references
- unlinked mentions
- referenceable fragments
- quoted inclusions
- document graph navigation
- search-based query views

But RedBook should avoid making "everything is a block" the core model.

## Product Identity

RedBook is best described as:

> A Swift 6 structured-document engine for org-mode and Markdown, with loss-preserving parsing, normalized semantics, precise typography, cross-document linking, referenceable fragments, and quoted inclusions.

The planned general-text and source-code extension broadens the input formats while retaining that identity. Verbatim source and optional LSP annotations make code navigable and referenceable without requiring RedBook to implement compiler semantics for every language.

Its strongest differentiator is not graph-based knowledge management alone. Its differentiator is the combination of:

- plain-text source formats
- semantic parsing
- source fidelity
- precise typography
- native rendering potential
- user-controlled style rules
- structural document links
- referenceable fragments

## Non-Goals

RedBook should not initially try to be:

- a complete org-mode implementation
- a complete Markdown ecosystem implementation
- an org-roam clone
- a Roam clone
- a WebView-first Markdown previewer
- a fully opinionated writing environment
- a graph-first knowledge-management product
- a compiler or a complete programming-language AST for every source language
- an IDE feature suite as part of the initial LSP analysis extension

These may influence features, but they should not define the core architecture.

## Initial Implementation Phases

### Phase 1: Core model

- `SourceLocation`
- `SourceSpan`
- `Document`
- `Block`
- `Inline`
- basic metadata
- basic diagnostics

### Phase 2: Minimal parsers

- org headings
- org paragraphs
- org links
- org source blocks
- Markdown headings
- Markdown paragraphs
- Markdown links
- Markdown fenced code blocks

### Phase 3: Normalization

- convert org syntax tree to RedBook semantic AST
- convert Markdown syntax tree to RedBook semantic AST
- preserve source spans
- preserve raw nodes where needed

### Phase 4: Style engine

- style selectors
- text styles
- block styles
- style resolution
- conversion to `AttributedString` or `NSAttributedString`

### Phase 5: Document index

- document identity
- document summaries
- outgoing links
- backlinks
- broken links

### Phase 6: References and quotes

- fragment IDs
- section IDs
- quoted references
- quote display modes
- reference resolution

### Phase 7: Editor integration

- editing model
- selection mapping
- source-to-AST synchronization
- incremental parsing strategy
- renderer integration

### Planned extension: General text and source code

This engine extension can proceed independently of the native editor integration in Phase 7:

1. Introduce shared source documents with exact text, identity, URI, and revision; add verbatim text and whole-file code projections.
2. Add reusable source-position maps and revision-associated annotation models.
3. Implement the optional `RedBookLSP` module with document synchronization, symbols, semantic tokens, and diagnostics.
4. Connect available analysis to typography, indexing, and temporary referenceable regions. Define durable fragment reconciliation before supporting persistent symbol quotations across revisions.

Each new source target needs a matching test target under the existing coverage gate. Acceptance scenarios include:

- exact source round trips for empty files, tabs, blank lines, trailing spaces, mixed line endings, and missing final newlines
- general text containing org/Markdown markers remains verbatim
- Unicode and line-ending position conversions, including external ranges within grapheme clusters
- full and incremental synchronization, delayed responses, revision invalidation, and server restart
- unsupported capabilities, flat and hierarchical symbols, partial token coverage, malformed code, and server failure
- quotation extraction preserves code layout and stale symbol ranges do not become current reference targets

Use deterministic fake-server tests for protocol and lifecycle behavior, complemented by integration checks against a configured real server. The extension does not change the existing org-mode and Markdown parsing contracts.

## Design Principle Summary

The central design principles are:

- Preserve source syntax where it matters.
- Keep authoritative source text and its revision separate from derived representations.
- Normalize meaning separately from syntax.
- Keep typography out of the parser.
- Make visual style user-controlled.
- Treat optional language analysis as revision-associated annotations.
- Support document links structurally.
- Support referenceable fragments without adopting a block-only model.
- Treat quoted inclusions as rendered references, not copied content.
- Keep RedBook flexible enough to support multiple editor experiences.

The shortest version:

> RedBook should make structured plain-text documents editable, linkable, referenceable, and beautifully typeset — without forcing an opinionated workflow or rendering model.
