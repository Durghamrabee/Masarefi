
package com.durghamrabee.masarefi

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.text.Layout
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import android.text.TextUtils
import java.io.ByteArrayOutputStream
import java.util.Locale
import kotlin.math.max

/** A4 financial statement. All geometry is in PDF points. */
object FinancialPdf {
    private const val PAGE_W = 595
    private const val PAGE_H = 842
    private const val LEFT = 32f
    private const val RIGHT = 563f
    private const val TABLE_W = 531
    private const val FIRST_Y = 184f
    private const val CONT_Y = 104f
    private const val TABLE_BOTTOM = 780f
    private const val HEADER_H = 30f
    private val ink = Color.rgb(27, 46, 43)
    private val green = Color.rgb(8, 71, 59)
    private val muted = Color.rgb(91, 107, 105)
    private val rule = Color.rgb(219, 228, 225)
    private val pale = Color.rgb(246, 249, 248)
    private val red = Color.rgb(157, 49, 46)
    private val white = Color.WHITE
    private val months = listOf("كانون الثاني", "شباط", "آذار", "نيسان", "أيار", "حزيران", "تموز", "آب", "أيلول", "تشرين الأول", "تشرين الثاني", "كانون الأول")

    private data class Column(val label: String, val width: Int, val numeric: Boolean = false, val date: Boolean = false)
    private data class RenderRow(val cells: List<StaticLayout>, val height: Float)
    private data class CategoryRow(val name: String, val amount: Long, val total: Boolean = false)
    private data class StatementPage(
        val ledger: MutableList<RenderRow> = mutableListOf(),
        val categories: MutableList<CategoryRow> = mutableListOf(),
        var endY: Float = CONT_Y + HEADER_H,
        var categoryY: Float = 0f,
        val ledgerPage: Boolean = true
    )
    private const val CATEGORY_TITLE_H = 27f
    private const val CATEGORY_HEADER_H = 27f
    private const val CATEGORY_ROW_H = 30f
    private const val CATEGORY_GAP = 12f
    private fun text(value: String, width: Int, size: Float, color: Int = ink, bold: Boolean = false,
                     ltr: Boolean = false, center: Boolean = false, maxLines: Int = 6): StaticLayout {
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            this.color = color
            textSize = size
            typeface = Typeface.create("sans-serif", if (bold) Typeface.BOLD else Typeface.NORMAL)
        }
        return StaticLayout.Builder.obtain(value, 0, value.length, paint, max(1, width))
            .setTextDirection(if (ltr) TextDirectionHeuristics.LTR else TextDirectionHeuristics.RTL)
            .setAlignment(if (center) Layout.Alignment.ALIGN_CENTER else if (ltr) Layout.Alignment.ALIGN_OPPOSITE else Layout.Alignment.ALIGN_NORMAL)
            .setIncludePad(true)
            .setLineSpacing(1f, 1.05f)
            .setMaxLines(maxLines)
            .setEllipsize(TextUtils.TruncateAt.END)
            .build()
    }
    private fun draw(canvas: Canvas, layout: StaticLayout, x: Float, y: Float) {
        canvas.save()
        canvas.translate(x, y)
        layout.draw(canvas)
        canvas.restore()
    }
    private fun box(canvas: Canvas, x: Float, y: Float, w: Float, h: Float, color: Int, radius: Float = 0f) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        if (radius > 0) canvas.drawRoundRect(RectF(x, y, x + w, y + h), radius, radius, paint)
        else canvas.drawRect(x, y, x + w, y + h, paint)
    }
    private fun line(canvas: Canvas, x1: Float, y1: Float, x2: Float, y2: Float) {
        canvas.drawLine(x1, y1, x2, y2, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = rule; strokeWidth = 0.55f })
    }
    private fun money(n: Long): String = String.format(Locale.US, "%,d", n)
    private fun value(row: List<Any?>, index: Int): String = row.getOrNull(index)?.toString()?.trim().orEmpty()
    private fun number(row: List<Any?>, index: Int): Long = (row.getOrNull(index) as? Number)?.toLong() ?: 0L

    private fun drawCategorySummary(canvas: Canvas, start: Float, rows: List<CategoryRow>, total: Long) {
        draw(canvas, text("ملخص المصروفات حسب التصنيف", TABLE_W, 12f, green, true), LEFT, start)
        var y = start + CATEGORY_TITLE_H
        val widths = listOf(245, 156, 130)
        val labels = listOf("التصنيف", "المبلغ بالدينار", "نسبة الصرف")
        box(canvas, LEFT, y, TABLE_W.toFloat(), CATEGORY_HEADER_H, green)
        var x = RIGHT
        for (i in widths.indices) {
            x -= widths[i]
            val heading = text(labels[i], widths[i] - 14, 10f, white, true, center = true)
            draw(canvas, heading, x + 7, y + (CATEGORY_HEADER_H - heading.height) / 2)
        }
        y += CATEGORY_HEADER_H
        for ((index, row) in rows.withIndex()) {
            val fraction = if (total > 0) row.amount.toDouble() / total.toDouble() else 0.0
            val percentage = if (total == 0L) "—" else String.format(Locale.US, "%.1f%%", fraction * 100)
            val background = if (row.total) Color.rgb(225, 238, 233) else if (index % 2 == 0) pale else white
            box(canvas, LEFT, y, TABLE_W.toFloat(), CATEGORY_ROW_H, background)
            x = RIGHT - widths[0]
            val category = text(row.name, widths[0] - 14, 10f, ink, row.total, maxLines = 1)
            draw(canvas, category, x + 7, y + (CATEGORY_ROW_H - category.height) / 2)
            x -= widths[1]
            val amount = text(money(row.amount), widths[1] - 14, 10f, ink, true, ltr = true, center = true)
            draw(canvas, amount, x + 7, y + (CATEGORY_ROW_H - amount.height) / 2)
            x -= widths[2]
            val percent = text(percentage, widths[2] - 14, 10f, green, row.total, ltr = true, center = true)
            draw(canvas, percent, x + 7, y + 3f)
            if (!row.total && total > 0L) {
                val track = widths[2] - 28f
                box(canvas, x + 14, y + 21f, track, 3f, rule, 1.5f)
                box(canvas, x + 14 + track * (1f - fraction.toFloat()), y + 21f, track * fraction.toFloat(), 3f, green, 1.5f)
            }
            line(canvas, LEFT, y + CATEGORY_ROW_H, RIGHT, y + CATEGORY_ROW_H)
            y += CATEGORY_ROW_H
        }
    }

    fun create(month: String, rows: List<List<Any?>>): ByteArray {
        require(month.matches(Regex("[0-9]{4}-(0[1-9]|1[0-2])")))
        require(rows.size >= 3 && rows.all { it.size == 8 })
        require(value(rows[rows.lastIndex - 1], 0) == "إجمالي الدخل" && value(rows.last(), 0) == "إجمالي الصرف")
        val movements = rows.drop(1).dropLast(2)
        val income = number(rows[rows.lastIndex - 1], 6)
        val expense = number(rows.last(), 6)
        val net = income - expense
        // Match the ledger's spending definition: normal expenses and transfer
        // commissions only. Opening balances, adjustments and income are excluded.
        val byCategory = linkedMapOf<String, Long>()
        for (row in movements) {
            val type = value(row, 5)
            val amount = when (type) {
                "صرف" -> number(row, 6)
                "تحويل" -> number(row, 7)
                else -> 0L
            }
            require(amount >= 0L)
            if (amount == 0L) continue
            val category = if (type == "تحويل") "عمولات التحويل" else value(row, 2).ifBlank { "غير مصنف" }
            byCategory[category] = (byCategory[category] ?: 0L) + amount
        }
        require(byCategory.values.sum() == expense) { "Category summary does not match total spending" }
        val categoryRows = byCategory.entries.sortedWith(compareByDescending<Map.Entry<String, Long>> { it.value }.thenBy { it.key })
            .map { CategoryRow(it.key, it.value) } + CategoryRow("الإجمالي", expense, total = true)
        val hasFees = movements.any { number(it, 7) != 0L }
        val columns = if (hasFees) listOf(
            Column("التاريخ", 68, date = true), Column("الوصف", 116), Column("التصنيف", 70),
            Column("المحفظة", 90), Column("النوع", 58), Column("المبلغ", 75, numeric = true),
            Column("العمولة", 54, numeric = true)
        ) else listOf(
            Column("التاريخ", 68, date = true), Column("الوصف", 151), Column("التصنيف", 76),
            Column("المحفظة", 100), Column("النوع", 61), Column("المبلغ", 75, numeric = true)
        )
        require(columns.sumOf { it.width } == TABLE_W)

        // Build layouts before starting pages; heights follow the tallest wrapped cell.
        val rendered = movements.map { row ->
            val type = value(row, 5)
            val source = value(row, 3)
            val destination = value(row, 4)
            val account = if (destination.isBlank()) source else "$source\nإلى: $destination"
            val values = mutableListOf(value(row, 0), value(row, 1), value(row, 2), account, type, money(number(row, 6)))
            if (hasFees) values.add(if (number(row, 7) == 0L) "—" else money(number(row, 7)))
            val cells = columns.mapIndexed { i, c ->
                val color = if (i == 5) when (type) { "إيداع" -> green; "صرف" -> red; else -> ink } else if (i == 0) muted else ink
                text(values[i].ifBlank { "—" }, c.width - 12, if (c.date) 9f else 10f, color,
                    bold = c.numeric, ltr = c.date || c.numeric, center = c.date)
            }
            RenderRow(cells, max(30f, cells.maxOf { it.height }.toFloat() + 14f))
        }
        // Prepaginate so every footer can display the total number of pages.
        val pages = mutableListOf(StatementPage(endY = FIRST_Y + HEADER_H))
        for (row in rendered) {
            var current = pages.last()
            if (current.endY + row.height > TABLE_BOTTOM && current.ledger.isNotEmpty()) {
                current = StatementPage()
                pages.add(current)
            }
            require(current.endY + row.height <= TABLE_BOTTOM)
            current.ledger.add(row)
            current.endY += row.height
        }
        // Append the summary after the ledger, using remaining space when practical.
        // Each continuation page repeats the category heading and column labels.
        if (movements.isEmpty()) pages.last().endY += 48f
        var nextCategory = 0
        while (nextCategory < categoryRows.size) {
            var current = pages.last()
            val start = current.endY + CATEGORY_GAP
            val space = TABLE_BOTTOM - start - CATEGORY_TITLE_H - CATEGORY_HEADER_H
            val capacity = (space / CATEGORY_ROW_H).toInt()
            // Do not orphan a heading or show just the final total on a new page
            // when a data row can be moved along with it.
            val minimum = if (categoryRows.size - nextCategory > 1) 2 else 1
            if (capacity < minimum) {
                current = StatementPage(endY = 92f, ledgerPage = false)
                pages.add(current)
            }
            current.categoryY = current.endY + CATEGORY_GAP
            val maxRows = ((TABLE_BOTTOM - current.categoryY - CATEGORY_TITLE_H - CATEGORY_HEADER_H) / CATEGORY_ROW_H).toInt()
            var take = minOf(maxRows, categoryRows.size - nextCategory)
            if (categoryRows.size - nextCategory - take == 1 && take > 1) take--
            require(take > 0)
            current.categories.addAll(categoryRows.subList(nextCategory, nextCategory + take))
            nextCategory += take
            current.endY = current.categoryY + CATEGORY_TITLE_H + CATEGORY_HEADER_H + take * CATEGORY_ROW_H
        }
        val title = "${months[month.substring(5).toInt() - 1]} ${month.substring(0, 4)}"
        val doc = PdfDocument()
        try {
            var rowIndex = 0
            for ((pageIndex, statement) in pages.withIndex()) {
                val page = doc.startPage(PdfDocument.PageInfo.Builder(PAGE_W, PAGE_H, pageIndex + 1).create())
                val canvas = page.canvas
                canvas.drawColor(white)
                box(canvas, 0f, 0f, PAGE_W.toFloat(), 8f, green)
                draw(canvas, text("مصاريفي", 260, 22f, green, true), RIGHT - 260f, 24f)
                draw(canvas, text("التقرير المالي الشهري", 260, 13f, ink, true), RIGHT - 260f, 55f)
                draw(canvas, text(title, 245, 12f, muted, true), LEFT, 30f)
                draw(canvas, text("الدينار العراقي  |  ${movements.size} حركة", 245, 10f, muted), LEFT, 51f)
                line(canvas, LEFT, 81f, RIGHT, 81f)

                if (pageIndex == 0) {
                    val cardW = (TABLE_W - 20f) / 3f
                    val metrics = listOf(Triple("إجمالي الدخل", income, green), Triple("إجمالي الصرف", expense, red), Triple("صافي الشهر", net, if (net < 0) red else green))
                    for ((i, metric) in metrics.withIndex()) {
                        val x = RIGHT - (i + 1) * cardW - i * 10f
                        box(canvas, x, 96f, cardW, 62f, pale, 7f)
                        box(canvas, x + cardW - 4f, 102f, 3f, 50f, metric.third, 1.5f)
                        draw(canvas, text(metric.first, (cardW - 24).toInt(), 10.5f, muted), x + 10f, 104f)
                        draw(canvas, text(money(metric.second), (cardW - 24).toInt(), 17f, metric.third, true, ltr = true, maxLines = 2), x + 10f, 122f)
                    }
                    draw(canvas, text("الحركات المسجلة", 250, 12f, green, true), RIGHT - 250f, 164f)
                }
                if (statement.ledgerPage) {
                var tableY = if (pageIndex == 0) FIRST_Y else CONT_Y
                box(canvas, LEFT, tableY, TABLE_W.toFloat(), HEADER_H, green)
                var x = RIGHT
                for (c in columns) {
                    x -= c.width
                    val label = text(c.label, c.width - 12, 10f, white, true, center = true)
                    draw(canvas, label, x + 6, tableY + (HEADER_H - label.height) / 2)
                }
                tableY += HEADER_H
                for (row in statement.ledger) {
                    box(canvas, LEFT, tableY, TABLE_W.toFloat(), row.height, if (rowIndex % 2 == 0) white else pale)
                    x = RIGHT
                    for ((i, c) in columns.withIndex()) {
                        x -= c.width
                        val cell = row.cells[i]
                        draw(canvas, cell, x + 6, tableY + (row.height - cell.height) / 2)
                        if (i != columns.lastIndex) line(canvas, x, tableY, x, tableY + row.height)
                    }
                    line(canvas, LEFT, tableY + row.height, RIGHT, tableY + row.height)
                    tableY += row.height
                    rowIndex++
                }
                if (movements.isEmpty()) {
                    draw(canvas, text("لا توجد حركات مسجلة في هذا الشهر", TABLE_W - 20, 12f, muted, center = true), LEFT + 10, tableY + 20)
                }
                }
                if (statement.categories.isNotEmpty()) {
                    drawCategorySummary(canvas, statement.categoryY, statement.categories, expense)
                }
                line(canvas, LEFT, 796f, RIGHT, 796f)
                draw(canvas, text("صفحة ${pageIndex + 1} من ${pages.size}", 160, 9f, muted, center = true), (PAGE_W - 160) / 2f, 806f)
                draw(canvas, text("مصاريفي", 90, 9f, green, true), RIGHT - 90f, 806f)
                draw(canvas, text(month, 100, 9f, muted, ltr = true, center = true), LEFT, 806f)
                doc.finishPage(page)
            }
            val out = ByteArrayOutputStream()
            doc.writeTo(out)
            return out.toByteArray()
        } finally { doc.close() }
    }
}
