import SwiftUI

/// Hide amounts: only the views that read it draw again.
@Observable final class Amounts { var hidden = false }

struct Amount: View {
  let value: String
  let style: Style
  @Environment(Amounts.self) private var amounts
  init(_ value: String, _ style: Style) { self.value = value; self.style = style }
  var body: some View {
    Line(amounts.hidden ? String(value.map { $0.isASCII && $0.isNumber ? "•" : $0 }) : value, style)
  }
}

struct Home: View {
  @State private var amounts = Amounts()

  var body: some View {
    ScrollView {
      // Lazy: the cards below the fold are not built for the first frame.
      LazyVStack(alignment: .leading, spacing: 0) {
        TopBar()
        VStack(alignment: .leading, spacing: 4) {
          Line("WEDNESDAY · 9 DECEMBER", .num12Date)
          (Text("Good evening, ", .display32) + Text("Aarav", .display32Brand) + Text(".", .display32)).lines(.display32)
        }
        .padding(.horizontal, 16).padding(.top, 8)
        VStack(spacing: 16) {
          AttentionBar()
          NetWorth()
          Month()
          SectionHeader(title: "What stands out", action: "All insights")
        }
        .padding(.horizontal, 16).padding(.top, 24).padding(.bottom, 8)
        Insights()
        VStack(alignment: .leading, spacing: 0) {
          SectionHeader(title: "Recent", action: "See all")
          Recent().padding(.top, 8)
          CompanionEntry().padding(.top, 16)
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 32)
      }
    }
    .scrollIndicators(.hidden)
    .environment(amounts)
    .onAppear { mark("home_ready") }
  }
}

struct TopBar: View {
  @Environment(Amounts.self) private var amounts
  var body: some View {
    HStack(spacing: 0) {
      HStack(spacing: 8) { LogoMark(size: 24); Line("Saldoa", .body20w5) }
      Spacer()
      Icon(.eye, 20, amounts.hidden ? .brand : .muted).frame(width: 44, height: 44)
        .background(amounts.hidden ? Color.brandWash : .clear, in: Circle())
        .contentShape(Rectangle()).onTapGesture { amounts.hidden.toggle() }
      Icon(.bell, 20, .muted).frame(width: 40, height: 40)
        .overlay(alignment: .topTrailing) {
          Dot(8, .loss).frame(width: 12, height: 12).background(Color.surface, in: Circle()).padding(.top, 6).padding(.trailing, 7)
        }
        .padding(.leading, 4)
      Line("AM", .body14w6Bg).frame(width: 40, height: 40).background(Color.ink, in: Circle()).padding(.leading, 8)
    }
    .padding(.horizontal, 16).frame(height: 56)
  }
}

struct AttentionBar: View {
  var body: some View {
    HStack(spacing: 12) {
      Line("3", .num13w6White).frame(width: 28, height: 28).background(Color.warn, in: Circle())
      VStack(alignment: .leading, spacing: 0) {
        Line("3 things need you", .body14w6Warn)
        Line("HDFC card due in 4 days · 1 bank sync late", .body12Warn)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Icon(.chevron, 20, .warnText)
    }
    .padding(.horizontal, 16).padding(.vertical, 12).background(Color.attention, in: round(16))
  }
}

struct Panel<Content: View>: View {
  @ViewBuilder let content: Content
  var body: some View {
    VStack(alignment: .leading, spacing: 0) { content }.padding(21)
      .frame(maxWidth: .infinity, alignment: .leading).box(.surface, round(24), line: .border)
  }
}

struct Ends<L: View, R: View>: View {
  let left: L, right: R
  init(_ left: L, _ right: R) { self.left = left; self.right = right }
  var body: some View { HStack(spacing: 0) { left; Spacer(minLength: 0); right } }
}

struct SectionHeader: View {
  let title: String, action: String
  var body: some View { Ends(Line(title, .body18w6), Line(action, .body14w5Brand)).frame(height: 32) }
}

struct BigAmount: View {
  let value: String, symbol: Style, style: Style
  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 2) { Text("₹", symbol); Amount(value, style) }.frame(height: style.line)
  }
}

struct NetWorth: View {
  var body: some View {
    Panel {
      Ends(Line("Net worth", .body14Muted), Line("Updated 6:02 pm", .num12Faint))
      BigAmount(value: "18,42,300", symbol: .num24Faint, style: .num40w5).padding(.top, 6)
      HStack(spacing: 8) {
        HStack(spacing: 4) { Icon(.trendUp, 12, .gainText); Line("+₹62,140 · 3.5%", .num12w5Gain) }
          .padding(.horizontal, 8).frame(height: 24).background(Color.gainWash, in: round(8))
        Line("since 1 Dec", .body12Faint)
      }
      .padding(.top, 6)
      Sparkline().frame(height: 48).padding(.horizontal, -4).padding(.top, 12)
      Rule().padding(.top, 16)
      HStack(alignment: .bottom, spacing: 12) {
        Split(label: "You own", value: "₹24,08,900")
        Split(label: "You owe", value: "₹5,66,600")
        HStack(spacing: 2) { Line("Wealth", .body14w5Brand); Icon(.chevron, 16, .brand) }
      }
      .padding(.top, 14)
    }
  }
}

struct Split: View {
  let label: String, value: String
  var body: some View {
    VStack(alignment: .leading, spacing: 2) { Line(label, .body12Muted); Amount(value, .num16) }
      .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct Sparkline: View {
  static let points: [CGPoint] = [(0, 40), (30, 37), (60, 38), (90, 32), (120, 33), (150, 28), (180, 30), (210, 24), (240, 25),
                                  (270, 18), (300, 16), (330, 12), (358, 8)].map { CGPoint(x: $0.0, y: $0.1) }
  var body: some View {
    Canvas { c, size in
      let points = Self.points.map { CGPoint(x: $0.x / 358 * size.width, y: $0.y / 48 * size.height) }
      var line = Path()
      line.addLines(points)
      var fill = line
      fill.addLine(to: CGPoint(x: size.width, y: size.height))
      fill.addLine(to: CGPoint(x: 0, y: size.height))
      fill.closeSubpath()
      c.fill(fill, with: .linearGradient(Gradient(colors: [.gain.opacity(0.16), .gain.opacity(0)]),
                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
      c.stroke(line, with: .color(.gain), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
    }
  }
}

struct Month: View {
  var body: some View {
    Panel {
      Ends(Line("December so far", .body14Muted), Line("22 days left", .num12Faint))
      Line("Left over", .body12Muted).padding(.top, 10)
      BigAmount(value: "41,550", symbol: .num20Faint, style: .num32w5)
      HStack(spacing: 12) {
        legend(.brand, "Money in", "₹1,20,000")
        legend(.faint, "Money out", "₹78,450")
      }
      .padding(.top, 14)
      Rule().padding(.vertical, 16)
      Ends(Line("Monthly budget", .body14w5), Amount("₹78,450 of ₹1,05,000", .num13Muted))
      round(4).fill(Color.sunken).overlay(alignment: .leading) {
        GeometryReader { g in round(4).fill(Color.warn).frame(width: g.size.width * 0.75) }
      }
      .frame(height: 8).padding(.top, 8)
      Line("Spending a little fast for the 9th", .body12Muted).padding(.top, 6)
    }
  }

  private func legend(_ color: Color, _ label: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 6) { round(2).fill(color).frame(width: 8, height: 8); Line(label, .body12Muted) }
      Amount(value, .num16)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct Insight: Identifiable {
  let id: Int
  let dot: Color, kind: String, title: String, text: String, link: String
  static let all = [
    Insight(id: 0, dot: .loss, kind: "SPENDING", title: "Eating out is up 32% this month",
            text: "₹14,820 so far against ₹11,230 by this date in November.", link: "Ask Companion why"),
    Insight(id: 1, dot: .gain, kind: "SAVING", title: "Best savings rate in 6 months",
            text: "You kept 34.6% of income in November, up from a 26% average.", link: "See the figures"),
    Insight(id: 2, dot: .faint, kind: "BILLS", title: "₹6,420 due this week",
            text: "HDFC card, BESCOM and Airtel are due before Sunday.", link: "See what's due"),
  ]
}

struct Insights: View {
  @State private var page: Int? = 0
  var body: some View {
    VStack(spacing: 4) {
      ScrollView(.horizontal) {
        LazyHStack(spacing: 12) { ForEach(Insight.all) { card($0) } }.scrollTargetLayout()
      }
      .contentMargins(.horizontal, 16, for: .scrollContent)
      .scrollTargetBehavior(.viewAligned).scrollPosition(id: $page).scrollIndicators(.hidden)
      .frame(height: 176)
      HStack(spacing: 6) {
        ForEach(0..<3, id: \.self) { i in
          Capsule().fill(i == page ? Color.ink : .border).frame(width: i == page ? 18 : 6, height: 6)
        }
      }
    }
  }

  private func card(_ i: Insight) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 6) { Dot(6, i.dot); Line(i.kind, .num11Faint) }
      Line(i.title, .body16w6)
      Text(i.text, .body14Muted).lines(.body14Muted)
      Spacer(minLength: 0)
      HStack(spacing: 4) { Line(i.link, .body14w5Brand); Icon(.chevron, 16, .brand) }
    }
    .padding(17).frame(width: 296, height: 176, alignment: .topLeading).box(.surface, round(16), line: .border)
  }
}

struct Recent: View {
  var body: some View {
    VStack(spacing: 1) {
      TxRow(initials: "SW", title: "Swiggy", meta: "Food and dining · 8:42 pm") { Amount("−₹486", .num16w5) }
      TxRow(initials: "AC", title: "Salary", meta: "Acme Labs · 1 Dec") { Amount("+₹1,20,000", .num16w5Gain) }
        .background(alignment: .top) { Rule().offset(y: -1) }.background(alignment: .bottom) { Rule().offset(y: 1) }
      TxRow(initials: "BB", title: "BigBasket", meta: "Groceries · 7 Dec") { Amount("−₹2,318", .num16w5) }
    }
    .padding(1).box(.surface, round(16), line: .border)
  }
}

struct CompanionEntry: View {
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 8) {
        Icon(.sparkle, 14, .white).frame(width: 28, height: 28).background(Color.brand, in: Circle())
        Line("Ask Companion", .body14w6Bg)
      }
      Line("Ask anything about your money…", .body14Prompt).padding(.horizontal, 17)
        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44, alignment: .leading)
        .box(Color(hex: 0xFFFFFF, alpha: 0.08), round(22), line: Color(hex: 0xFFFFFF, alpha: 0.14)).padding(.top, 12)
      Color.clear.frame(height: 32).overlay(alignment: .leading) {
        HStack(spacing: 8) { pill("Why is eating out up this month?"); pill("What's due this week?") }.fixedSize()
      }
      .clipped().padding(.top, 10)
    }
    .padding(16).background(Color.ink, in: round(24))
  }

  private func pill(_ s: String) -> some View {
    Line(s, .body13Bg).padding(.horizontal, 12).frame(height: 32)
      .background(Color(hex: 0xFFFFFF, alpha: 0.10), in: Capsule(style: .circular))
  }
}

/// A transaction, 64 tall, without its fill.
struct TxRow<Value: View>: View {
  let initials: String, title: String, meta: String
  @ViewBuilder let amount: Value
  var body: some View {
    HStack(spacing: 12) {
      Line(initials, .body14w6Muted).frame(width: 40, height: 40).background(Color.sunken, in: round(12))
      VStack(alignment: .leading, spacing: 0) { Line(title, .body16w5); Line(meta, .body14Muted) }
        .frame(maxWidth: .infinity, alignment: .leading)
      amount.layoutPriority(1)
    }
    .padding(.horizontal, 16).frame(height: 64)
  }
}
