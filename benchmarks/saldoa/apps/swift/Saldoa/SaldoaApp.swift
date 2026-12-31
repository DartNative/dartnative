import SwiftUI

@main
struct SaldoaApp: App {
  var body: some Scene {
    WindowGroup { Root().preferredColorScheme(.light) }
  }
}

/// Logs a marker once, when the view that carries it appears.
func mark(_ name: String) { print("SALDOABENCH \(name)") }

struct Root: View {
  @State private var signedIn = false
  var body: some View {
    ZStack {
      Color.bg.ignoresSafeArea()
      if signedIn { Shell() } else { Welcome { signedIn = true } }
    }
  }
}

// ───────────────────────────── Welcome ─────────────────────────────

struct Welcome: View {
  let onLogIn: () -> Void
  @State private var shown = false

  var body: some View {
    GeometryReader { g in
      let stage: CGFloat = g.size.height >= 780 ? 440 : min(440, max(320, 440 - (780 - g.size.height)))
      ZStack(alignment: .topLeading) {
        HStack(spacing: 12) { LogoMark(size: 32); Line("Saldoa", .body24w5) }
          .padding(.leading, 24).offset(y: 12)
        ZStack {
          LogoMark(size: 160)
          HStack(spacing: 8) { Dot(6, .brand); Line("Bank · Card · Invest · Loan", .body12w5Muted) }
            .padding(.horizontal, 12).frame(height: 32).box(.surface, Capsule(style: .circular), line: .border)
            .modifier(Rise(shown: shown, delay: 0.5))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading).padding(16)
        }
        .frame(height: stage).box(.sunken, round(24)).padding(.horizontal, 16).offset(y: 68)
        VStack(alignment: .leading, spacing: 8) {
          (Text("Your money,\n", .display32) + Text("one", .display32Brand) + Text(" clear picture.", .display32))
            .lines(.display32).modifier(Rise(shown: shown, delay: 0))
          Text("Bank accounts, cards, investments and loans, together in one view.", .body16Muted)
            .lines(.body16Muted).modifier(Rise(shown: shown, delay: 0.1))
        }
        .padding(.horizontal, 24).offset(y: 68 + stage + 32)
        actions(g.size.width - 40).modifier(Rise(shown: shown, delay: 0.2))
          .frame(maxHeight: .infinity, alignment: .bottom).padding(.horizontal, 16).padding(.bottom, 32)
      }
    }
    .onAppear { shown = true; mark("welcome_ready") }
  }

  private func actions(_ width: CGFloat) -> some View {
    HStack(spacing: 8) {
      HStack(spacing: 0) {
        Line("Create account", .body16w5OnBrand)
        Spacer(minLength: 0)
        Icon(.arrowRight, 16, .brand).frame(width: 40, height: 40).background(Color.surface, in: Circle())
      }
      .padding(.leading, 24).padding(.trailing, 8).frame(width: width * 14 / 24, height: 56)
      .background(Color.brand, in: Capsule(style: .circular))
      Line("Log in", .body16w5).frame(width: width * 10 / 24, height: 56)
        .overlay { Capsule(style: .circular).strokeBorder(Color.border, lineWidth: 1) }
        .contentShape(Rectangle()).onTapGesture(perform: onLogIn)
    }
  }
}

/// Rise 12 and fade in.
struct Rise: ViewModifier {
  let shown: Bool, delay: Double
  func body(content: Content) -> some View {
    content.opacity(shown ? 1 : 0).offset(y: shown ? 0 : 12)
      .animation(.timingCurve(0.3, 0.7, 0.3, 1, duration: 0.9).delay(delay), value: shown)
  }
}

// ───────────────────────────── Shell ─────────────────────────────

struct Shell: View {
  @State private var tab = 0
  @State private var visited = false

  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        Home().opacity(tab == 0 ? 1 : 0).allowsHitTesting(tab == 0)
        if visited { Activity().opacity(tab == 1 ? 1 : 0).allowsHitTesting(tab == 1) }
      }
      TabBar(active: tab) { i in
        guard i <= 1, i != tab else { return }
        tab = i
        if i == 1 { visited = true }
      }
    }
  }
}

struct TabBar: View {
  let active: Int
  let onTap: (Int) -> Void
  var body: some View {
    HStack(alignment: .top, spacing: 0) {
      item(0, .home, "Home")
      item(1, .activity, "Activity")
      companion
      item(3, .wealth, "Wealth")
      item(4, .insights, "Insights")
    }
    .padding(.top, 9).padding(.horizontal, 4)
    .background { Color.surface.overlay(alignment: .top) { Rule() }.ignoresSafeArea(edges: .bottom) }
  }

  private func item(_ i: Int, _ glyph: Glyph, _ label: String) -> some View {
    let on = i == active
    return VStack(spacing: 4) {
      Icon(glyph, 24, on ? .brand : .faint).frame(width: 56, height: 32)
        .background(on ? Color.brandWash : .clear, in: Capsule(style: .circular))
      Line(label, on ? .body12w5Brand : .body12w5Faint)
    }
    .frame(maxWidth: .infinity).contentShape(Rectangle()).onTapGesture { onTap(i) }
  }

  /// The orb sits 20 above the row, its ring 24, and it takes 24 of layout.
  private var companion: some View {
    VStack(spacing: 4) {
      Color.clear.frame(width: 56, height: 24).overlay(alignment: .top) {
        Icon(.companion, 24, .bg).frame(width: 48, height: 48)
          .background { Circle().fill(Color.ink).shadow(color: Color(hex: 0x0E0D0B, alpha: 0.18), radius: 8, y: 6) }
          .frame(width: 56, height: 56).background(Color.surface, in: Circle()).offset(y: -24)
      }
      Line("Companion", .body12w5Faint)
    }
    .frame(maxWidth: .infinity)
  }
}
