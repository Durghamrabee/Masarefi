
package com.durghamrabee.masarefi

import android.graphics.Color
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import java.io.ByteArrayOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

object ReportWriter {
    private fun xml(value: String): String = value.filter { it >= ' ' || it == '\n' || it == '\t' || it == '\r' }
        .replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    fun xlsx(rows: List<List<Any?>>): ByteArray {
        val out = ByteArrayOutputStream()
        ZipOutputStream(out).use { zip ->
            fun file(name: String, text: String) {
                zip.putNextEntry(ZipEntry(name)); zip.write(text.toByteArray(Charsets.UTF_8)); zip.closeEntry()
            }
            file("[Content_Types].xml", """<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>""")
            file("_rels/.rels", """<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>""")
            file("xl/workbook.xml", """<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="مصاريفي" sheetId="1" r:id="rId1"/></sheets></workbook>""")
            file("xl/_rels/workbook.xml.rels", """<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/></Relationships>""")
            val sheet = StringBuilder("""<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetViews><sheetView workbookViewId="0" rightToLeft="1"/></sheetViews><cols><col min="1" max="1" width="15" customWidth="1"/><col min="2" max="3" width="32" customWidth="1"/><col min="4" max="8" width="18" customWidth="1"/></cols><sheetData>""")
            rows.forEachIndexed { index, row ->
                val n = index + 1
                sheet.append("<row r=\"$n\">")
                row.forEachIndexed { i, cell ->
                    val address = "${('A'.code+i).toChar()}$n"
                    if (cell is Number) sheet.append("<c r=\"$address\"><v>${cell.toLong()}</v></c>")
                    else sheet.append("<c r=\"$address\" t=\"inlineStr\"><is><t xml:space=\"preserve\">${xml(cell?.toString() ?: "")}</t></is></c>")
                }
                sheet.append("</row>")
            }
            sheet.append("</sheetData></worksheet>")
            file("xl/worksheets/sheet1.xml", sheet.toString())
        }
        return out.toByteArray()
    }
    fun pdf(month: String, rows: List<List<Any?>>): ByteArray {
        val doc = PdfDocument()
        val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK; textSize = 12f; typeface = Typeface.create("sans-serif", Typeface.NORMAL) }
        val body = rows.drop(1).map { row ->
            val values = row.map { it?.toString() ?: "" }
            values.filter { it.isNotEmpty() }.joinToString("  |  ")
        }
        var index = 0
        var pageNumber = 1
        try {
            do {
                val page = doc.startPage(PdfDocument.PageInfo.Builder(595, 842, pageNumber++).create())
                val canvas = page.canvas
                paint.textSize = 19f
                canvas.drawText("مصاريفي  -  $month", 32f, 40f, paint)
                paint.textSize = 12f
                var y = 60f
                while (index < body.size) {
                    val line = body[index].take(1500)
                    @Suppress("DEPRECATION")
                    val layout = StaticLayout(line, paint, 531, Layout.Alignment.ALIGN_OPPOSITE, 1.15f, 0f, false)
                    if (y + layout.height + 10 > 812 && y > 60) break
                    canvas.save(); canvas.translate(32f, y); layout.draw(canvas); canvas.restore()
                    y += layout.height + 12
                    index++
                }
                doc.finishPage(page)
            } while (index < body.size)
            val out = ByteArrayOutputStream()
            doc.writeTo(out)
            return out.toByteArray()
        } finally { doc.close() }
    }
}
