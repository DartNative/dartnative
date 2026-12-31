// The Saldoa benchmark app (SPEC2.md) in Kotlin with Jetpack Compose.
package bench.saldoa

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.PageSize
import androidx.compose.foundation.pager.PagerState
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val Bg = Color(0xFFF1EFE7)
private val Surface = Color(0xFFF8F7F1)
private val Sunken = Color(0xFFE6E3D9)
private val Line = Color(0xFFD6D2C6)
private val Ink = Color(0xFF0E0D0B)
private val Muted = Color(0xFF55524A)
private val Faint = Color(0xFF8D897D)
private val Brand = Color(0xFF00724F)
private val BrandSoft = Color(0xFF7FBFA6)
private val BrandWash = Color(0xFFDCEBE3)
private val Gain = Color(0xFF2F8F3A)
private val GainText = Color(0xFF26762F)
private val GainWash = Color(0xFFE2EFE0)
private val Loss = Color(0xFFC5392B)
private val Warn = Color(0xFFB5872A)
private val WarnText = Color(0xFF77580C)
private val Attention = Color(0xFFF6EBD3)
private val ReviewBorder = Color(0xFFE7D3A6)
private val ReviewFill = Color(0xFFFBF4E4)
private val Sentinel = Color(0xFFFF00FF)

private val W4 = FontWeight.W400
private val W5 = FontWeight.W500
private val W6 = FontWeight.W600
private val Geist = FontFamily(Font(R.font.geist_regular, W4), Font(R.font.geist_medium, W5), Font(R.font.geist_semibold, W6))
private val Mono = FontFamily(Font(R.font.geistmono_regular, W4), Font(R.font.geistmono_medium, W5), Font(R.font.geistmono_semibold, W6))
private val Serif = FontFamily(Font(R.font.serif_regular, W4), Font(R.font.serif_italic, W4, FontStyle.Italic))
private val Icons = FontFamily(Font(R.font.icons))
private val FullLines = LineHeightStyle(LineHeightStyle.Alignment.Center, LineHeightStyle.Trim.None)

private fun type(family: FontFamily, size: Int, line: Int, weight: FontWeight, color: Color, tracking: Float = 0f) =
    TextStyle(color = color, fontSize = size.sp, fontWeight = weight, fontFamily = family, letterSpacing = tracking.sp,
        lineHeight = line.sp, lineHeightStyle = FullLines)

private val Body12 = type(Geist, 12, 16, W4, Muted)
private val Body12Faint = type(Geist, 12, 16, W4, Faint)
private val Body12w5 = type(Geist, 12, 16, W5, Muted)
private val Body12w5Faint = type(Geist, 12, 16, W5, Faint)
private val Body12w5Brand = type(Geist, 12, 16, W5, Brand)
private val Body12w5Bg = type(Geist, 12, 16, W5, Bg)
private val Body12Warn = type(Geist, 12, 16, W4, WarnText)
private val Body13Bg = type(Geist, 13, 16, W4, Bg)
private val Body14 = type(Geist, 14, 20, W4, Ink)
private val Body14Muted = type(Geist, 14, 20, W4, Muted)
private val Body14Faint = type(Geist, 14, 20, W4, Faint)
private val Body14Prompt = type(Geist, 14, 20, W4, Color(0xFFA8A59B))
private val Body14w5 = type(Geist, 14, 20, W5, Ink)
private val Body14w5Brand = type(Geist, 14, 20, W5, Brand)
private val Body14w6 = type(Geist, 14, 20, W6, Ink)
private val Body14w6Muted = type(Geist, 14, 20, W6, Muted)
private val Body14w6Warn = type(Geist, 14, 20, W6, WarnText)
private val Body14w6Bg = type(Geist, 14, 20, W6, Bg)
private val Body16Muted = type(Geist, 16, 24, W4, Muted)
private val Body16w5 = type(Geist, 16, 24, W5, Ink)
private val Body16w5White = type(Geist, 16, 24, W5, Color.White)
private val Body16w6 = type(Geist, 16, 24, W6, Ink)
private val Body18w6 = type(Geist, 18, 28, W6, Ink, -0.18f)
private val Body20w5 = type(Geist, 20, 24, W5, Ink, -0.4f)
private val Body24w5 = type(Geist, 24, 32, W5, Ink, -0.48f)
private val Num11Faint = type(Mono, 11, 16, W4, Faint, 0.66f)
private val Num12Faint = type(Mono, 12, 16, W4, Faint)
private val Num12Date = type(Mono, 12, 16, W4, Faint, 0.72f)
private val Num12w5Gain = type(Mono, 12, 16, W5, GainText)
private val Num13Muted = type(Mono, 13, 16, W4, Muted)
private val Num13w6White = type(Mono, 13, 16, W6, Color.White)
private val Num14w5 = type(Mono, 14, 20, W5, Ink)
private val Num14w5Gain = type(Mono, 14, 20, W5, GainText)
private val Num16 = type(Mono, 16, 24, W4, Ink)
private val Num16w5 = type(Mono, 16, 24, W5, Ink)
private val Num16w5Gain = type(Mono, 16, 24, W5, GainText)
private val Num20Faint = type(Mono, 20, 24, W4, Faint)
private val Num24Faint = type(Mono, 24, 28, W4, Faint)
private val Num32w5 = type(Mono, 32, 40, W5, Ink, -0.96f)
private val Num40w5 = type(Mono, 40, 48, W5, Ink, -1.2f)
private val Display32 = type(Serif, 32, 40, W4, Ink, -0.5f)
private val BrandItalic = SpanStyle(color = Brand, fontStyle = FontStyle.Italic)

private const val EYE = 0xE000
private const val BELL = 0xE001
private const val CHEVRON = 0xE002
private const val SETTINGS = 0xE003
private const val EXPORT = 0xE004
private const val PLUS = 0xE005
private const val SEARCH = 0xE006
private const val TREND_UP = 0xE007
private const val ARROW_RIGHT = 0xE008
private const val SPARKLE = 0xE009
private const val HOME = 0xE00A
private const val ACTIVITY = 0xE00B
private const val COMPANION = 0xE00C
private const val WEALTH = 0xE00D
private const val INSIGHTS = 0xE00E
private const val LOGO_UPPER = 0xE00F
private const val LOGO_LOWER = 0xE010

private val R8 = RoundedCornerShape(8.dp)
private val R12 = RoundedCornerShape(12.dp)
private val R16 = RoundedCornerShape(16.dp)
private val R24 = RoundedCornerShape(24.dp)
private val Full = RoundedCornerShape(percent = 50)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        window.isNavigationBarContrastEnforced = false
        setContent { Root() }
    }
}

@Composable
private fun T(text: String, style: TextStyle, modifier: Modifier = Modifier, oneLine: Boolean = false) =
    BasicText(text, modifier, style, overflow = if (oneLine) TextOverflow.Ellipsis else TextOverflow.Clip,
        maxLines = if (oneLine) 1 else Int.MAX_VALUE)

@Composable
private fun T(text: AnnotatedString, style: TextStyle) = BasicText(text, style = style)

@Composable
private fun Icon(code: Int, size: Int, color: Color, modifier: Modifier = Modifier) =
    BasicText(code.toChar().toString(), modifier, type(Icons, size, size, W4, color))

@Composable
private fun LogoMark(size: Int, modifier: Modifier = Modifier) = Box(modifier) {
    Icon(LOGO_UPPER, size, Brand)
    Icon(LOGO_LOWER, size, BrandSoft)
}

@Composable
private fun Dot(size: Dp, color: Color, shape: Shape = CircleShape) = Box(Modifier.size(size).background(color, shape))

@Composable
private fun Disc(size: Dp, color: Color, modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit) =
    Box(modifier.size(size).background(color, CircleShape), Alignment.Center, content = content)

private fun Modifier.tap(action: () -> Unit) = clickable(interactionSource = null, indication = null, onClick = action)

@Composable
private fun Mark(name: String) {
    val view = LocalView.current
    DisposableEffect(Unit) { markAfterDraw(view, name); onDispose {} }
}

@Composable
private fun Root() {
    var signedIn by remember { mutableStateOf(false) }
    Box(Modifier.fillMaxSize().background(Bg)) { if (signedIn) Shell() else Welcome { signedIn = true } }
}

// ───────────────────────────── Welcome ─────────────────────────────

private val Entrance = CubicBezierEasing(.3f, .7f, .3f, 1f)

/** Rise 12 and fade in, over 900 ms after [delay]; read while drawing, so nothing is composed or laid out per frame. */
private fun Modifier.rise(enter: Animatable<Float, *>, delay: Int) = graphicsLayer {
    val v = Entrance.transform(((enter.value * 1400 - delay) / 900).coerceIn(0f, 1f))
    alpha = v
    translationY = 12.dp.toPx() * (1 - v)
}

@Composable
private fun Welcome(onLogIn: () -> Unit) {
    val enter = remember { Animatable(0f) }
    LaunchedEffect(Unit) { enter.animateTo(1f, tween(1400, easing = LinearEasing)) }
    Mark("welcome_ready")
    BoxWithConstraints(Modifier.fillMaxSize().systemBarsPadding()) {
        val stage = if (maxHeight >= 780.dp) 440.dp else (440.dp - (780.dp - maxHeight)).coerceIn(320.dp, 440.dp)
        Row(Modifier.padding(start = 24.dp, top = 12.dp), verticalAlignment = Alignment.CenterVertically) {
            LogoMark(32)
            Spacer(Modifier.width(12.dp))
            T("Saldoa", Body24w5)
        }
        Box(Modifier.padding(start = 16.dp, top = 68.dp, end = 16.dp).fillMaxWidth().height(stage).background(Sunken, R24)) {
            LogoMark(160, Modifier.align(Alignment.Center))
            Row(Modifier.align(Alignment.BottomStart).padding(16.dp).rise(enter, 500).height(32.dp)
                .background(Surface, Full).border(1.dp, Line, Full).padding(horizontal = 12.dp),
                verticalAlignment = Alignment.CenterVertically) {
                Dot(6.dp, Brand)
                Spacer(Modifier.width(8.dp))
                T("Bank · Card · Invest · Loan", Body12w5)
            }
        }
        Column(Modifier.padding(start = 24.dp, top = 68.dp + stage + 32.dp, end = 24.dp)) {
            Box(Modifier.rise(enter, 0)) {
                T(buildAnnotatedString {
                    append("Your money,\n")
                    withStyle(BrandItalic) { append("one") }
                    append(" clear picture.")
                }, Display32)
            }
            Spacer(Modifier.height(8.dp))
            T("Bank accounts, cards, investments and loans, together in one view.", Body16Muted, Modifier.rise(enter, 100))
        }
        Row(Modifier.align(Alignment.BottomStart).padding(start = 16.dp, end = 16.dp, bottom = 32.dp).rise(enter, 200)) {
            Row(Modifier.weight(1.4f).height(56.dp).background(Brand, Full).padding(start = 24.dp, end = 8.dp),
                verticalAlignment = Alignment.CenterVertically) {
                T("Create account", Body16w5White, Modifier.weight(1f))
                Disc(40.dp, Surface) { Icon(ARROW_RIGHT, 16, Brand) }
            }
            Spacer(Modifier.width(8.dp))
            Box(Modifier.weight(1f).height(56.dp).border(1.dp, Line, Full).tap(onLogIn), Alignment.Center) { T("Log in", Body16w5) }
        }
    }
}

// ───────────────────────────── Shell ─────────────────────────────

/** Measured and kept, but not drawn, while its tab is not the chosen one. */
private fun Modifier.shownWhen(on: Boolean) = layout { content, limits ->
    val p = content.measure(limits)
    layout(p.width, p.height) { if (on) p.place(0, 0) }
}

@Composable
private fun Shell() {
    var tab by remember { mutableIntStateOf(0) }
    var visited by remember { mutableStateOf(false) }
    Column(Modifier.fillMaxSize()) {
        Box(Modifier.weight(1f).fillMaxWidth()) {
            Box(Modifier.shownWhen(tab == 0)) { Home() }
            if (visited) Box(Modifier.shownWhen(tab == 1)) { Activity() }
        }
        TabBar(tab) { if (it < 2) { tab = it; if (it == 1) visited = true } }
    }
}

@Composable
private fun TabBar(active: Int, choose: (Int) -> Unit) {
    val inset = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()
    Column(Modifier.fillMaxWidth().background(Surface)) {
        Rule()
        Row(Modifier.padding(start = 4.dp, top = 8.dp, end = 4.dp, bottom = maxOf(inset, 8.dp))) {
            TabItem(HOME, "Home", active == 0, Modifier.weight(1f)) { choose(0) }
            TabItem(ACTIVITY, "Activity", active == 1, Modifier.weight(1f)) { choose(1) }
            Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                Box(Modifier.size(56.dp, 24.dp).wrapContentHeight(Alignment.Bottom, unbounded = true)) {
                    Disc(56.dp, Surface, Modifier.offset(y = 8.dp)) {
                        Disc(48.dp, Ink, Modifier.shadow(6.dp, CircleShape)) { Icon(COMPANION, 24, Bg) }
                    }
                }
                Spacer(Modifier.height(4.dp))
                T("Companion", Body12w5Faint)
            }
            TabItem(WEALTH, "Wealth", active == 3, Modifier.weight(1f)) { choose(3) }
            TabItem(INSIGHTS, "Insights", active == 4, Modifier.weight(1f)) { choose(4) }
        }
    }
}

@Composable
private fun TabItem(icon: Int, label: String, on: Boolean, modifier: Modifier, choose: () -> Unit) =
    Column(modifier.tap(choose), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(56.dp, 32.dp).then(if (on) Modifier.background(BrandWash, Full) else Modifier), Alignment.Center) {
            Icon(icon, 24, if (on) Brand else Faint)
        }
        Spacer(Modifier.height(4.dp))
        T(label, if (on) Body12w5Brand else Body12w5Faint)
    }

// ───────────────────────────── Home ─────────────────────────────

private val hidden = mutableStateOf(false)

@Composable
private fun Amount(value: String, style: TextStyle, modifier: Modifier = Modifier) =
    T(if (hidden.value) masked(value) else value, style, modifier, oneLine = true)

@Composable
private fun Rule() = Box(Modifier.fillMaxWidth().height(1.dp).background(Line))

@Composable
private fun Panel(content: @Composable ColumnScope.() -> Unit) =
    Column(Modifier.fillMaxWidth().background(Surface, R24).border(1.dp, Line, R24).padding(21.dp), content = content)

@Composable
private fun Ends(height: Dp = Dp.Unspecified, content: @Composable RowScope.() -> Unit) = Row(
    Modifier.fillMaxWidth().then(if (height == Dp.Unspecified) Modifier else Modifier.height(height)),
    Arrangement.SpaceBetween, Alignment.CenterVertically, content)

@Composable
private fun SectionHeader(title: String, action: String) = Ends(32.dp) { T(title, Body18w6); T(action, Body14w5Brand) }

@Composable
private fun Home() {
    Mark("home_ready")
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).statusBarsPadding().padding(bottom = 32.dp)) {
        TopBar()
        Column(Modifier.padding(start = 16.dp, top = 8.dp, end = 16.dp)) {
            T("WEDNESDAY · 9 DECEMBER", Num12Date)
            Spacer(Modifier.height(4.dp))
            T(buildAnnotatedString {
                append("Good evening, ")
                withStyle(BrandItalic) { append("Aarav") }
                append(".")
            }, Display32)
        }
        Column(Modifier.padding(start = 16.dp, top = 24.dp, end = 16.dp)) {
            AttentionBar()
            Spacer(Modifier.height(16.dp))
            NetWorth()
            Spacer(Modifier.height(16.dp))
            Month()
            Spacer(Modifier.height(16.dp))
            SectionHeader("What stands out", "All insights")
            Spacer(Modifier.height(8.dp))
        }
        InsightCards()
        Column(Modifier.padding(start = 16.dp, top = 8.dp, end = 16.dp)) {
            SectionHeader("Recent", "See all")
            Spacer(Modifier.height(8.dp))
            Column(Modifier.background(Line, R16).padding(1.dp)) {
                TxRow("SW", "Swiggy", "Food and dining · 8:42 pm", "−₹486", false, Surface, InnerTop, hide = true)
                Spacer(Modifier.height(1.dp))
                TxRow("AC", "Salary", "Acme Labs · 1 Dec", "+₹1,20,000", true, Surface, RectangleShape, hide = true)
                Spacer(Modifier.height(1.dp))
                TxRow("BB", "BigBasket", "Groceries · 7 Dec", "−₹2,318", false, Surface, InnerBottom, hide = true)
            }
            Spacer(Modifier.height(16.dp))
            CompanionEntry()
        }
    }
}

@Composable
private fun TopBar() = Row(Modifier.fillMaxWidth().height(56.dp).padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically) {
    LogoMark(24)
    Spacer(Modifier.width(8.dp))
    T("Saldoa", Body20w5)
    Spacer(Modifier.weight(1f))
    EyeButton()
    Spacer(Modifier.width(4.dp))
    Box(Modifier.size(40.dp)) {
        Icon(BELL, 20, Muted, Modifier.align(Alignment.Center))
        Disc(12.dp, Surface, Modifier.align(Alignment.TopEnd).offset((-7).dp, 6.dp)) { Dot(8.dp, Loss) }
    }
    Spacer(Modifier.width(8.dp))
    Disc(40.dp, Ink) { T("AM", Body14w6Bg) }
}

@Composable
private fun EyeButton() {
    val on = hidden.value
    Box(Modifier.size(44.dp).then(if (on) Modifier.background(BrandWash, CircleShape) else Modifier)
        .tap { hidden.value = !hidden.value }, Alignment.Center) { Icon(EYE, 20, if (on) Brand else Muted) }
}

@Composable
private fun AttentionBar() = Row(Modifier.fillMaxWidth().background(Attention, R16).padding(16.dp, 12.dp),
    verticalAlignment = Alignment.CenterVertically) {
    Disc(28.dp, Warn) { T("3", Num13w6White) }
    Spacer(Modifier.width(12.dp))
    Column(Modifier.weight(1f)) {
        T("3 things need you", Body14w6Warn)
        T("HDFC card due in 4 days · 1 bank sync late", Body12Warn, oneLine = true)
    }
    Spacer(Modifier.width(12.dp))
    Icon(CHEVRON, 20, WarnText)
}

@Composable
private fun BigAmount(value: String, symbol: TextStyle, style: TextStyle) = Row {
    T("₹", symbol, Modifier.alignByBaseline())
    Spacer(Modifier.width(2.dp))
    Amount(value, style, Modifier.alignByBaseline())
}

@Composable
private fun NetWorth() = Panel {
    Ends { T("Net worth", Body14Muted); T("Updated 6:02 pm", Num12Faint) }
    Spacer(Modifier.height(6.dp))
    BigAmount("18,42,300", Num24Faint, Num40w5)
    Spacer(Modifier.height(6.dp))
    Row(verticalAlignment = Alignment.CenterVertically) {
        Row(Modifier.height(24.dp).background(GainWash, R8).padding(horizontal = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(TREND_UP, 12, GainText)
            Spacer(Modifier.width(4.dp))
            T("+₹62,140 · 3.5%", Num12w5Gain)
        }
        Spacer(Modifier.width(8.dp))
        T("since 1 Dec", Body12Faint)
    }
    Spacer(Modifier.height(12.dp))
    Sparkline()
    Spacer(Modifier.height(16.dp))
    Rule()
    Spacer(Modifier.height(14.dp))
    Row(verticalAlignment = Alignment.Bottom) {
        Split("You own", "₹24,08,900", Modifier.weight(1f))
        Spacer(Modifier.width(12.dp))
        Split("You owe", "₹5,66,600", Modifier.weight(1f))
        Spacer(Modifier.width(12.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            T("Wealth", Body14w5Brand)
            Spacer(Modifier.width(2.dp))
            Icon(CHEVRON, 16, Brand)
        }
    }
}

@Composable
private fun Split(label: String, value: String, modifier: Modifier) = Column(modifier) {
    T(label, Body12)
    Spacer(Modifier.height(2.dp))
    Amount(value, Num16)
}

@Composable
private fun Sparkline() = Canvas(Modifier.fillMaxWidth().height(48.dp)) {
    val left = -4.dp.toPx()
    val width = size.width + 8.dp.toPx()
    val line = Path()
    for (i in sparkX.indices) {
        val x = left + sparkX[i] / 358f * width
        val y = sparkY[i] / 48f * size.height
        if (i == 0) line.moveTo(x, y) else line.lineTo(x, y)
    }
    val fill = Path().apply { addPath(line); lineTo(left + width, size.height); lineTo(left, size.height); close() }
    drawPath(fill, Brush.verticalGradient(listOf(Gain.copy(alpha = .16f), Gain.copy(alpha = 0f))))
    drawPath(line, Gain, style = Stroke(2.dp.toPx(), join = StrokeJoin.Round))
}

@Composable
private fun Month() = Panel {
    Ends { T("December so far", Body14Muted); T("22 days left", Num12Faint) }
    Spacer(Modifier.height(10.dp))
    T("Left over", Body12)
    BigAmount("41,550", Num20Faint, Num32w5)
    Spacer(Modifier.height(14.dp))
    Row {
        Legend(Brand, "Money in", "₹1,20,000", Modifier.weight(1f))
        Spacer(Modifier.width(12.dp))
        Legend(Faint, "Money out", "₹78,450", Modifier.weight(1f))
    }
    Spacer(Modifier.height(16.dp))
    Rule()
    Spacer(Modifier.height(16.dp))
    Ends { T("Monthly budget", Body14w5); Amount("₹78,450 of ₹1,05,000", Num13Muted) }
    Spacer(Modifier.height(8.dp))
    Box(Modifier.fillMaxWidth().height(8.dp).background(Sunken, RoundedCornerShape(4.dp))) {
        Box(Modifier.fillMaxWidth(.75f).fillMaxHeight().background(Warn, RoundedCornerShape(4.dp)))
    }
    Spacer(Modifier.height(6.dp))
    T("Spending a little fast for the 9th", Body12)
}

@Composable
private fun Legend(color: Color, label: String, value: String, modifier: Modifier) = Column(modifier) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Dot(8.dp, color, RoundedCornerShape(2.dp))
        Spacer(Modifier.width(6.dp))
        T(label, Body12)
    }
    Amount(value, Num16)
}

@Composable
private fun InsightCards() {
    val pages = rememberPagerState { insights.size }
    HorizontalPager(pages, Modifier.fillMaxWidth().height(176.dp), PaddingValues(horizontal = 16.dp), PageSize.Fixed(296.dp),
        pageSpacing = 12.dp) { InsightCard(insights[it]) }
    Spacer(Modifier.height(4.dp))
    PageDots(pages)
}

@Composable
private fun PageDots(pages: PagerState) = Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally)) {
    for (i in insights.indices) {
        val on = i == pages.currentPage
        Box(Modifier.size(if (on) 18.dp else 6.dp, 6.dp).background(if (on) Ink else Line, RoundedCornerShape(3.dp)))
    }
}

@Composable
private fun InsightCard(it: Insight) = Column(Modifier.fillMaxSize().background(Surface, R16).border(1.dp, Line, R16).padding(17.dp)) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Dot(6.dp, Color(it.dot))
        Spacer(Modifier.width(6.dp))
        T(it.kind, Num11Faint)
    }
    Spacer(Modifier.height(8.dp))
    T(it.title, Body16w6)
    Spacer(Modifier.height(8.dp))
    T(it.body, Body14Muted)
    Spacer(Modifier.weight(1f))
    Row(verticalAlignment = Alignment.CenterVertically) {
        T(it.link, Body14w5Brand)
        Spacer(Modifier.width(4.dp))
        Icon(CHEVRON, 16, Brand)
    }
}

@Composable
private fun CompanionEntry() = Column(Modifier.fillMaxWidth().background(Ink, R24).padding(16.dp)) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Disc(28.dp, Brand) { Icon(SPARKLE, 14, Color.White) }
        Spacer(Modifier.width(8.dp))
        T("Ask Companion", Body14w6Bg)
    }
    Spacer(Modifier.height(12.dp))
    Box(Modifier.fillMaxWidth().height(44.dp).background(Color(0x14FFFFFF), Full).border(1.dp, Color(0x24FFFFFF), Full)
        .padding(horizontal = 17.dp), Alignment.CenterStart) { T("Ask anything about your money…", Body14Prompt) }
    Spacer(Modifier.height(10.dp))
    Box(Modifier.fillMaxWidth().height(32.dp).clipToBounds()) {
        Row(Modifier.wrapContentWidth(Alignment.Start, unbounded = true)) {
            Pill("Why is eating out up this month?")
            Spacer(Modifier.width(8.dp))
            Pill("What's due this week?")
        }
    }
}

@Composable
private fun Pill(text: String) = Box(Modifier.height(32.dp).background(Color(0x1AFFFFFF), Full).padding(horizontal = 12.dp), Alignment.Center) {
    T(text, Body13Bg)
}

// ───────────────────────────── Transaction row ─────────────────────────────

private val InnerTop = RoundedCornerShape(topStart = 15.dp, topEnd = 15.dp)
private val InnerBottom = RoundedCornerShape(bottomStart = 15.dp, bottomEnd = 15.dp)
private val InnerBoth = RoundedCornerShape(15.dp)
private val OuterTop = RoundedCornerShape(topStart = 16.dp, topEnd = 16.dp)
private val OuterBottom = RoundedCornerShape(bottomStart = 16.dp, bottomEnd = 16.dp)
private val Inner = arrayOf(RectangleShape, InnerTop, InnerBottom, InnerBoth)
private val Outer = arrayOf(RectangleShape, OuterTop, OuterBottom, R16)

@Composable
private fun TxRow(initials: String, title: String, meta: String, amount: String, income: Boolean, fill: Color, shape: Shape,
    hide: Boolean = false) = Row(Modifier.fillMaxWidth().height(64.dp).background(fill, shape).padding(16.dp, 8.dp),
    verticalAlignment = Alignment.CenterVertically) {
    Box(Modifier.size(40.dp).background(Sunken, R12), Alignment.Center) { T(initials, Body14w6Muted) }
    Spacer(Modifier.width(12.dp))
    Column(Modifier.weight(1f)) {
        T(title, Body16w5, oneLine = true)
        T(meta, Body14Muted, oneLine = true)
    }
    Spacer(Modifier.width(12.dp))
    val style = if (income) Num16w5Gain else Num16w5
    if (hide) Amount(amount, style) else T(amount, style)
}

// ───────────────────────────── Activity ─────────────────────────────

@Composable
private fun Activity() {
    var filter by remember { mutableIntStateOf(0) }
    var query by remember { mutableStateOf("") }
    val items by remember { derivedStateOf { Items.build(filter, query) } }
    val list = rememberLazyListState()
    Mark("activity_ready")
    Column(Modifier.fillMaxSize().statusBarsPadding()) {
        Row(Modifier.padding(start = 16.dp, top = 8.dp, end = 16.dp), verticalAlignment = Alignment.CenterVertically) {
            T("Activity", Display32, Modifier.weight(1f))
            Disc(40.dp, Surface, Modifier.border(1.dp, Line, CircleShape)) { Icon(SETTINGS, 20, Ink) }
            Spacer(Modifier.width(8.dp))
            Disc(40.dp, Surface, Modifier.border(1.dp, Line, CircleShape)) { Icon(EXPORT, 20, Ink) }
            Spacer(Modifier.width(8.dp))
            Disc(40.dp, Ink) { Icon(PLUS, 20, Bg) }
        }
        Search(query) { query = it; list.requestScrollToItem(0) }
        Row(Modifier.padding(start = 16.dp, top = 12.dp, end = 16.dp), Arrangement.spacedBy(8.dp)) {
            for (i in 0..3) Chip(i, filter == i) { filter = i; list.requestScrollToItem(0) }
        }
        // The list's own background is the magenta sentinel: any of it on screen is a part not drawn yet.
        LazyColumn(Modifier.weight(1f).fillMaxWidth().background(Sentinel), list) {
            val shown = items
            items(shown.length + 2, contentType = {
                if (it == 0 || it == shown.length + 1) 9 else shown.kind[it - 1] and 7
            }) { i ->
                if (i == 0) Box(Modifier.fillMaxWidth().height(16.dp).background(Bg))
                else if (i > shown.length) Box(Modifier.fillMaxWidth().height(32.dp).background(Bg))
                else {
                    val k = shown.kind[i - 1]
                    when (k and 7) {
                        SUMMARY -> Summary()
                        REVIEW_HEADER -> Header("To review", shown.label[i - 1]!!, Body14w6Warn)
                        DAY_HEADER -> Header(dayLabel(shown.ref[i - 1]), shown.label[i - 1]!!, Body14w6)
                        else -> RowItem(transactions[shown.ref[i - 1]], k and 7 == REVIEW_ROW, k and FIRST != 0, k and LAST != 0)
                    }
                }
            }
        }
    }
}

@Composable
private fun Search(query: String, change: (String) -> Unit) = BasicTextField(query, change,
    Modifier.padding(start = 16.dp, top = 16.dp, end = 16.dp).fillMaxWidth().height(48.dp),
    textStyle = Body14, singleLine = true, cursorBrush = SolidColor(Brand)) { field ->
    Row(Modifier.fillMaxSize().background(Surface, Full).border(1.dp, Line, Full).padding(horizontal = 17.dp),
        verticalAlignment = Alignment.CenterVertically) {
        Icon(SEARCH, 20, Faint)
        Spacer(Modifier.width(12.dp))
        Box(Modifier.weight(1f)) {
            if (query.isEmpty()) T("Search merchants, notes or amounts", Body14Faint, oneLine = true)
            field()
        }
    }
}

@Composable
private fun Chip(index: Int, on: Boolean, choose: () -> Unit) = Row(Modifier.height(32.dp).background(if (on) Ink else Surface, Full)
    .border(1.dp, if (on) Ink else Line, Full).tap(choose).padding(horizontal = 13.dp), verticalAlignment = Alignment.CenterVertically) {
    if (index == 3 && !on) {
        Dot(6.dp, Brand)
        Spacer(Modifier.width(8.dp))
    }
    T(filterLabels[index], if (on) Body12w5Bg else Body12w5)
}

@Composable
private fun Summary() = Box(Modifier.fillMaxWidth().height(62.dp).background(Bg).padding(horizontal = 16.dp)) {
    Row(Modifier.fillMaxSize().background(Sunken, R16).padding(16.dp, 12.dp), Arrangement.SpaceBetween) {
        SummaryCell("December", "142 payments", Num14w5)
        SummaryCell("In", "₹1,20,000", Num14w5Gain)
        SummaryCell("Out", "₹78,450", Num14w5)
    }
}

@Composable
private fun SummaryCell(label: String, value: String, style: TextStyle) = Column {
    T(label, Body12)
    Spacer(Modifier.height(2.dp))
    T(value, style)
}

@Composable
private fun Header(label: String, total: String, style: TextStyle) =
    Row(Modifier.fillMaxWidth().height(52.dp).background(Bg).padding(start = 20.dp, top = 24.dp, end = 20.dp, bottom = 8.dp),
        Arrangement.SpaceBetween) {
        T(label, style, Modifier.alignByBaseline())
        T(total, Num12Faint, Modifier.alignByBaseline())
    }

@Composable
private fun RowItem(t: Tx, review: Boolean, first: Boolean, last: Boolean) {
    val corners = (if (first) 1 else 0) or (if (last) 2 else 0)
    Box(Modifier.fillMaxWidth().height(if (last) 66.dp else 65.dp).background(Bg).padding(horizontal = 16.dp)
        .background(if (review) ReviewBorder else Line, Outer[corners])
        .padding(start = 1.dp, top = 1.dp, end = 1.dp, bottom = if (last) 1.dp else 0.dp)) {
        TxRow(t.initials, t.merchant, t.meta, t.amount, t.income, if (review) ReviewFill else Surface, Inner[corners])
    }
}
