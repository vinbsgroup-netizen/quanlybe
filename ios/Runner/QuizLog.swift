import Foundation

/// Câu hỏi đã hiện cho bé và kết quả làm bài của một ngày, để tài khoản quản trị xem được.
struct QuizLog {
  private static let maxQuestions = 30
  /// Máy chủ từ chối cả báo cáo nếu có mục dài hơn mức này.
  private static let maxText = 200

  private let defaults = UserDefaults.standard

  /// Sang [day] mới thì bỏ số liệu của ngày cũ.
  init(day: Int) {
    if defaults.integer(forKey: "quiz.day") == day { return }
    defaults.set(day, forKey: "quiz.day")
    defaults.removeObject(forKey: "quiz.questions")
    defaults.removeObject(forKey: "quiz.results")
  }

  /// Cũ trước mới sau.
  private(set) var questions: [[String: Any]] {
    get { defaults.array(forKey: "quiz.questions") as? [[String: Any]] ?? [] }
    nonmutating set { defaults.set(newValue, forKey: "quiz.questions") }
  }

  /// Dạng bài -> [số lần đúng, số lần sai].
  private(set) var results: [String: [Int]] {
    get { defaults.dictionary(forKey: "quiz.results") as? [String: [Int]] ?? [:] }
    nonmutating set { defaults.set(newValue, forKey: "quiz.results") }
  }

  func ask(kind: String, text: String, solution: String) {
    let question: [String: Any] = [
      "at": Int(Date().timeIntervalSince1970 * 1000),
      "kind": kind,
      "text": String(text.prefix(Self.maxText)),
      "solution": String(solution.prefix(Self.maxText)),
    ]
    questions = Array((questions + [question]).suffix(Self.maxQuestions))
  }

  /// Ghi câu trả lời cho câu hỏi mới nhất.
  func answer(kind: String, correct: Bool, given: String?) {
    var tally = results[kind] ?? [0, 0]
    tally[correct ? 0 : 1] += 1
    results[kind] = tally

    var asked = questions
    guard var last = asked.popLast() else { return }
    last["correct"] = correct
    if let given { last["given"] = String(given.prefix(Self.maxText)) }
    questions = asked + [last]
  }
}
