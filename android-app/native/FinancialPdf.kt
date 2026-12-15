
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

    fun create(month: String, rows: List<List<Any?>>): ByteArray {
        require(month.matches(Regex("[0-9]{4}-(0[1-9]|1[0-2])")))
        require(rows.size >= 3 && rows.all { it.size == 8 })
        require(value(rows[rows.lastIndex - 1], 0) == "إجمالي الدخل" && value(rows.last(), 0) == "إجمالي الصرف")
        val movements = rows.drop(1).dropLast(2)
        val income = number(rows[rows.lastIndex - 1], 6)
        val expense = number(rows.last(), 6)
        val net = income - expense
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
        val pages = mutableListOf<MutableList<RenderRow>>(mutableListOf())
        var y = FIRST_Y + HEADER_H
        for (row in rendered) {
            if (y + row.height > TABLE_BOTTOM && pages.last().isNotEmpty()) {
                pages.add(mutableListOf())
                y = CONT_Y + HEADER_H
            }
            require(y + row.height <= TABLE_BOTTOM)
            pages.last().add(row)
            y += row.height
        }
        val title = "${months[month.substring(5).toInt() - 1]} ${month.substring(0, 4)}"
        val doc = PdfDocument()
        try {
            var rowIndex = 0
            for ((pageIndex, pageRows) in pages.withIndex()) {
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
                var tableY = if (pageIndex == 0) FIRST_Y else CONT_Y
                box(canvas, LEFT, tableY, TABLE_W.toFloat(), HEADER_H, green)
                var x = RIGHT
                for (c in columns) {
                    x -= c.width
                    val label = text(c.label, c.width - 12, 10f, white, true, center = true)
                    draw(canvas, label, x + 6, tableY + (HEADER_H - label.height) / 2)
                }
                tableY += HEADER_H
                for (row in pageRows) {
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
