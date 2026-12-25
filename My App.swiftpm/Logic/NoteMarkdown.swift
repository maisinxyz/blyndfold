extension String {
    /// Without **bold**, *italic*, `code`, ==marked== and [links](address). In 4*3*2 and 5**2 the stars mean something, so they stay.
    var withoutMarkdown: String {
        guard contains(where: { "*_`=~[".contains($0) }) else { return self }
        return replacing(#/\[([^\]]+)\]\([^)\s]+\)/#) { $0.output.1 }
            .replacing("`", with: "")
            .unwrapped(#/(?:\*\*)(\S(?:.*?\S)?)(?:\*\*)/#).unwrapped(#/(?:__)(\S(?:.*?\S)?)(?:__)/#)
            .unwrapped(#/(?:==)(\S(?:.*?\S)?)(?:==)/#).unwrapped(#/(?:~~)(\S(?:.*?\S)?)(?:~~)/#)
            .unwrapped(#/\*(\S(?:[^*]*\S)?)\*/#)
            .replacing(#/\b_(\S(?:[^_]*\S)?)_\b/#) { $0.output.1 }
    }

    /// Takes the marks off, unless a letter or number stands on both sides of one: then it is part of the text.
    private func unwrapped(_ marked: Regex<(Substring, Substring)>) -> String {
        replacing(marked) { match in
            let before = self[..<match.range.lowerBound].last, after = self[match.range.upperBound...].first
            let inside = match.output.1
            func isValue(_ sign: Character?, or bracket: Character) -> Bool { sign.map { $0.isLetter || $0.isNumber || $0 == bracket } == true }
            let isText = isValue(before, or: ")") && isValue(inside.first, or: "(") || isValue(inside.last, or: ")") && isValue(after, or: "(")
            return isText ? match.output.0 : inside
        }
    }
}
