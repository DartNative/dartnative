import Foundation

// SPEC2.md, Data. 10,000 transactions, generated once on first use.

let merchants = ["Swiggy", "Zomato", "BigBasket", "Amazon", "Flipkart", "Uber", "Ola", "IRCTC", "Airtel", "Jio",
                 "BESCOM", "Netflix", "Spotify", "Apollo", "Decathlon", "Croma", "Blinkit", "Zepto", "MakeMyTrip", "PVR"]
let categories = ["Food and dining", "Groceries", "Shopping", "Transport", "Bills", "Health", "Entertainment", "Transfers"]
let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
let transactionCount = 10_000

/// Indian grouping: the last three digits, then pairs.
func inr(_ value: Int) -> String {
  let digits = Array(String(value).utf8)
  var out = "₹"
  for (i, d) in digits.enumerated() {
    let left = digits.count - i
    if i > 0, left == 3 || (left > 3 && left % 2 == 1) { out += "," }
    out.unicodeScalars.append(Unicode.Scalar(d))
  }
  return out
}

func signed(_ value: Int) -> String { (value < 0 ? "−" : "+") + inr(abs(value)) }

struct Tx {
  let income: Bool, review: Bool
  let merchant: String, category: String, initials: String, meta: String, amount: String
  let value: Int

  init(_ i: Int) {
    income = i % 9 == 4
    review = i % 13 == 6
    merchant = income ? "Salary credit" : merchants[(i * 7) % 20]
    category = income ? "Income" : categories[(i * 5) % 8]
    value = income ? 20_000 + (i * 7919) % 60_000 : -(40 + (i * 7919) % 4960)
    initials = merchant.prefix(2).uppercased()
    let minute = (i * 17) % 60
    let time = "\(1 + (i * 5) % 12):\(minute < 10 ? "0" : "")\(minute) \(i % 2 == 0 ? "pm" : "am")"
    meta = (review ? "Needs a category" : category) + " · " + time
    amount = signed(value)
  }

  func matches(_ query: String) -> Bool {
    merchant.localizedCaseInsensitiveContains(query) || category.localizedCaseInsensitiveContains(query)
  }
}

let transactions = (0..<transactionCount).map(Tx.init)

func dayLabel(_ g: Int) -> String {
  switch g {
  case 0: return "Today"
  case 1: return "Yesterday"
  default: return "\(28 - g % 28) \(months[11 - (g / 28) % 12])"
  }
}

enum Filter: Int, CaseIterable {
  case all, out, `in`, review
  var label: String { ["All", "Money out", "Money in", "To review · 769"][rawValue] }
  func passes(_ t: Tx) -> Bool {
    switch self {
    case .all: return true
    case .out: return !t.income
    case .in: return t.income
    case .review: return t.review
    }
  }
}

/// One item of Activity's list.
enum Item {
  case top, bottom, summary
  case header(String, total: String, review: Bool)
  case row(Int, review: Bool, first: Bool, last: Bool)
}

func buildItems(_ filter: Filter, _ query: String) -> [Item] {
  let q = query.trimmingCharacters(in: .whitespaces)
  var items: [Item] = [.top]
  items.reserveCapacity(transactionCount + transactionCount / 6 + 8)
  func card(_ ids: [Int], review: Bool) {
    for (j, id) in ids.enumerated() { items.append(.row(id, review: review, first: j == 0, last: j == ids.count - 1)) }
  }
  if filter == .all, q.isEmpty {
    items.append(.summary)
    items.append(.header("To review", total: "2", review: true))
    card([6, 19], review: true)
  }
  var ids: [Int] = []
  for start in stride(from: 0, to: transactionCount, by: 6) {
    ids.removeAll(keepingCapacity: true)
    var total = 0
    for i in start..<min(start + 6, transactionCount) {
      let t = transactions[i]
      guard filter.passes(t), q.isEmpty || t.matches(q) else { continue }
      ids.append(i)
      total += t.value
    }
    if ids.isEmpty { continue }
    items.append(.header(dayLabel(start / 6), total: signed(total), review: false))
    card(ids, review: false)
  }
  items.append(.bottom)
  return items
}
