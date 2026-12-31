// The data of SPEC2.md, made the same way in every app.
package bench.saldoa

import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import android.view.ViewTreeObserver

private val merchants = arrayOf("Swiggy", "Zomato", "BigBasket", "Amazon", "Flipkart", "Uber", "Ola", "IRCTC", "Airtel", "Jio",
    "BESCOM", "Netflix", "Spotify", "Apollo", "Decathlon", "Croma", "Blinkit", "Zepto", "MakeMyTrip", "PVR")
private val categories = arrayOf("Food and dining", "Groceries", "Shopping", "Transport", "Bills", "Health", "Entertainment", "Transfers")
private val months = arrayOf("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
const val COUNT = 10000

/** Indian grouping: the last 3 digits, then pairs. */
fun inr(value: Int): String {
    val s = value.toString()
    if (s.length <= 3) return "₹$s"
    val head = s.length - 3
    return buildString {
        append('₹')
        var i = if (head % 2 == 0) 2 else 1
        append(s, 0, i)
        while (i < head) { append(',').append(s, i, i + 2); i += 2 }
        append(',').append(s, head, s.length)
    }
}

fun signed(value: Int): String = (if (value < 0) "−" else "+") + inr(kotlin.math.abs(value))

class Tx(i: Int) {
    val income = i % 9 == 4
    val review = i % 13 == 6
    val merchant = if (income) "Salary credit" else merchants[(i * 7) % 20]
    private val category = if (income) "Income" else categories[(i * 5) % 8]
    val value = if (income) 20000 + (i * 7919) % 60000 else -(40 + (i * 7919) % 4960)
    val initials = merchant.substring(0, 2).uppercase()
    val meta: String
    val amount = signed(value)
    val search = merchant.lowercase() + "\n" + category.lowercase()

    init {
        val time = "${1 + (i * 5) % 12}:${((i * 17) % 60).toString().padStart(2, '0')} ${if (i % 2 == 0) "pm" else "am"}"
        meta = (if (review) "Needs a category" else category) + " · " + time
    }
}

val transactions: Array<Tx> by lazy(LazyThreadSafetyMode.NONE) { Array(COUNT) { Tx(it) } }

fun dayLabel(g: Int): String = when (g) {
    0 -> "Today"
    1 -> "Yesterday"
    else -> "${28 - g % 28} ${months[11 - (g / 28) % 12]}"
}

val filterLabels = arrayOf("All", "Money out", "Money in", "To review · 769")

private fun passes(t: Tx, filter: Int) = when (filter) { 1 -> !t.income; 2 -> t.income; 3 -> t.review; else -> true }

const val SUMMARY = 0
const val REVIEW_HEADER = 1
const val DAY_HEADER = 2
const val ROW = 3
const val REVIEW_ROW = 4
const val FIRST = 8
const val LAST = 16

/** Activity's list as flat arrays: what each item is, and its transaction or group. */
class Items private constructor(val kind: IntArray, val ref: IntArray, val label: Array<String?>, val length: Int) {
    companion object {
        fun build(filter: Int, query: String): Items {
            val q = query.trim().lowercase()
            val kind = IntArray(COUNT * 2 + 8); val ref = IntArray(COUNT * 2 + 8); val label = arrayOfNulls<String>(COUNT * 2 + 8)
            var n = 0
            fun add(k: Int, r: Int, l: String?) { kind[n] = k; ref[n] = r; label[n] = l; n++ }
            fun card(ids: IntArray, count: Int, k: Int) {
                for (j in 0 until count) add(k or (if (j == 0) FIRST else 0) or (if (j == count - 1) LAST else 0), ids[j], null)
            }
            if (filter == 0 && q.isEmpty()) {
                add(SUMMARY, 0, null); add(REVIEW_HEADER, 0, "2"); card(intArrayOf(6, 19), 2, REVIEW_ROW)
            }
            val ids = IntArray(6)
            var g = 0
            while (g * 6 < COUNT) {
                var c = 0; var total = 0
                for (i in g * 6 until minOf(g * 6 + 6, COUNT)) {
                    val t = transactions[i]
                    if (!passes(t, filter) || (q.isNotEmpty() && !t.search.contains(q))) continue
                    ids[c++] = i; total += t.value
                }
                if (c > 0) { add(DAY_HEADER, g, signed(total)); card(ids, c, ROW) }
                g++
            }
            return Items(kind, ref, label, n)
        }
    }
}

fun masked(value: String) = value.replace(Regex("\\d"), "•")

class Insight(val dot: Int, val kind: String, val title: String, val body: String, val link: String)

val insights = arrayOf(
    Insight(0xFFC5392B.toInt(), "SPENDING", "Eating out is up 32% this month", "₹14,820 so far against ₹11,230 by this date in November.", "Ask Companion why"),
    Insight(0xFF2F8F3A.toInt(), "SAVING", "Best savings rate in 6 months", "You kept 34.6% of income in November, up from a 26% average.", "See the figures"),
    Insight(0xFF8D897D.toInt(), "BILLS", "₹6,420 due this week", "HDFC card, BESCOM and Airtel are due before Sunday.", "See what's due"),
)

val sparkX = intArrayOf(0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330, 358)
val sparkY = intArrayOf(40, 37, 38, 32, 33, 28, 30, 24, 25, 18, 16, 12, 8)

/** Logs a marker once, right after the frame that holds the content has been drawn. */
fun markAfterDraw(view: View, name: String) {
    view.viewTreeObserver.addOnPreDrawListener(object : ViewTreeObserver.OnPreDrawListener {
        override fun onPreDraw(): Boolean {
            view.viewTreeObserver.removeOnPreDrawListener(this)
            Handler(Looper.getMainLooper()).postAtFrontOfQueue { Log.i("bench", "SALDOABENCH $name") }
            return true
        }
    })
}
