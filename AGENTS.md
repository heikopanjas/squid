# Project Instructions for AI Coding Agents

**Last updated:** 2026-08-28

<!-- {preamble} -->

# ⚠️ Before You Start

Run `/init-session` at the beginning of each new session, OR read this entire file before proceeding.

**DO NOT** make code changes or commits until you have done one of the above.

<!-- {mission} -->

## Mission Statement

RedBook is a Swift 6 structured-document engine for org-mode and Markdown. It transforms
source documents into a loss-preserving syntax tree and a normalized semantic document model
that can power a highly customizable, typography-aware editor. It is not a Markdown editor,
an org-mode clone, or a graph-note app — its differentiators are source fidelity, precise
typography as user-controlled style rules (not parser-hardcoded), cross-document linking, and
referenceable/quotable fragments. See `Docs/redbook_software_design.md` for the full design.

## Technology Stack

- **Language:** Swift 6 (`swiftLanguageModes: [.v6]`)
- **Platform:** macOS 14+
- **Package Manager:** Swift Package Manager (`Package.swift`)
- **Testing:** XCTest (`Tests/RedBookCoreTests`)
- **Version Control:** none yet — this directory is not currently a git repository
- **License:** not yet specified

## Session Protocol

When starting a new session, read this entire file and confirm you have
understood the project instructions before proceeding. Summarize the project
purpose and key conventions briefly. Do not make changes until you have
confirmed your understanding.

<!-- {principles} -->

## Primary Instructions

- Avoid making assumptions. If you need additional context to accurately answer the user, ask the user for the missing information. Be specific about which context you need.
- Always provide the name of the file in your response so the user knows where the code goes.
- Always break code up into modules and components so that it can be easily reused across the project.
- All code you write MUST be fully optimized. ‘Fully optimized’ includes maximizing algorithmic big-O efficiency for memory and runtime, following proper style conventions for the code, language (e.g. maximizing code reuse (DRY)), and no extra code beyond what is absolutely necessary to solve the problem the user provides (i.e. no technical debt). If the code is not fully optimized, you will be fined $100.

### Working Together

This file (`AGENTS.md`) is the primary instructions file for AI coding assistants working on this project. Agent-specific instruction files (such as `.github/copilot-instructions.md`, `CLAUDE.md`) reference this document, maintaining a single source of truth.

When initializing a session or analyzing the workspace, refer to instruction files in this order:

1. `AGENTS.md` (this file - primary instructions and single source of truth)
2. Agent-specific reference file (if present - points back to AGENTS.md)

### Update Protocol (CRITICAL)

**PROACTIVELY update this file (`AGENTS.md`) as we work together.** Whenever you make a decision, choose a technology, establish a convention, or define a standard, you MUST update AGENTS.md immediately in the same response.

**Update ONLY this file (`AGENTS.md`)** when coding standards, conventions, or project decisions evolve. Do not modify agent-specific reference files unless the reference mechanism itself needs changes.

**When to update** (do this automatically, without being asked):

- Technology choices (build tools, languages, frameworks)
- Directory structure decisions
- Coding conventions and style guidelines
- Architecture decisions
- Naming conventions
- Build/test/deployment procedures

**How to update AGENTS.md:**

- Maintain the "Last updated" timestamp at the top
- Add content to the relevant section (Project Overview, Coding Standards, etc.)
- Log every change in the "Recent Updates & Decisions" log in `UPDATES.md` with:
  - Date (with time if multiple updates per day)
  - Brief description
  - Reasoning for the change
- New log entries go directly below the changelog marker in `UPDATES.md`, newest first; load the `recent-updates` skill for the full rules
- Preserve the AGENTS.md structure: title header → timestamp → main instructions

## Best Practices

### When Updating This Repository

1. **Maintain Consistency**: Keep code style consistent across the codebase
2. **Test First**: Write tests before implementing features when applicable
3. **Document Changes**: Update documentation when changing functionality
4. **Code Review**: [Describe your code review process]
5. **Date Changes**: Update the "Last updated" timestamp in this file when making changes
6. **Log Updates**: Add entries to the "Recent Updates & Decisions" log in `UPDATES.md`

### Development Guidelines

- **Two-layer AST:** keep the format-specific, loss-preserving syntax tree (e.g. `OrgSyntaxTree`,
  `MarkdownSyntaxTree`) separate from the normalized semantic AST (`Document`, `Block`, `Inline`)
- **Source syntax ≠ document meaning ≠ visual appearance:** never let a parser hardcode font,
  size, weight, or spacing; the semantic model describes structure, the style engine decides
  rendering
- **Prefer value types:** `struct`/`enum` conforming to `Sendable` and `Equatable` for all public
  AST nodes; avoid existential node protocols (e.g. a `BlockNode` protocol) unless clearly needed
- **Hand-written parsers**, not parser combinators — org-mode's irregularity and Swift generic
  compile-time/allocation cost are the reasons
- **Explicit source locations:** use `SourceLocation`/`SourceSpan` (utf8 offset + line + column)
  rather than relying on `String.Index`
- Follow the module boundaries in `Package.swift`: `RedBookCore` has no dependencies; format
  parsers (`RedBookOrg`, `RedBookMarkdown`) depend only on `RedBookCore`; `RedBookNormalize`
  depends on both parsers plus `RedBookCore`; `RedBookStyle`/`RedBookIndex` depend only on
  `RedBookCore`; `RedBookReferences` depends on `RedBookIndex`; `RedBookEditor` sits on top
- Implement org-mode and Markdown incrementally per the phased scope in
  `Docs/redbook_software_design.md` (headings/paragraphs/lists/code/links/property-drawers first;
  tables/timestamps/macros/LaTeX/Babel later) rather than full-format support up front

### Security & Safety

- Never include API keys, tokens, or credentials in code
- Always require explicit human confirmation before commits
- Maintain conventional commit message standards
- Keep change history transparent through commit messages
- [Add project-specific security guidelines]

### Testing

- Unit tests: `Tests/<TargetName>Tests/`, one `XCTestCase` file per source area (e.g.
  `Tests/RedBookCoreTests/DocumentTests.swift`), using `@testable import`
- Testing framework: XCTest
- Run with `swift test`
- No integration tests or coverage requirements defined yet

### Documentation

[Describe your documentation requirements]

- Code comments: [when and how]
- API documentation: [format and location]
- README updates: [when required]
- Changelog: maintained in `UPDATES.md` (see the `recent-updates` skill)

<!-- {languages} -->



<!-- {integration} -->

## Commit Protocol

- **NEVER commit automatically** — always wait for explicit user confirmation
- Stage changes, write a conventional commits message (max 50-char subject, 72-char body lines), then commit
- Load the `git-workflow` skill for the full message format, character limits, and examples before committing
- Never add co-authorship trailers or any attribution naming an AI coding agent to commit messages

## Recent Updates & Decisions

Project decisions and notable changes are logged in `UPDATES.md`, below its changelog marker. The log is append-only: add new entries at the top, never edit or delete existing ones, and keep the "Last updated" timestamp in `AGENTS.md` in sync. Load the `recent-updates` skill for the entry format and full rules.

## Semantic Versioning

Automatically bump the project version after every code change and include it in the same commit. Load the `semantic-versioning` skill for the full PATCH/MINOR/MAJOR decision rules.
