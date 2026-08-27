# RedBook Software Design

**Structured document engine for org-mode and Markdown**

*Author: Heiko*

---

## Overview

RedBook is a Swift 6 structured-document engine for transforming org-mode and Markdown documents into internal representations that can power a highly customizable editor.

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

The high-level processing pipeline is:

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

## Two-Layer AST Design

RedBook should use two document representations.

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

## Design Principle Summary

The central design principles are:

- Preserve source syntax where it matters.
- Normalize meaning separately from syntax.
- Keep typography out of the parser.
- Make visual style user-controlled.
- Support document links structurally.
- Support referenceable fragments without adopting a block-only model.
- Treat quoted inclusions as rendered references, not copied content.
- Keep RedBook flexible enough to support multiple editor experiences.

The shortest version:

> RedBook should make structured plain-text documents editable, linkable, referenceable, and beautifully typeset — without forcing an opinionated workflow or rendering model.
