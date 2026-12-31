// The Saldoa benchmark app (SPEC2.md) in Kotlin with Android's own Views: no framework between the app and the platform.
package bench.saldoa

import android.animation.ValueAnimator
import android.app.Activity
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.Editable
import android.text.SpannableString
import android.text.Spanned
import android.text.TextUtils
import android.text.TextWatcher
import android.text.style.ForegroundColorSpan
import android.text.style.TypefaceSpan
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.animation.LinearInterpolator
import android.view.animation.PathInterpolator
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.PagerSnapHelper
import androidx.recyclerview.widget.RecyclerView
import kotlin.math.roundToInt

private const val BG = 0xFFF1EFE7.toInt()
private const val SURFACE = 0xFFF8F7F1.toInt()
private const val SUNKEN = 0xFFE6E3D9.toInt()
private const val LINE = 0xFFD6D2C6.toInt()
private const val INK = 0xFF0E0D0B.toInt()
private const val MUTED = 0xFF55524A.toInt()
private const val FAINT = 0xFF8D897D.toInt()
private const val BRAND = 0xFF00724F.toInt()
private const val BRAND_SOFT = 0xFF7FBFA6.toInt()
private const val BRAND_WASH = 0xFFDCEBE3.toInt()
private const val GAIN = 0xFF2F8F3A.toInt()
private const val GAIN_TEXT = 0xFF26762F.toInt()
private const val GAIN_WASH = 0xFFE2EFE0.toInt()
private const val LOSS = 0xFFC5392B.toInt()
private const val WARN = 0xFFB5872A.toInt()
private const val WARN_TEXT = 0xFF77580C.toInt()
private const val ATTENTION = 0xFFF6EBD3.toInt()
private const val REVIEW_LINE = 0xFFE7D3A6.toInt()
private const val REVIEW_FILL = 0xFFFBF4E4.toInt()
private const val SENTINEL = 0xFFFF00FF.toInt()
private const val WRAP = ViewGroup.LayoutParams.WRAP_CONTENT
private const val FILL = ViewGroup.LayoutParams.MATCH_PARENT
private const val PILL = 999f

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

private var density = 1f
private fun dp(v: Number) = (v.toFloat() * density).roundToInt()

private class Fonts(c: Context) {
    val geist = arrayOf(c.resources.getFont(R.font.geist_regular), c.resources.getFont(R.font.geist_medium), c.resources.getFont(R.font.geist_semibold))
    val mono by lazy(LazyThreadSafetyMode.NONE) { arrayOf(c.resources.getFont(R.font.geistmono_regular), c.resources.getFont(R.font.geistmono_medium), c.resources.getFont(R.font.geistmono_semibold)) }
    val serif: Typeface = c.resources.getFont(R.font.serif_regular)
    val italic: Typeface = c.resources.getFont(R.font.serif_italic)
    val icons: Typeface = c.resources.getFont(R.font.icons)
}

private lateinit var fonts: Fonts

private class Style(val face: () -> Typeface, val size: Int, val line: Int, val color: Int, val tracking: Float = 0f)

private fun body(size: Int, line: Int, weight: Int, color: Int, tracking: Float = 0f) = Style({ fonts.geist[weight - 4] }, size, line, color, tracking)
private fun num(size: Int, line: Int, weight: Int, color: Int, tracking: Float = 0f) = Style({ fonts.mono[weight - 4] }, size, line, color, tracking)

private val body12 = body(12, 16, 4, MUTED)
private val body14Muted = body(14, 20, 4, MUTED)
private val body14w5Brand = body(14, 20, 5, BRAND)
private val body14w6 = body(14, 20, 6, INK)
private val body14w6Bg = body(14, 20, 6, BG)
private val body16w5 = body(16, 24, 5, INK)
private val num12Faint = num(12, 16, 4, FAINT)
private val num14w5 = num(14, 20, 5, INK)
private val num16 = num(16, 24, 4, INK)
private val num16w5 = num(16, 24, 5, INK)
private val num16w5Gain = num(16, 24, 5, GAIN_TEXT)
private val display32 = Style({ fonts.serif }, 32, 40, INK, -0.5f)

private fun TextView.style(s: Style) {
    typeface = s.face()
    setTextSize(TypedValue.COMPLEX_UNIT_DIP, s.size.toFloat())
    setTextColor(s.color)
    letterSpacing = s.tracking / s.size
    includeFontPadding = false
}

/** One line, as tall as its line height, its glyphs centered in it. */
private fun Context.text(value: CharSequence, s: Style, ellipsis: Boolean = false) = TextView(this).apply {
    style(s)
    isSingleLine = true
    if (ellipsis) ellipsize = TextUtils.TruncateAt.END else ellipsize = null
    gravity = Gravity.CENTER_VERTICAL
    height = dp(s.line)
    text = value
}

/** A paragraph that wraps, on lines of its line height. */
private fun Context.paragraph(value: CharSequence, s: Style) = TextView(this).apply {
    style(s)
    val line = dp(s.line)
    val extra = line - paint.getFontMetricsInt(null)
    lineHeight = line
    setPadding(0, extra / 2, 0, extra - extra / 2)
    text = value
}

private fun Context.icon(code: Int, size: Int, color: Int) = TextView(this).apply {
    typeface = fonts.icons
    setTextSize(TypedValue.COMPLEX_UNIT_DIP, size.toFloat())
    setTextColor(color)
    includeFontPadding = false
    gravity = Gravity.CENTER
    text = code.toChar().toString()
}

private fun Context.logo(size: Int) = FrameLayout(this).apply {
    addView(icon(LOGO_UPPER, size, BRAND))
    addView(icon(LOGO_LOWER, size, BRAND_SOFT))
}

private fun box(fill: Int, radius: Float = 0f, edge: Int = 0): GradientDrawable = GradientDrawable().apply {
    setColor(fill)
    cornerRadius = radius * density
    if (edge != 0) setStroke(dp(1), edge)
}

private fun corners(fill: Int, top: Float, bottom: Float) = GradientDrawable().apply {
    setColor(fill)
    val t = top * density
    val b = bottom * density
    cornerRadii = floatArrayOf(t, t, t, t, b, b, b, b)
}

private fun row(w: Int = WRAP, h: Int = WRAP, weight: Float = 0f, start: Int = 0, top: Int = 0) =
    LinearLayout.LayoutParams(w, h, weight).apply { marginStart = start; topMargin = top }

private fun at(w: Int, h: Int, gravity: Int, start: Int = 0, top: Int = 0, end: Int = 0, bottom: Int = 0) =
    FrameLayout.LayoutParams(w, h, gravity).apply { marginStart = start; topMargin = top; marginEnd = end; bottomMargin = bottom }

private inline fun Context.across(content: LinearLayout.() -> Unit) =
    LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL; isBaselineAligned = false; content() }

private inline fun Context.down(content: LinearLayout.() -> Unit) =
    LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; content() }

private fun Context.disc(size: Int, fill: Int, child: View, edge: Int = 0) = FrameLayout(this).apply {
    background = box(fill, size / 2f, edge)
    layoutParams = row(dp(size), dp(size))
    val own = child.layoutParams
    addView(child, at(own?.width ?: WRAP, own?.height ?: WRAP, Gravity.CENTER))
}

private fun Context.dot(size: Int, color: Int, radius: Float = size / 2f) = View(this).apply {
    background = box(color, radius); layoutParams = row(dp(size), dp(size))
}

private fun Context.rule() = View(this).apply { setBackgroundColor(LINE) }

private fun Context.between(left: View, right: View) = across {
    addView(left, row()); addView(View(context), row(0, 0, 1f)); addView(right, row())
}

private fun italic(text: String, word: String) = SpannableString(text).apply {
    val s = text.lastIndexOf(word)
    setSpan(TypefaceSpan(fonts.italic), s, s + word.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
    setSpan(ForegroundColorSpan(BRAND), s, s + word.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
}

class MainActivity : Activity() {
    private var insetTop = 0
    private var insetBottom = 0
    private lateinit var root: FrameLayout
    private var filled = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        density = resources.displayMetrics.density
        fonts = Fonts(this)
        window.setDecorFitsSystemWindows(false)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        window.isNavigationBarContrastEnforced = false
        window.decorView.systemUiVisibility = window.decorView.systemUiVisibility or
            View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR or View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR
        window.setBackgroundDrawable(null)
        root = FrameLayout(this).apply { setBackgroundColor(BG) }
        val bars = windowManager.currentWindowMetrics.windowInsets.getInsets(WindowInsets.Type.systemBars())
        insetTop = bars.top
        insetBottom = bars.bottom
        root.addView(welcome(windowManager.currentWindowMetrics.bounds.height()))
        setContentView(root)
        markAfterDraw(root, "welcome_ready")
    }

    // ───────────────────────────── Welcome ─────────────────────────────

    private fun welcome(height: Int): View {
        val room = (height - insetTop - insetBottom) / density
        val stage = if (room >= 780) 440f else (440 - (780 - room)).coerceIn(320f, 440f)
        val chip = across {
            background = box(SURFACE, PILL, LINE)
            setPadding(dp(12), 0, dp(12), 0)
            addView(dot(6, BRAND))
            addView(text("Bank · Card · Invest · Loan", body(12, 16, 5, MUTED)), row(start = dp(8)))
        }
        val title = paragraph(italic("Your money,\none clear picture.", "one"), display32)
        val subtitle = paragraph("Bank accounts, cards, investments and loans, together in one view.", body(16, 24, 4, MUTED))
        val actions = across {
            addView(across {
                background = box(BRAND, PILL)
                setPadding(dp(24), 0, dp(8), 0)
                addView(text("Create account", body(16, 24, 5, Color.WHITE)), row(0, WRAP, 1f))
                addView(disc(40, SURFACE, icon(ARROW_RIGHT, 16, BRAND)))
            }, row(0, dp(56), 1.4f))
            addView(FrameLayout(context).apply {
                background = box(Color.TRANSPARENT, PILL, LINE)
                addView(text("Log in", body16w5), at(WRAP, WRAP, Gravity.CENTER))
                setOnClickListener { shell() }
            }, row(0, dp(56), 1f, start = dp(8)))
        }
        val page = FrameLayout(this).apply {
            addView(across { addView(logo(32)); addView(text("Saldoa", body(24, 32, 5, INK, -0.48f)), row(start = dp(12))) },
                at(WRAP, WRAP, Gravity.TOP, dp(24), insetTop + dp(12)))
            addView(FrameLayout(context).apply {
                background = box(SUNKEN, 24f)
                addView(logo(160), at(WRAP, WRAP, Gravity.CENTER))
                addView(chip, at(WRAP, dp(32), Gravity.BOTTOM, dp(16), bottom = dp(16)))
            }, at(FILL, dp(stage), Gravity.TOP, dp(16), insetTop + dp(68), dp(16)))
            addView(down { addView(title); addView(subtitle, row(top = dp(8))) },
                at(FILL, WRAP, Gravity.TOP, dp(24), insetTop + dp(68) + dp(stage) + dp(32), dp(24)))
            addView(actions, at(FILL, WRAP, Gravity.BOTTOM, dp(16), 0, dp(16), insetBottom + dp(32)))
        }
        val curve = PathInterpolator(.3f, .7f, .3f, 1f)
        val moving = arrayOf(title to 0, subtitle to 100, chip to 500, actions to 200)
        fun pose(ms: Float) {
            for ((view, delay) in moving) {
                val v = curve.getInterpolation(((ms - delay) / 900).coerceIn(0f, 1f))
                view.alpha = v
                view.translationY = 12 * density * (1 - v)
            }
        }
        pose(0f)
        ValueAnimator.ofFloat(0f, 1400f).apply {
            duration = 1400
            interpolator = LinearInterpolator()
            addUpdateListener { pose(it.animatedValue as Float) }
            start()
        }
        return page
    }

    // ───────────────────────────── Shell ─────────────────────────────

    private fun shell() {
        root.removeAllViews()
        val pages = FrameLayout(this)
        val home = home()
        pages.addView(home, FrameLayout.LayoutParams(FILL, FILL))
        var activity: View? = null
        lateinit var tabs: List<Tab>
        fun choose(i: Int) {
            if (i > 1) return
            if (i == 1 && activity == null) {
                activity = activity().also { pages.addView(it, FrameLayout.LayoutParams(FILL, FILL)); markAfterDraw(it, "activity_ready") }
            }
            home.visibility = if (i == 0) View.VISIBLE else View.INVISIBLE
            activity?.visibility = if (i == 1) View.VISIBLE else View.INVISIBLE
            tabs.forEachIndexed { j, tab -> tab.on = (if (j < 2) j else j + 1) == i }
        }
        tabs = listOf(Tab(this, HOME, "Home"), Tab(this, ACTIVITY, "Activity"), Tab(this, WEALTH, "Wealth"), Tab(this, INSIGHTS, "Insights"))
        val companion = down {
            gravity = Gravity.CENTER_HORIZONTAL
            clipChildren = false
            clipToPadding = false
            addView(FrameLayout(context).apply {
                clipChildren = false
                addView(disc(56, SURFACE, disc(48, INK, icon(COMPANION, 24, BG)).apply { elevation = 6 * density }),
                    at(dp(56), dp(56), Gravity.TOP, top = dp(-24)))
            }, row(dp(56), dp(24)))
            addView(text("Companion", body(12, 16, 5, FAINT)), row(top = dp(4)))
        }
        val bar = across {
            gravity = Gravity.TOP
            clipChildren = false
            clipToPadding = false
            setPadding(dp(4), dp(8), dp(4), maxOf(insetBottom, dp(8)))
            addView(tabs[0], row(0, WRAP, 1f))
            addView(tabs[1], row(0, WRAP, 1f))
            addView(companion, row(0, WRAP, 1f))
            addView(tabs[2], row(0, WRAP, 1f))
            addView(tabs[3], row(0, WRAP, 1f))
        }
        tabs[0].setOnClickListener { choose(0) }
        tabs[1].setOnClickListener { choose(1) }
        tabs[0].on = true
        root.addView(down {
            clipChildren = false
            addView(pages, row(FILL, 0, 1f))
            addView(down {
                clipChildren = false
                setBackgroundColor(SURFACE)
                addView(rule(), row(FILL, dp(1)))
                addView(bar, row(FILL, WRAP))
            }, row(FILL, WRAP))
        }, FrameLayout.LayoutParams(FILL, FILL))
        markAfterDraw(root, "home_ready")
    }

    private class Tab(context: Context, code: Int, label: String) : LinearLayout(context) {
        private val mark = context.icon(code, 24, FAINT)
        private val name = context.text(label, body(12, 16, 5, FAINT))
        private val pill = FrameLayout(context).apply { addView(mark, at(WRAP, WRAP, Gravity.CENTER)) }

        init {
            orientation = VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            addView(pill, row(dp(56), dp(32)))
            addView(name, row(top = dp(4)))
        }

        var on = false
            set(value) {
                if (value == field) return
                field = value
                pill.background = if (value) box(BRAND_WASH, PILL) else null
                mark.setTextColor(if (value) BRAND else FAINT)
                name.setTextColor(if (value) BRAND else FAINT)
            }
    }

    // ───────────────────────────── Home ─────────────────────────────

    private val amounts = ArrayList<Pair<TextView, String>>()
    private var hidden = false

    private fun amount(value: String, s: Style) = text(value, s).also { amounts.add(it to value) }

    private fun panel(content: LinearLayout.() -> Unit) = down {
        background = box(SURFACE, 24f, LINE)
        setPadding(dp(21), dp(21), dp(21), dp(21))
        content()
    }

    private fun bigAmount(value: String, symbol: Style, s: Style) = across {
        isBaselineAligned = true
        gravity = Gravity.TOP
        addView(text("₹", symbol), row())
        addView(amount(value, s), row(start = dp(2)))
    }

    private fun sectionHeader(title: String, action: String) =
        between(text(title, body(18, 28, 6, INK, -0.18f)), text(action, body14w5Brand))

    private fun home(): View = ScrollView(this).apply {
        isVerticalScrollBarEnabled = false
        val full = { t: Int -> LinearLayout.LayoutParams(FILL, WRAP).apply { marginStart = dp(16); marginEnd = dp(16); topMargin = dp(t) } }
        addView(down {
            setPadding(0, insetTop, 0, dp(32))
            addView(topBar(), row(FILL, dp(56)))
            addView(text("WEDNESDAY · 9 DECEMBER", num(12, 16, 4, FAINT, 0.72f)), full(8))
            addView(paragraph(italic("Good evening, Aarav.", "Aarav"), display32), full(4))
            addView(attentionBar(), full(24))
            addView(netWorth(), full(16))
            addView(month(), full(16))
            addView(sectionHeader("What stands out", "All insights"), full(16).apply { height = dp(32) })
            insightCards(this)
            addView(sectionHeader("Recent", "See all"), full(8).apply { height = dp(32) })
            addView(down {
                background = box(LINE, 16f)
                setPadding(dp(1), dp(1), dp(1), dp(1))
                addView(recent("SW", "Swiggy", "Food and dining · 8:42 pm", "−₹486", false, 15f, 0f), row(FILL, dp(64)))
                addView(recent("AC", "Salary", "Acme Labs · 1 Dec", "+₹1,20,000", true, 0f, 0f), row(FILL, dp(64), top = dp(1)))
                addView(recent("BB", "BigBasket", "Groceries · 7 Dec", "−₹2,318", false, 0f, 15f), row(FILL, dp(64), top = dp(1)))
            }, full(8))
            addView(companionEntry(), full(16))
        }, FrameLayout.LayoutParams(FILL, WRAP))
    }

    private fun recent(initials: String, title: String, meta: String, value: String, income: Boolean, topRadius: Float, bottomRadius: Float) =
        TxRow(this).apply {
            show(initials, title, meta, value, income)
            background = corners(SURFACE, topRadius, bottomRadius)
            amounts.add(amount to value)
        }

    private fun topBar() = across {
        setPadding(dp(16), 0, dp(16), 0)
        addView(logo(24), row())
        addView(text("Saldoa", body(20, 24, 5, INK, -0.4f)), row(start = dp(8)))
        addView(View(context), row(0, 0, 1f))
        val eye = icon(EYE, 20, MUTED)
        addView(eye, row(dp(44), dp(44)))
        eye.setOnClickListener {
            hidden = !hidden
            for ((view, value) in amounts) view.text = if (hidden) masked(value) else value
            eye.background = if (hidden) box(BRAND_WASH, 22f) else null
            eye.setTextColor(if (hidden) BRAND else MUTED)
        }
        addView(FrameLayout(context).apply {
            addView(icon(BELL, 20, MUTED), at(WRAP, WRAP, Gravity.CENTER))
            addView(disc(12, SURFACE, dot(8, LOSS)),
                at(dp(12), dp(12), Gravity.TOP or Gravity.END, top = dp(6), end = dp(7)))
        }, row(dp(40), dp(40), start = dp(4)))
        addView(disc(40, INK, text("AM", body14w6Bg)), row(dp(40), dp(40), start = dp(8)))
    }

    private fun attentionBar() = across {
        background = box(ATTENTION, 16f)
        setPadding(dp(16), dp(12), dp(16), dp(12))
        addView(disc(28, WARN, text("3", num(13, 16, 6, Color.WHITE))))
        addView(down {
            addView(text("3 things need you", body(14, 20, 6, WARN_TEXT)))
            addView(text("HDFC card due in 4 days · 1 bank sync late", body(12, 16, 4, WARN_TEXT), true))
        }, row(0, WRAP, 1f, start = dp(12)))
        addView(icon(CHEVRON, 20, WARN_TEXT), row(start = dp(12)))
    }

    private fun netWorth() = panel {
        addView(between(text("Net worth", body14Muted), text("Updated 6:02 pm", num12Faint)), row(FILL))
        addView(bigAmount("18,42,300", num(24, 28, 4, FAINT), num(40, 48, 5, INK, -1.2f)), row(top = dp(6)))
        addView(across {
            addView(across {
                background = box(GAIN_WASH, 8f)
                setPadding(dp(8), 0, dp(8), 0)
                addView(icon(TREND_UP, 12, GAIN_TEXT))
                addView(text("+₹62,140 · 3.5%", num(12, 16, 5, GAIN_TEXT)), row(start = dp(4)))
            }, row(WRAP, dp(24)))
            addView(text("since 1 Dec", body(12, 16, 4, FAINT)), row(start = dp(8)))
        }, row(top = dp(6)))
        addView(Sparkline(context), row(FILL, dp(48), top = dp(12)).apply { marginStart = dp(-4); marginEnd = dp(-4) })
        addView(rule(), row(FILL, dp(1), top = dp(16)))
        addView(across {
            gravity = Gravity.BOTTOM
            addView(split("You own", "₹24,08,900"), row(0, WRAP, 1f))
            addView(split("You owe", "₹5,66,600"), row(0, WRAP, 1f, start = dp(12)))
            addView(across { addView(text("Wealth", body14w5Brand)); addView(icon(CHEVRON, 16, BRAND), row(start = dp(2))) }, row(start = dp(12)))
        }, row(FILL, top = dp(14)))
    }

    private fun split(label: String, value: String) = down { addView(text(label, body12)); addView(amount(value, num16), row(top = dp(2))) }

    private fun month() = panel {
        addView(between(text("December so far", body14Muted), text("22 days left", num12Faint)), row(FILL))
        addView(text("Left over", body12), row(top = dp(10)))
        addView(bigAmount("41,550", num(20, 24, 4, FAINT), num(32, 40, 5, INK, -0.96f)))
        addView(across {
            addView(legend(BRAND, "Money in", "₹1,20,000"), row(0, WRAP, 1f))
            addView(legend(FAINT, "Money out", "₹78,450"), row(0, WRAP, 1f, start = dp(12)))
        }, row(FILL, top = dp(14)))
        addView(rule(), row(FILL, dp(1), top = dp(16)))
        addView(between(text("Monthly budget", body(14, 20, 5, INK)), amount("₹78,450 of ₹1,05,000", num(13, 16, 4, MUTED))), row(FILL, top = dp(16)))
        addView(across {
            background = box(SUNKEN, 4f)
            addView(View(context).apply { background = box(WARN, 4f) }, row(0, FILL, .75f))
            addView(View(context), row(0, FILL, .25f))
        }, row(FILL, dp(8), top = dp(8)))
        addView(text("Spending a little fast for the 9th", body12), row(top = dp(6)))
    }

    private fun legend(color: Int, label: String, value: String) = down {
        addView(across { addView(dot(8, color, 2f)); addView(text(label, body12), row(start = dp(6))) })
        addView(amount(value, num16))
    }

    private fun insightCards(parent: LinearLayout) {
        val dots = Array(3) { View(this) }
        fun page(p: Int) = dots.forEachIndexed { i, v ->
            v.background = box(if (i == p) INK else LINE, 3f)
            v.layoutParams = row(dp(if (i == p) 18 else 6), dp(6), start = if (i > 0) dp(6) else 0)
        }
        parent.addView(RecyclerView(this).apply {
            layoutManager = LinearLayoutManager(context, RecyclerView.HORIZONTAL, false)
            clipToPadding = false
            setPadding(dp(16), 0, dp(4), 0)
            overScrollMode = View.OVER_SCROLL_NEVER
            adapter = object : RecyclerView.Adapter<Holder>() {
                override fun getItemCount() = insights.size
                override fun getItemViewType(position: Int) = position
                override fun onBindViewHolder(holder: Holder, position: Int) {}
                override fun onCreateViewHolder(parent: ViewGroup, type: Int) = Holder(card(insights[type]).apply {
                    layoutParams = RecyclerView.LayoutParams(dp(296), dp(176)).apply { marginEnd = dp(12) }
                })
            }
            PagerSnapHelper().attachToRecyclerView(this)
            var shown = 0
            addOnScrollListener(object : RecyclerView.OnScrollListener() {
                override fun onScrolled(view: RecyclerView, dx: Int, dy: Int) {
                    val p = if (!view.canScrollHorizontally(1)) 2 else (view.computeHorizontalScrollOffset().toFloat() / dp(308)).roundToInt().coerceIn(0, 2)
                    if (p != shown) { shown = p; page(p) }
                }
            })
        }, row(FILL, dp(176), top = dp(8)))
        page(0)
        parent.addView(across { gravity = Gravity.CENTER; dots.forEach { addView(it) } }, row(FILL, dp(6), top = dp(4)))
    }

    private fun card(it: Insight) = down {
        background = box(SURFACE, 16f, LINE)
        setPadding(dp(17), dp(17), dp(17), dp(17))
        addView(across { addView(dot(6, it.dot)); addView(text(it.kind, num(11, 16, 4, FAINT, 0.66f)), row(start = dp(6))) })
        addView(text(it.title, body(16, 24, 6, INK)), row(top = dp(8)))
        addView(paragraph(it.body, body14Muted), row(top = dp(8)))
        addView(View(context), row(0, 0, 1f))
        addView(across { addView(text(it.link, body14w5Brand)); addView(icon(CHEVRON, 16, BRAND), row(start = dp(4))) })
    }

    private fun companionEntry() = down {
        background = box(INK, 24f)
        setPadding(dp(16), dp(16), dp(16), dp(16))
        addView(across { addView(disc(28, BRAND, icon(SPARKLE, 14, Color.WHITE))); addView(text("Ask Companion", body14w6Bg), row(start = dp(8))) })
        addView(text("Ask anything about your money…", body(14, 20, 4, 0xFFA8A59B.toInt())).apply {
            background = box(0x14FFFFFF, PILL, 0x24FFFFFF)
            setPadding(dp(17), 0, dp(17), 0)
            height = dp(44)
        }, row(FILL, dp(44), top = dp(12)))
        addView(across {
            val pill = { s: String -> text(s, body(13, 16, 4, BG)).apply { background = box(0x1AFFFFFF, PILL); setPadding(dp(12), 0, dp(12), 0); height = dp(32) } }
            addView(pill("Why is eating out up this month?"), row(WRAP, dp(32)))
            val last = pill("What's due this week?")
            last.measure(0, 0)
            addView(last, row(last.measuredWidth, dp(32), start = dp(8)))
        }, row(FILL, dp(32), top = dp(10)))
    }

    private class Sparkline(context: Context) : View(context) {
        private val line = Path()
        private val fill = Path()
        private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = GAIN; style = Paint.Style.STROKE; strokeWidth = 2 * density; strokeJoin = Paint.Join.ROUND }
        private val shade = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun onSizeChanged(w: Int, h: Int, ow: Int, oh: Int) {
            line.reset()
            for (i in sparkX.indices) {
                val x = sparkX[i] / 358f * w
                val y = sparkY[i] / 48f * h
                if (i == 0) line.moveTo(x, y) else line.lineTo(x, y)
            }
            fill.set(line); fill.lineTo(w.toFloat(), h.toFloat()); fill.lineTo(0f, h.toFloat()); fill.close()
            shade.shader = LinearGradient(0f, 0f, 0f, h.toFloat(), 0x292F8F3A, 0x002F8F3A, Shader.TileMode.CLAMP)
        }
        override fun onDraw(canvas: Canvas) { canvas.drawPath(fill, shade); canvas.drawPath(line, stroke) }
    }

    // ───────────────────────────── Activity ─────────────────────────────

    private class Holder(view: View) : RecyclerView.ViewHolder(view)

    /** 64 tall: initials, a title over a line of detail, an amount. */
    private class TxRow(context: Context) : LinearLayout(context) {
        private val initials = context.text("", body(14, 20, 6, MUTED))
        private val title = context.text("", body16w5, true)
        private val meta = context.text("", body14Muted, true)
        val amount = context.text("", num16w5)

        init {
            gravity = Gravity.CENTER_VERTICAL
            isBaselineAligned = false
            setPadding(dp(16), dp(8), dp(16), dp(8))
            addView(FrameLayout(context).apply { background = box(SUNKEN, 12f); addView(initials, at(WRAP, WRAP, Gravity.CENTER)) }, row(dp(40), dp(40)))
            addView(context.down { addView(title); addView(meta) }, row(0, WRAP, 1f, start = dp(12)))
            addView(amount, row(start = dp(12)))
        }

        fun show(mark: String, name: String, detail: String, value: String, income: Boolean) {
            initials.text = mark
            title.text = name
            meta.text = detail
            amount.text = value
            amount.setTextColor(if (income) GAIN_TEXT else INK)
        }
    }

    /** A row of a card, full width: the page, the card's edge with its outer corners, the row's fill with the inner ones. */
    private class CardRow(context: Context) : FrameLayout(context) {
        val row = TxRow(context)
        private val edge = Edge()

        init {
            background = edge
            addView(row, at(FILL, dp(64), Gravity.TOP, dp(17), dp(1), dp(17)))
        }

        fun look(review: Boolean, first: Boolean, last: Boolean) {
            edge.set(if (review) REVIEW_LINE else LINE, if (review) REVIEW_FILL else SURFACE, first, last)
        }

        private class Edge : Drawable() {
            private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            private val path = Path()
            private var line = LINE
            private var fill = SURFACE
            private var first = false
            private var last = false
            fun set(l: Int, f: Int, a: Boolean, b: Boolean) {
                if (l == line && f == fill && a == first && b == last) return
                line = l; fill = f; first = a; last = b; invalidateSelf()
            }
            private fun part(c: Canvas, color: Int, x: Float, y: Float, r: Float, b: Float, radius: Float) {
                paint.color = color
                if (!first && !last) { c.drawRect(x, y, r, b, paint); return }
                val t = if (first) radius else 0f
                val u = if (last) radius else 0f
                path.reset()
                path.addRoundRect(x, y, r, b, floatArrayOf(t, t, t, t, u, u, u, u), Path.Direction.CW)
                c.drawPath(path, paint)
            }
            override fun draw(canvas: Canvas) {
                val b: Rect = bounds
                val one = dp(1).toFloat()
                val side = dp(16).toFloat()
                canvas.drawColor(BG)
                part(canvas, line, side, 0f, b.width() - side, b.height().toFloat(), 16 * density)
                part(canvas, fill, side + one, one, b.width() - side - one, b.height() - if (last) one else 0f, 15 * density)
            }
            override fun setAlpha(alpha: Int) {}
            override fun setColorFilter(filter: android.graphics.ColorFilter?) {}
            @Deprecated("") override fun getOpacity() = android.graphics.PixelFormat.OPAQUE
        }
    }

    private class Heading(context: Context) : LinearLayout(context) {
        private val label = context.text("", body14w6)
        private val total = context.text("", num12Faint)
        init {
            setBackgroundColor(BG)
            setPadding(dp(20), dp(24), dp(20), dp(8))
            addView(label, row())
            addView(View(context), row(0, 0, 1f))
            addView(total, row())
        }
        fun show(name: String, value: String, review: Boolean) { label.text = name; label.setTextColor(if (review) WARN_TEXT else INK); total.text = value }
    }

    private fun summary(): View = FrameLayout(this).apply {
        setBackgroundColor(BG)
        val cell = { label: String, value: String, color: Int -> down { addView(text(label, body12)); addView(text(value, num(14, 20, 5, color)), row(top = dp(2))) } }
        addView(across {
            background = box(SUNKEN, 16f)
            setPadding(dp(16), 0, dp(16), 0)
            addView(cell("December", "142 payments", INK), row())
            addView(View(context), row(0, 0, 1f))
            addView(cell("In", "₹1,20,000", GAIN_TEXT), row())
            addView(View(context), row(0, 0, 1f))
            addView(cell("Out", "₹78,450", INK), row())
        }, at(FILL, FILL, Gravity.TOP, dp(16), 0, dp(16)))
    }

    private inner class Rows(var items: Items) : RecyclerView.Adapter<Holder>() {
        override fun getItemCount() = items.length + 2
        override fun getItemViewType(position: Int) = when {
            position == 0 -> 9
            position > items.length -> 10
            else -> when (val k = items.kind[position - 1] and 7) { DAY_HEADER -> REVIEW_HEADER; REVIEW_ROW -> ROW; else -> k }
        }
        override fun onCreateViewHolder(parent: ViewGroup, type: Int): Holder {
            val view: View = when (type) {
                SUMMARY -> summary()
                REVIEW_HEADER -> Heading(parent.context)
                ROW -> CardRow(parent.context)
                else -> View(parent.context).apply { setBackgroundColor(BG) }
            }
            view.layoutParams = RecyclerView.LayoutParams(FILL, dp(when (type) { SUMMARY -> 62; REVIEW_HEADER -> 52; ROW -> 65; 9 -> 16; else -> 32 }))
            return Holder(view)
        }
        override fun onBindViewHolder(holder: Holder, position: Int) {
            if (position == 0 || position > items.length) return
            val k = items.kind[position - 1]
            when (val view = holder.itemView) {
                is Heading -> {
                    val review = k and 7 == REVIEW_HEADER
                    view.show(if (review) "To review" else dayLabel(items.ref[position - 1]), items.label[position - 1]!!, review)
                }
                is CardRow -> {
                    val t = transactions[items.ref[position - 1]]
                    val last = k and LAST != 0
                    view.row.show(t.initials, t.merchant, t.meta, t.amount, t.income)
                    view.look(k and 7 == REVIEW_ROW, k and FIRST != 0, last)
                    val h = dp(if (last) 66 else 65)
                    if (view.layoutParams.height != h) { view.layoutParams.height = h; view.requestLayout() }
                }
            }
        }
    }

    private fun activity(): View {
        var filter = 0
        var query = ""
        val rows = Rows(Items.build(0, ""))
        val manager = LinearLayoutManager(this)
        val list = RecyclerView(this).apply {
            // The list's own background is the magenta sentinel: any of it on screen is a part not drawn yet.
            setBackgroundColor(SENTINEL)
            layoutManager = manager
            itemAnimator = null
            setHasFixedSize(true)
            adapter = rows
        }
        val chips = Array(4) { text(filterLabels[it], body(12, 16, 5, MUTED)) }
        val mark = dot(6, BRAND)
        val holders = Array(4) { i ->
            across {
                setPadding(dp(13), 0, dp(13), 0)
                if (i == 3) addView(mark, row(dp(6), dp(6)).apply { marginEnd = dp(8) })
                addView(chips[i], row())
            }
        }
        fun paint() = holders.forEachIndexed { i, h ->
            val on = i == filter
            h.background = box(if (on) INK else SURFACE, PILL, if (on) INK else LINE)
            chips[i].setTextColor(if (on) BG else MUTED)
            if (i == 3) mark.visibility = if (on) View.GONE else View.VISIBLE
        }
        fun update() {
            rows.items = Items.build(filter, query)
            rows.notifyDataSetChanged()
            manager.scrollToPositionWithOffset(0, 0)
        }
        paint()
        holders.forEachIndexed { i, h -> h.setOnClickListener { filter = i; paint(); update() } }
        val search = EditText(this).apply {
            style(body(14, 20, 4, INK))
            hint = "Search merchants, notes or amounts"
            setHintTextColor(FAINT)
            background = null
            isSingleLine = true
            setPadding(0, 0, 0, 0)
            addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
                override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
                override fun afterTextChanged(s: Editable) { query = s.toString(); update() }
            })
        }
        return down {
            setPadding(0, insetTop, 0, 0)
            addView(across {
                addView(paragraph("Activity", display32), row(0, WRAP, 1f))
                addView(disc(40, SURFACE, icon(SETTINGS, 20, INK), LINE))
                addView(disc(40, SURFACE, icon(EXPORT, 20, INK), LINE), row(dp(40), dp(40), start = dp(8)))
                addView(disc(40, INK, icon(PLUS, 20, BG)), row(dp(40), dp(40), start = dp(8)))
            }, LinearLayout.LayoutParams(FILL, WRAP).apply { setMargins(dp(16), dp(8), dp(16), 0) })
            addView(across {
                background = box(SURFACE, PILL, LINE)
                setPadding(dp(17), 0, dp(17), 0)
                addView(icon(SEARCH, 20, FAINT))
                addView(search, row(0, FILL, 1f, start = dp(12)))
            }, LinearLayout.LayoutParams(FILL, dp(48)).apply { setMargins(dp(16), dp(16), dp(16), 0) })
            addView(across { holders.forEachIndexed { i, h -> addView(h, row(WRAP, dp(32), start = if (i > 0) dp(8) else 0)) } },
                LinearLayout.LayoutParams(FILL, dp(32)).apply { setMargins(dp(16), dp(12), dp(16), 0) })
            addView(list, row(FILL, 0, 1f))
        }
    }
}
