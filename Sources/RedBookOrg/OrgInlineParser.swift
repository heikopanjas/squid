import RedBookCore

/// Parses `[[target]]` / `[[target][label]]` links out of a prose region
/// (a heading title or a paragraph's text), leaving everything else as
/// `.text` runs.
///
/// The scanner is seeded with the region's absolute start location and only
/// ever increments, so every span it produces is already absolute — there is
/// no offset arithmetic, and therefore no place for it to drift. A link's
/// target or label may itself contain a line break, since a paragraph's
/// text can span multiple physical lines.
enum OrgInlineParser {
    static func parse(_ text: Substring, startingAt location: SourceLocation) -> [OrgInline] {
        var scanner = SourceScanner(text, startingAt: location)
        var result: [OrgInline] = []
        var runStart = scanner.location
        var runStartIndex = scanner.index

        while scanner.isAtEnd == false {
            guard scanner.current == "[", scanner.peek(1) == "[" else {
                scanner.advance()
                continue
            }

            let beforeLink = scanner
            guard let link = Self.parseLink(&scanner, in: text) else {
                // Not a well-formed link: treat the opening `[` as literal
                // text and keep scanning from just past it.
                scanner = beforeLink
                scanner.advance()
                continue
            }

            if runStartIndex < beforeLink.index {
                let chunk = text[runStartIndex..<beforeLink.index]
                result.append(.text(OrgText(text: String(chunk), span: SourceSpan(start: runStart, end: beforeLink.location))))
            }
            result.append(.link(link))
            runStart = scanner.location
            runStartIndex = scanner.index
        }

        if runStartIndex < scanner.index {
            let chunk = text[runStartIndex..<scanner.index]
            result.append(.text(OrgText(text: String(chunk), span: SourceSpan(start: runStart, end: scanner.location))))
        }

        return result
    }

    /// Assumes the scanner is positioned at `[[`. Returns `nil` — without
    /// having committed any state the caller can observe, since `scanner` is
    /// `inout` on a copy the caller discards on failure — if the link is not
    /// well-formed.
    private static func parseLink(_ scanner: inout SourceScanner, in text: Substring) -> OrgLink? {
        let linkStart = scanner.location
        scanner.advance() // first [
        scanner.advance() // second [

        let targetStartIndex = scanner.index
        let targetStart = scanner.location
        // An unescaped `[` aborts the attempt rather than being absorbed into
        // the target/label — otherwise "[[unterminated then [[real]]" would
        // parse as one link with a nonsensical target instead of retrying.
        scanner.advance(while: { $0 != "]" && $0 != "[" })
        guard scanner.current == "]" else {
            return nil
        }
        let target = String(text[targetStartIndex..<scanner.index])
        let targetSpan = SourceSpan(start: targetStart, end: scanner.location)
        scanner.advance() // closing ] of the target

        if scanner.matchCharacter("]") == true {
            return OrgLink(
                target: target,
                targetSpan: targetSpan,
                label: [],
                labelSpan: nil,
                span: SourceSpan(start: linkStart, end: scanner.location)
            )
        }

        guard scanner.matchCharacter("[") == true else {
            return nil
        }
        let labelStartIndex = scanner.index
        let labelStart = scanner.location
        // An unescaped `[` aborts the attempt rather than being absorbed into
        // the target/label — otherwise "[[unterminated then [[real]]" would
        // parse as one link with a nonsensical target instead of retrying.
        scanner.advance(while: { $0 != "]" && $0 != "[" })
        guard scanner.current == "]" else {
            return nil
        }
        let labelText = text[labelStartIndex..<scanner.index]
        let labelEnd = scanner.location
        scanner.advance() // first closing ] of the label
        guard scanner.matchCharacter("]") == true else {
            return nil
        }

        let labelSpan = SourceSpan(start: labelStart, end: labelEnd)
        let label: [OrgInline] = labelText.isEmpty == true ? [] : [.text(OrgText(text: String(labelText), span: labelSpan))]
        return OrgLink(
            target: target,
            targetSpan: targetSpan,
            label: label,
            labelSpan: labelText.isEmpty == true ? nil : labelSpan,
            span: SourceSpan(start: linkStart, end: scanner.location)
        )
    }
}
