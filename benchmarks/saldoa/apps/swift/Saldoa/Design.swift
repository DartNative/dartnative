import SwiftUI

// SPEC2.md, Tokens.

extension Color {
  init(hex: UInt32, alpha: Double = 1) {
    self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
              blue: Double(hex & 0xFF) / 255, opacity: alpha)
  }
  static let bg = Color(hex: 0xF1EFE7), surface = Color(hex: 0xF8F7F1), sunken = Color(hex: 0xE6E3D9)
  static let border = Color(hex: 0xD6D2C6), ink = Color(hex: 0x0E0D0B), muted = Color(hex: 0x55524A)
  static let faint = Color(hex: 0x8D897D), brand = Color(hex: 0x00724F), brandSoft = Color(hex: 0x7FBFA6)
  static let brandWash = Color(hex: 0xDCEBE3), gain = Color(hex: 0x2F8F3A), gainText = Color(hex: 0x26762F)
  static let gainWash = Color(hex: 0xE2EFE0), loss = Color(hex: 0xC5392B), warn = Color(hex: 0xB5872A)
  static let warnText = Color(hex: 0x77580C), attention = Color(hex: 0xF6EBD3)
  static let reviewBorder = Color(hex: 0xE7D3A6), reviewFill = Color(hex: 0xFBF4E4)
  /// BENCH BUILD RULE: the Activity list's own background. Any magenta on screen is a part of the list not drawn yet.
  static let sentinel = Color(hex: 0xFF00FF)
}

/// A text style: the family's face, the size, the line's height, the tracking and the color.
struct Style {
  let font: Font
  let size: CGFloat, line: CGFloat, tracking: CGFloat
  let color: Color
  /// What the line's height adds to the font's own, above and below.
  let pad: CGFloat

  init(_ face: String, _ size: CGFloat, _ line: CGFloat, _ color: Color, tracking: CGFloat = 0) {
    font = .custom(face, fixedSize: size)
    self.size = size; self.line = line; self.tracking = tracking; self.color = color
    pad = line - (UIFont(name: face, size: size)?.lineHeight ?? size * 1.2)
  }

  static let body12Muted = Style("Geist-Regular", 12, 16, .muted), body12Faint = Style("Geist-Regular", 12, 16, .faint)
  static let body12w5Muted = Style("Geist-Medium", 12, 16, .muted), body12w5Faint = Style("Geist-Medium", 12, 16, .faint)
  static let body12w5Brand = Style("Geist-Medium", 12, 16, .brand), body12w5Bg = Style("Geist-Medium", 12, 16, .bg)
  static let body12Warn = Style("Geist-Regular", 12, 16, .warnText), body13Bg = Style("Geist-Regular", 13, 16, .bg)
  static let body14 = Style("Geist-Regular", 14, 20, .ink), body14Muted = Style("Geist-Regular", 14, 20, .muted)
  static let body14Faint = Style("Geist-Regular", 14, 20, .faint), body14Prompt = Style("Geist-Regular", 14, 20, Color(hex: 0xA8A59B))
  static let body14w5 = Style("Geist-Medium", 14, 20, .ink), body14w5Brand = Style("Geist-Medium", 14, 20, .brand)
  static let body14w6 = Style("Geist-SemiBold", 14, 20, .ink), body14w6Muted = Style("Geist-SemiBold", 14, 20, .muted)
  static let body14w6Warn = Style("Geist-SemiBold", 14, 20, .warnText), body14w6Bg = Style("Geist-SemiBold", 14, 20, .bg)
  static let body16Muted = Style("Geist-Regular", 16, 24, .muted), body16w5 = Style("Geist-Medium", 16, 24, .ink)
  static let body16w5OnBrand = Style("Geist-Medium", 16, 24, .white), body16w6 = Style("Geist-SemiBold", 16, 24, .ink)
  static let body18w6 = Style("Geist-SemiBold", 18, 28, .ink, tracking: -0.18)
  static let body20w5 = Style("Geist-Medium", 20, 24, .ink, tracking: -0.4), body24w5 = Style("Geist-Medium", 24, 32, .ink, tracking: -0.48)
  static let num11Faint = Style("GeistMono-Regular", 11, 16, .faint, tracking: 0.66)
  static let num12Faint = Style("GeistMono-Regular", 12, 16, .faint), num12Date = Style("GeistMono-Regular", 12, 16, .faint, tracking: 0.72)
  static let num12w5Gain = Style("GeistMono-Medium", 12, 16, .gainText), num13Muted = Style("GeistMono-Regular", 13, 16, .muted)
  static let num13w6White = Style("GeistMono-SemiBold", 13, 16, .white)
  static let num14w5 = Style("GeistMono-Medium", 14, 20, .ink), num14w5Gain = Style("GeistMono-Medium", 14, 20, .gainText)
  static let num16 = Style("GeistMono-Regular", 16, 24, .ink), num16w5 = Style("GeistMono-Medium", 16, 24, .ink)
  static let num16w5Gain = Style("GeistMono-Medium", 16, 24, .gainText)
  static let num20Faint = Style("GeistMono-Regular", 20, 24, .faint), num24Faint = Style("GeistMono-Regular", 24, 28, .faint)
  static let num32w5 = Style("GeistMono-Medium", 32, 40, .ink, tracking: -0.96), num40w5 = Style("GeistMono-Medium", 40, 48, .ink, tracking: -1.2)
  static let display32 = Style("SourceSerif4Display-Regular", 32, 40, .ink, tracking: -0.5)
  static let display32Brand = Style("SourceSerif4Display-It", 32, 40, .brand, tracking: -0.5)
}

extension Text {
  init(_ s: String, _ style: Style) {
    self = Text(verbatim: s).font(style.font).tracking(style.tracking).foregroundColor(style.color)
  }
  /// The line's height of [style], as the design counts it.
  func lines(_ style: Style, _ limit: Int? = nil) -> some View {
    lineLimit(limit).lineSpacing(style.pad).padding(.vertical, style.pad / 2)
  }
}

/// A text of one line, at its line's height.
struct Line: View {
  let text: String
  let style: Style
  init(_ text: String, _ style: Style) { self.text = text; self.style = style }
  var body: some View { Text(text, style).lineLimit(1).frame(height: style.line) }
}

enum Glyph: UInt32 {
  case eye = 0xE000, bell, chevron, settings, export, plus, search, trendUp, arrowRight, sparkle, home, activity
  case companion, wealth, insights, logoUpper, logoLower
}

struct Icon: View {
  let glyph: Glyph, size: CGFloat, color: Color
  init(_ glyph: Glyph, _ size: CGFloat, _ color: Color) { self.glyph = glyph; self.size = size; self.color = color }
  var body: some View {
    Text(verbatim: String(UnicodeScalar(glyph.rawValue)!)).font(.custom("SaldoaIcons", fixedSize: size))
      .foregroundColor(color).frame(width: size, height: size)
  }
}

struct LogoMark: View {
  let size: CGFloat
  var body: some View {
    ZStack { Icon(.logoUpper, size, .brand); Icon(.logoLower, size, .brandSoft) }
  }
}

struct Dot: View {
  let size: CGFloat, color: Color
  init(_ size: CGFloat, _ color: Color) { self.size = size; self.color = color }
  var body: some View { Circle().fill(color).frame(width: size, height: size) }
}

struct Rule: View {
  var body: some View { Color.border.frame(height: 1) }
}

extension View {
  /// A filled shape with a line inside its edge.
  func box<S: InsettableShape>(_ fill: Color, _ shape: S, line: Color? = nil) -> some View {
    background { shape.fill(fill).overlay { if let line { shape.strokeBorder(line, lineWidth: 1) } } }
  }
}

func round(_ r: CGFloat) -> RoundedRectangle { RoundedRectangle(cornerRadius: r, style: .circular) }
