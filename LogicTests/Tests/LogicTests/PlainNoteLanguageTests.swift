import Foundation
import Testing
@testable import Logic

struct PlainNoteLanguageTests {
    private let language = PlainNoteLanguage()

    // MARK: Sentences

    @Test(arguments: [
        ["Osmosis moves water.", "Diffusion moves particles!", "Why?", "Nobody knows"],
        ["Plants use light, e.g. sunlight, i.e. energy.", "They grow."],
        ["Dr. Smith and Prof. Jones met Mrs. Hall.", "They talked."],
        ["Pi is about 3.14 and 3.5 is more.", "Both are numbers."],
        ["The U.S. Congress has two houses.", "It meets in Washington."],
        ["The war ended in the U.S.", "The troops came home."],
        ["Oranges have vitamin C.", "It helps the body."],
        ["J. K. Rowling and George W. Bush are writers."],
        ["Class starts at 9 a.m. on Monday."],
        ["Mammals, birds, etc. are warm.", "Fish are cold."],
        ["They eat seeds, nuts, etc.", "Owls eat mice."],
        ["See no. 5 and fig. 3 on p. 12.", "Is it true?", "I say no.", "He says yes."],
        ["The attack was on Dec. 7, 1941.", "It began the war."],
        ["1. The cell is small.", "Atoms are smaller."],
        ["a. The cell is small."],
        ["It began in 1914.", "Four years later it ended."],
        ["students write like this.", "they skip capitals."],
        ["Really?!", "Yes..."],
        ["Wait... then go.", "Stop…", "Now what?"],
        ["He said \"Go.\"", "Then he left (at once.)", "Done."],
        ["\"Why?\" she asked.", "No answer."],
        ["It is 5 °C.", "Then it rains."],
        ["The top speed is max. 100 km/h.", "It is slow."],
        ["0! = 1"], ["5! is 120.", "It is even."],
        ["Visit www.example.com for more."],
    ])
    func splitsLikeAReader(sentences: [String]) {
        #expect(language.sentences(in: sentences.joined(separator: " ")) == sentences)
    }

    @Test func otherAlphabetsEndInTheirOwnWay() {
        #expect(language.sentences(in: "細胞是生命的單位。水是液體！真的嗎？") == ["細胞是生命的單位。", "水是液體！", "真的嗎？"])
        #expect(language.sentences(in: "他說「走吧。」然後離開。") == ["他說「走吧。」", "然後離開。"])
        #expect(language.sentences(in: "ما هي الخلية؟ الخلية وحدة الحياة.") == ["ما هي الخلية؟", "الخلية وحدة الحياة."])
        #expect(language.sentences(in: "कोशिका जीवन की इकाई है। जल द्रव है।") == ["कोशिका जीवन की इकाई है।", "जल द्रव है।"])
        #expect(language.sentences(in: "Клетка живая. Вода жидкая.") == ["Клетка живая.", "Вода жидкая."])
    }

    @Test func blankAndOddLinesDoNotCrash() {
        #expect(language.sentences(in: "") == [])
        #expect(language.sentences(in: " \t ") == [])
        #expect(language.sentences(in: "...") == ["..."])
        #expect(language.sentences(in: ". . .").joined(separator: " ") == ". . .")
        #expect(language.sentences(in: "  no end mark  ") == ["no end mark"])
    }

    // MARK: Distance

    @Test func theSameTextIsZeroAndNothingSharedIsTwo() {
        #expect(language.distance("Osmosis", "osmosis") == 0)
        #expect(language.distance("The cell wall.", "a cell  wall") == 0)
        #expect(language.distance("Osmosis", "Quartz") == 2)
        #expect(language.distance("", "Quartz") == 2)
        #expect(language.distance("+", "=") == 2)
        #expect(language.distance("+", "+") == 0)
        #expect(language.distance("the", "the") == 0)
        #expect(language.distance("the", "of") == 2)
    }

    @Test func moreSharedIsCloser() {
        let same = language.distance("chloroplast", "chloroplasts")
        let near = language.distance("red blood cell", "white blood cell")
        let far = language.distance("red blood cell", "the French Revolution")
        #expect(same < 0.5)
        #expect(same < near && near < far)
        #expect(far > 1.5)
        #expect(language.distance("1914", "1918") < language.distance("1914", "2026"))
    }

    @Test func readsOtherAlphabets() {
        #expect(language.distance("細胞", "細胞膜") < 0.6)
        #expect(language.distance("細胞", "歷史") == 2)
        #expect(language.distance("клетка", "клетки") < 1)
        #expect(language.distance("caf\u{E9}", "cafe\u{301}") == 0)
    }

    @Test func worksBothWaysAndStaysInRange() {
        let texts = ["", "a", "DNA", "cell", "cells of the body", "細胞膜", "3.5", "🙂", "The powerhouse of the cell"]
        for a in texts {
            for b in texts {
                let distance = language.distance(a, b)
                #expect((0...2).contains(distance))
                #expect(distance == language.distance(b, a))
            }
            #expect(language.distance(a, a) == 0)
        }
    }

    @Test func aSignMakesAnotherNumber() {
        for (a, b) in [("-1", "1"), ("−1", "+1"), ("a temperature of -5 °C", "a temperature of 5 °C"), ("x > 5", "x < 5"), ("Ca2+", "Ca2-"), ("Na+", "Na"), ("±5", "5")] {
            #expect(language.distance(a, b) > 0, "\(a) and \(b)")
        }
        for (a, b) in [("-1", "−1"), ("- 1", "–1"), ("+1", "1"), ("1914-1918", "1914 – 1918"), ("about -5 °C", "about − 5 °C")] {
            #expect(language.distance(a, b) == 0, "\(a) and \(b)")
        }
        #expect(language.distance("a well-known man", "a well known man") == 0)
    }

    /// The cache starts again when it is full. That must not change any answer.
    @Test func aFullCacheChangesNothing() {
        var settings = PlainNoteLanguageSettings()
        settings.rememberedTexts = 2
        let small = PlainNoteLanguage(settings: settings)
        let texts = ["red cell", "white cell", "cell wall", "river"]
        for a in texts { for b in texts { #expect(small.distance(a, b) == language.distance(a, b)) } }
    }

    @Test func canBeUsedByManyTasksAtOnce() async {
        let language = language
        let expected = language.distance("red cell", "white cell")
        await withTaskGroup(of: Bool.self) { group in
            for task in 0..<8 {
                group.addTask {
                    (0..<200).allSatisfy { _ = language.distance("text \($0)", "task \(task)"); return language.distance("red cell", "white cell") == expected }
                }
            }
            for await same in group { #expect(same) }
        }
    }

    /// 10,000 words are about 1,000 facts. The limit is wide, because the machine that tests can be busy.
    @Test func isFastEnoughForLongNotes() throws {
        let words = ["water", "membrane", "energy", "cell", "pressure", "river", "empire", "moving", "through", "carries"]
        var texts: [String] = []
        for n in 0..<1_000 {
            var text = "\(n)"
            for place in 0..<8 { text += " " + words[(n * (place + 3) + place * place) % 10] + "\(n % 7)" }
            texts.append(text)
        }
        let start = ThreadTime.now()
        var sum = 0.0
        for n in 0..<50_000 { sum += language.distance(texts[n % 1_000], texts[(n * 7 + n / 1_000) % 1_000]) }
        let time = try #require(ThreadTime.now().since(start))
        print("50,000 distances:", time)
        #expect(sum > 0)
        #expect(time < .seconds(5))
    }
}
