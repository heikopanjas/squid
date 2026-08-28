import RedBookCore

/// Parses `[label](destination "title")` links out of a prose region (a
/// heading title or a paragraph's text), leaving everything else as `.text`
/// runs.
///
/// Mirrors `OrgInlineParser`'s seed-and-only-increment scanning discipline:
/// every span produced is already absolute, so there is no offset
/// arithmetic and no place for it to drift.
///
/// Known limitation, accepted for this narrow phase rather than pulled into
/// scope: a backtick code span such as `` `see [a](b)` `` is not recognized,
/// so its bracket syntax is parsed as a real link. Inline code spans are the
/// natural next increment.
enum MarkdownInlineParser {
    static func parse(_ text: Substring, startingAt location: SourceLocation) -> [MarkdownInline] {
        var scanner = SourceScanner(text, startingAt: location)
        var result: [MarkdownInline] = []
        var runStart = scanner.location
        var runStartIndex = scanner.index

        while scanner.isAtEnd == false {
            guard scanner.current == "[" else {
                scanner.advance()
                continue
            }
            // An image marker (`![alt](src)`) is not a link; leave it as text.
            if scanner.index > text.startIndex, text[text.index(before: scanner.index)] == "!" {
                scanner.advance()
                continue
            }

            let beforeLink = scanner
            guard let link = Self.parseLink(&scanner, in: text) else {
                scanner = beforeLink
                scanner.advance()
                continue
            }

            if runStartIndex < beforeLink.index {
                let chunk = text[runStartIndex..<beforeLink.index]
                result.append(.text(MarkdownText(text: String(chunk), span: SourceSpan(start: runStart, end: beforeLink.location))))
            }
            result.append(.link(link))
            runStart = scanner.location
            runStartIndex = scanner.index
        }

        if runStartIndex < scanner.index {
            let chunk = text[runStartIndex..<scanner.index]
            result.append(.text(MarkdownText(text: String(chunk), span: SourceSpan(start: runStart, end: scanner.location))))
        }

        return result
    }

    /// Assumes the scanner is positioned at `[`. Returns `nil` — without the
    /// caller observing any state change, since `scanner` is `inout` on a
    /// copy the caller discards on failure — if the link is not well-formed.
    private static func parseLink(_ scanner: inout SourceScanner, in text: Substring) -> MarkdownLink? {
        let linkStart = scanner.location
        scanner.advance() // '['

        let labelStartIndex = scanner.index
        let labelStart = scanner.location
        var depth = 1
        while scanner.isAtEnd == false, depth > 0 {
            if scanner.current == "\\", scanner.peek(1) != nil {
                scanner.advance()
                scanner.advance()
                continue
            }
            if scanner.current == "[" {
                depth += 1
            } else if scanner.current == "]" {
                depth -= 1
                if depth == 0 {
                    break
                }
            }
            scanner.advance()
        }
        guard depth == 0, scanner.current == "]" else {
            return nil
        }
        let labelRaw = text[labelStartIndex..<scanner.index]
        let labelSpan = SourceSpan(start: labelStart, end: scanner.location)
        scanner.advance() // ']'

        // No whitespace is allowed between the label and the opening '('.
        guard scanner.matchCharacter("(") == true else {
            return nil
        }
        scanner.advance(while: { $0 == " " })

        let destinationStart = scanner.location
        let destination: Substring
        if scanner.matchCharacter("<") == true {
            let start = scanner.index
            scanner.advance(while: { $0 != ">" && $0.isLineTerminator == false })
            guard scanner.current == ">" else {
                return nil
            }
            destination = text[start..<scanner.index]
            scanner.advance() // '>'
        } else {
            let start = scanner.index
            var parenDepth = 0
            while let character = scanner.current, character.isWhitespace == false {
                if character == "(" {
                    parenDepth += 1
                } else if character == ")" {
                    guard parenDepth > 0 else {
                        break
                    }
                    parenDepth -= 1
                }
                scanner.advance()
            }
            destination = text[start..<scanner.index]
        }
        let destinationSpan = SourceSpan(start: destinationStart, end: scanner.location)

        scanner.advance(while: { $0 == " " })

        var title: String?
        var titleSpan: SourceSpan?
        if let opening = scanner.current, opening == "\"" || opening == "'" || opening == "(" {
            let closing: Character = opening == "(" ? ")" : opening
            let titleStart = scanner.location
            scanner.advance() // opening delimiter
            let contentStart = scanner.index
            while let character = scanner.current, character != closing {
                if character == "\\", scanner.peek(1) != nil {
                    scanner.advance()
                }
                scanner.advance()
            }
            guard scanner.current == closing else {
                return nil
            }
            title = String(text[contentStart..<scanner.index])
            scanner.advance() // closing delimiter
            titleSpan = SourceSpan(start: titleStart, end: scanner.location)
            scanner.advance(while: { $0 == " " })
        }

        guard scanner.matchCharacter(")") == true else {
            return nil
        }

        let label: [MarkdownInline] = labelRaw.isEmpty == true ? [] : [.text(MarkdownText(text: String(labelRaw), span: labelSpan))]
        return MarkdownLink(
            label: label,
            labelSpan: labelSpan,
            destination: String(destination),
            destinationSpan: destinationSpan,
            title: title,
            titleSpan: titleSpan,
            span: SourceSpan(start: linkStart, end: scanner.location)
        )
    }
}
