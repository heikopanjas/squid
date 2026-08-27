# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

### 2026-08-28 (v0.1.0, fill in AGENTS.md project details)

- replaced placeholder Mission Statement, Technology Stack, Development Guidelines, and Testing
  sections in AGENTS.md with actual RedBook facts (Swift 6 / SPM / XCTest, two-layer AST,
  hand-written parsers, module dependency graph, phased org/Markdown scope)
- rationale: AGENTS.md was still the generic slopctl template with unfilled brackets; the real
  project decisions already existed in Docs/redbook_software_design.md and Package.swift, so
  init-session pulled them in rather than leaving the file uninformative
- noted this directory is not yet a git repository and has no license specified

### 2025-10-05 (v0.1.0, initial setup)

- initial AGENTS.md setup
- established core coding standards and conventions
- defined repository structure and governance principles
