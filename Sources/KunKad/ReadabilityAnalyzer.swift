import Foundation

struct ReadabilityScore {
    let fleschScore: Double
    let gradeLevel: String
    let avgSentenceLength: Double
    let complexWordCount: Int
}

class ReadabilityAnalyzer {
    static func analyze(_ text: String) -> ReadabilityScore {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return ReadabilityScore(fleschScore: 100, gradeLevel: "Easy", avgSentenceLength: 0, complexWordCount: 0)
        }
        
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?\n")).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let words = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        
        let sentenceCount = max(1, sentences.count)
        let wordCount = max(1, words.count)
        
        var syllableCount = 0
        var complexWordCount = 0
        
        for word in words {
            let count = countSyllables(word)
            syllableCount += count
            if count >= 3 {
                complexWordCount += 1
            }
        }
        
        let avgWordsPerSentence = Double(wordCount) / Double(sentenceCount)
        let avgSyllablesPerWord = Double(syllableCount) / Double(wordCount)
        
        // Flesch Reading Ease formula
        let fleschScore = 206.835 - (1.015 * avgWordsPerSentence) - (84.6 * avgSyllablesPerWord)
        let clampedScore = max(0, min(100, fleschScore))
        
        let gradeLevel: String
        switch clampedScore {
        case 90...100: gradeLevel = "5th Grade (Very Easy)"
        case 80..<90: gradeLevel = "6th Grade (Easy)"
        case 70..<80: gradeLevel = "7th Grade (Fairly Easy)"
        case 60..<70: gradeLevel = "8th-9th Grade (Standard)"
        case 50..<60: gradeLevel = "10th-12th Grade (Fairly Difficult)"
        case 30..<50: gradeLevel = "College (Difficult)"
        default: gradeLevel = "Academic / Very Difficult"
        }
        
        return ReadabilityScore(
            fleschScore: clampedScore,
            gradeLevel: gradeLevel,
            avgSentenceLength: avgWordsPerSentence,
            complexWordCount: complexWordCount
        )
    }
    
    private static func countSyllables(_ word: String) -> Int {
        let clean = word.lowercased().trimmingCharacters(in: .punctuationCharacters)
        guard !clean.isEmpty else { return 0 }
        
        let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]
        var count = 0
        var prevIsVowel = false
        
        for char in clean {
            let isVowel = vowels.contains(char)
            if isVowel && !prevIsVowel {
                count += 1
            }
            prevIsVowel = isVowel
        }
        
        if clean.hasSuffix("e") && count > 1 {
            count -= 1
        }
        return max(1, count)
    }
}
