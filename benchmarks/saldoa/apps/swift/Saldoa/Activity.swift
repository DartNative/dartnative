import SwiftUI

struct Activity: View {
  @State private var filter = Filter.all
  @State private var query = ""
  @State private var items = buildItems(.all, "")
  /// A new list for each filter: it starts at the top, and SwiftUI does not
  /// compare its 10,000 items with the last one's.
  @State private var version = 0

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 8) {
        Text("Activity", .display32).lines(.display32, 1).frame(maxWidth: .infinity, alignment: .leading)
        Icon(.settings, 20, .ink).frame(width: 40, height: 40).box(.surface, Circle(), line: .border)
        Icon(.export, 20, .ink).frame(width: 40, height: 40).box(.surface, Circle(), line: .border)
        Icon(.plus, 20, .bg).frame(width: 40, height: 40).background(Color.ink, in: Circle())
      }
      .padding(.horizontal, 16).padding(.top, 8)
      HStack(spacing: 12) {
        Icon(.search, 20, .faint)
        TextField("", text: $query, prompt: Text("Search merchants, notes or amounts", .body14Faint))
          .font(Style.body14.font).foregroundColor(.ink).tint(.brand)
          .onChange(of: query) { _, q in show(filter, q) }
      }
      .padding(.horizontal, 17).frame(height: 48).box(.surface, Capsule(style: .circular), line: .border)
      .padding(.horizontal, 16).padding(.top, 16)
      HStack(spacing: 8) { ForEach(Filter.allCases, id: \.self, content: chip) }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.top, 12)
      ActivityList(items: items).id(version)
    }
    .onAppear { mark("activity_ready") }
  }

  private func show(_ f: Filter, _ q: String) {
    filter = f
    items = buildItems(f, q)
    version += 1
  }

  private func chip(_ f: Filter) -> some View {
    let on = f == filter
    return HStack(spacing: 8) {
      if f == .review, !on { Dot(6, .brand) }
      Line(f.label, on ? .body12w5Bg : .body12w5Muted)
    }
    .padding(.horizontal, 13).frame(height: 32)
    .box(on ? .ink : .surface, Capsule(style: .circular), line: on ? .ink : .border)
    .contentShape(Rectangle()).onTapGesture { show(f, query) }
  }
}

struct ActivityList: View {
  let items: [Item]
  var body: some View {
    ScrollView {
      LazyVStack(spacing: 0) {
        // One view for each row, whichever kind it is: with the choice of a
        // kind at the top, SwiftUI builds all 10,000 to know how many there are.
        ForEach(items.indices, id: \.self) { i in VStack(spacing: 0) { ItemView(item: items[i]) }.background(Color.bg) }
      }
    }
    .background(Color.sentinel).scrollIndicators(.hidden)
  }
}

struct ItemView: View {
  let item: Item
  var body: some View {
    switch item {
    case .top: Color.bg.frame(height: 16)
    case .bottom: Color.bg.frame(height: 32)
    case .summary:
      HStack(spacing: 0) {
        cell("December", "142 payments", .num14w5)
        Spacer(minLength: 0)
        cell("In", "₹1,20,000", .num14w5Gain)
        Spacer(minLength: 0)
        cell("Out", "₹78,450", .num14w5)
      }
      .padding(.horizontal, 16).frame(height: 62).background(Color.sunken, in: round(16)).padding(.horizontal, 16)
    case let .header(label, total, review):
      HStack(alignment: .firstTextBaseline, spacing: 0) {
        Text(label, review ? .body14w6Warn : .body14w6)
        Spacer(minLength: 0)
        Text(total, .num12Faint)
      }
      .lineLimit(1).frame(height: 20).padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 8)
    case let .row(id, review, first, last):
      let t = transactions[id]
      TxRow(initials: t.initials, title: t.merchant, meta: t.meta) { Line(t.amount, t.income ? .num16w5Gain : .num16w5) }
        .background(review ? Color.reviewFill : .surface, in: corners(first, last, 15))
        .padding(.horizontal, 1).padding(.top, 1).padding(.bottom, last ? 1 : 0)
        .background(review ? Color.reviewBorder : .border, in: corners(first, last, 16))
        .padding(.horizontal, 16)
    }
  }

  private func cell(_ label: String, _ value: String, _ style: Style) -> some View {
    VStack(alignment: .leading, spacing: 2) { Line(label, .body12Muted); Line(value, style) }
  }

  private func corners(_ first: Bool, _ last: Bool, _ r: CGFloat) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(topLeadingRadius: first ? r : 0, bottomLeadingRadius: last ? r : 0,
                           bottomTrailingRadius: last ? r : 0, topTrailingRadius: first ? r : 0, style: .circular)
  }
}
