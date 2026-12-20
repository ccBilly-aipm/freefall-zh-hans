import Foundation

/// UI text in the user's language. English is the source: text about to be shown is looked up in
/// `Localizable.strings` of the app bundle by its English wording, so a Chinese system shows the
/// `zh-Hans` table and every other system keeps the English. Wording that is not in the table is
/// shown as it is.
///
/// `L` is for text chosen at run time: a permission's name, a note, the name of a step. `Text("…")`,
/// `Button("…")` and `.help("…")` with a literal look their wording up without it.
///
/// Two looks, in this order:
/// - the whole text, as in `L("Microphone")`;
/// - a pattern with `%@` where something was filled in: `"Goes to %@"` for "Goes to Voice". What a
///   wildcard matched is looked up too, so "Voice" comes out in the user's language as well, and a
///   list of names ("OpenRouter, Google and OpenAI") is written as the language writes a list.
///   A wildcard in quotes, `"Typed \"%@\""`, is what was typed, said or drawn: it stays as it is.
///
/// Call it where text is shown, never where it is compared or saved: code keeps the English.
public func L(_ text: String) -> String { LocalizedText.shared.resolve(text) }

private struct Pattern {
    let regex: NSRegularExpression
    let format: String
    /// One per wildcard: true when it stands for typed, spoken or drawn text that is not translated.
    let verbatim: [Bool]
}

private final class LocalizedText: @unchecked Sendable {
    static let shared = LocalizedText()

    /// Returned by the bundle when the wording is not in the table.
    private static let missing = "\u{1}"
    private let lock = NSLock()
    private var cache: [String: String] = [:]
    /// Patterns by the first word of their wording; the ones that start with a wildcard are under "".
    private var patterns: [String: [Pattern]]?

    private init() {}

    func resolve(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        lock.lock()
        defer { lock.unlock() }
        if let hit = cache[text] { return hit }
        let out = compute(text, depth: 0)
        // Task titles and replies are different every time: keep them from growing the cache.
        if cache.count >= 4000 { cache.removeAll(keepingCapacity: true) }
        if text.utf16.count <= 2048 { cache[text] = out }
        if out == text, let log = Self.missLog {
            log.seekToEndOfFile()
            log.write(Data((text + "\n").utf8))
        }
        return out
    }

    /// `FREEFALL_L10N_LOG=<file>`: every text the table had nothing for is listed there, for
    /// whoever adds its translation.
    private static let missLog: FileHandle? = {
        guard let path = ProcessInfo.processInfo.environment["FREEFALL_L10N_LOG"], !path.isEmpty else { return nil }
        FileManager.default.createFile(atPath: path, contents: nil)
        return FileHandle(forWritingAtPath: path)
    }()

    /// `depth` counts what a wildcard matched, so a sentence inside a sentence is translated too.
    private func compute(_ text: String, depth: Int) -> String {
        let bundle = Bundle.main
        if let hit = exact(text, bundle) { return hit }
        // One line of a reasonable length: a task title or a reply never matches a pattern.
        guard depth < 3, text.utf16.count <= 1200, !text.contains("\n"), !text.contains("\r") else { return text }
        let groups = patterns ?? loadPatterns()
        for p in (groups[""] ?? []) + (groups[lead(text)] ?? []) {
            guard let match = p.regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { continue }
            var args: [CVarArg] = []
            for i in p.verbatim.indices {
                let r = match.range(at: i + 1)
                // A wildcard may have matched nothing: "Done: …" with no time, "…brain" with no reason in brackets.
                guard r.location != NSNotFound else { return text }
                guard r.length > 0 else {
                    args.append("" as NSString)
                    continue
                }
                guard let range = Range(r, in: text) else { return text }
                let part = String(text[range])
                args.append((p.verbatim[i] ? part : compute(part, depth: depth + 1)) as NSString)
            }
            return String(format: p.format, arguments: args)
        }
        return depth > 0 ? (list(text, depth, bundle) ?? text) : text
    }

    private func exact(_ text: String, _ bundle: Bundle) -> String? {
        let hit = bundle.localizedString(forKey: text, value: Self.missing, table: nil)
        return hit == Self.missing ? nil : hit
    }

    /// The opening word, letters and digits only: "Done" for "Done: …" as for "Done in 120 ms: …".
    /// "" before any other character.
    private func lead(_ s: String) -> String {
        String(s.prefix(24).prefix { $0.isLetter || $0.isNumber })
    }

    /// A list of names a wildcard matched, "OpenRouter, Google and OpenAI" (`Disclosure.list`): each
    /// name in the user's language, joined as the language writes a list. Only when the table knows
    /// every item: the model's own words keep their "and".
    private func list(_ text: String, _ depth: Int, _ bundle: Bundle) -> String? {
        guard text.contains(" and ") || text.contains(", ") else { return nil }
        var items = text.components(separatedBy: ", ")
        if let last = items.last, let and = last.range(of: " and ") {
            items[items.count - 1] = String(last[and.upperBound...])
            items.insert(String(last[..<and.lowerBound]), at: items.count - 1)
        }
        guard items.allSatisfy({ !$0.isEmpty }) else { return nil }
        var names: [String] = []
        for item in items {
            let known = exact(item, bundle) != nil
                || Self.quantity.firstMatch(in: item, range: NSRange(item.startIndex..., in: item)) != nil
            let name = compute(item, depth: depth + 1)
            guard known || name != item else { return nil }
            names.append(name)
        }
        let comma = (exact(", ", bundle) ?? ", ").trimmingCharacters(in: .whitespaces)
        return seam(names.dropLast().joined(separator: comma), exact(" and ", bundle) ?? " and ", names[names.count - 1])
    }

    /// A quantity on its own, "3.4 s": written the same in every language.
    private static let quantity = try! NSRegularExpression(pattern: "^[$€£]?[0-9][0-9.,]*(?: ?(?:s|ms|%|MB|GB|KB|px|秒|毫秒))?$")

    /// Two names and the word between them, a space only where Latin text wants one ("Google 和 OpenAI").
    private func seam(_ a: String, _ joint: String, _ b: String) -> String {
        let word = joint.trimmingCharacters(in: .whitespaces)
        let latin: (Character?) -> Bool = { $0.map { $0.isASCII && !$0.isWhitespace } ?? false }
        let spaced = word.contains { $0.isASCII && $0.isLetter }
        return a + (spaced || latin(a.last) ? " " : "") + word + (spaced || latin(b.first) ? " " : "") + b
    }

    /// The `%@` patterns of the table in use. The English table has none to match: its wording is
    /// the key, so there is nothing to load on a system that is not translated.
    private func loadPatterns() -> [String: [Pattern]] {
        var out: [String: [Pattern]] = [:]
        let bundle = Bundle.main
        if let lang = bundle.preferredLocalizations.first, !lang.hasPrefix("en"),
           let url = bundle.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: lang),
           let rows = NSDictionary(contentsOf: url) as? [String: String] {
            for (key, value) in rows where key.contains("%@") {
                let parts = key.components(separatedBy: "%@")
                let wildcards = parts.count - 1
                // The text may carry a period the view added ("…to OpenAI."); a Chinese sentence has its own.
                // A pattern that ends in a wildcard ("…done.%@") takes all that follows, period included.
                let end = key.hasSuffix("%@") || ".?!".contains(key.last.map(String.init) ?? "") ? "" : "\\.?"
                let pattern = "^" + parts.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "(.*?)") + end + "$"
                guard Self.usable(value, wildcards: wildcards), let regex = try? NSRegularExpression(pattern: pattern) else { continue }
                // Between quotes, straight or curly, is what was typed, said or drawn.
                let verbatim = (1..<parts.count).map { i in
                    let after = parts[i].hasPrefix(".") ? parts[i].dropFirst() : Substring(parts[i])
                    return (parts[i - 1].hasSuffix("\"") && after.hasPrefix("\"")) || (parts[i - 1].hasSuffix("\u{201C}") && after.hasPrefix("\u{201D}"))
                }
                out[key.hasPrefix("%@") ? "" : lead(parts[0]), default: []].append(Pattern(regex: regex, format: value, verbatim: verbatim))
            }
            // The one with the most literal wording first.
            for k in out.keys { out[k]?.sort { $0.regex.pattern.count > $1.regex.pattern.count } }
        }
        patterns = out
        return out
    }

    /// A translated pattern fills in with `%@` or `%1$@`, and never more than the key has wildcards.
    private static func usable(_ format: String, wildcards: Int) -> Bool {
        var plain = 0
        var i = format.startIndex
        while i < format.endIndex {
            guard format[i] == "%" else { i = format.index(after: i); continue }
            var j = format.index(after: i)
            if j < format.endIndex, format[j] == "%" { i = format.index(after: j); continue }  // a literal percent
            var number = ""
            while j < format.endIndex, format[j].isNumber { number.append(format[j]); j = format.index(after: j) }
            if number.isEmpty {
                plain += 1
            } else {
                guard j < format.endIndex, format[j] == "$", let n = Int(number), (1...wildcards).contains(n) else { return false }
                j = format.index(after: j)
            }
            guard j < format.endIndex, format[j] == "@" else { return false }
            i = format.index(after: j)
        }
        return plain <= wildcards
    }
}
