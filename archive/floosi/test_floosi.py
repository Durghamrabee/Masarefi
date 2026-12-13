import csv
from datetime import date,datetime,timezone
import io
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock,patch
from app import handle, KEYS
from ledger import rows, totals, connect, parse_entries, backup
from floosi import PersonalBot, local_day, Telegram

DAY = date(2027,1,1)
class Tests(unittest.TestCase):
    def setUp(self):
        self.db = connect(":memory:")
        self.addCleanup(self.db.close)
        self.i = 0
    def send(self,s,d=DAY):
        self.i += 1
        return handle(self.db,self.i,s,d)[0]
    def test_signs(self):
        self.assertIn("سبب الإيداع",self.send("+100000"))
        self.assertFalse(rows(self.db,""))
        self.assertIn("حصلت",self.send("راتب"))
        self.assertIn("سبب الصرف",self.send("-5000"))
        self.assertIn("100,000",self.send("رصيد"))
        self.assertIn("صرفت",self.send("غداء"))
        self.assertEqual(rows(self.db,"")[-1]["category"],"طعام")
        self.assertIn("95,000",self.send("رصيد"))
        self.send("− ٥٬٠٠٠")
        self.send("دواء")
        self.send("＋۲۰۰۰ هدية")
        self.send("-1000 تكسي")
        self.assertEqual(totals(rows(self.db,"2027"))[:2],(11000,102000))
        self.assertEqual(rows(self.db,"2027")[-1]["category"],"نقل")
        self.assertIn("0 د.ع",self.send("رصيد", date(2028,1,1)))
        self.send("تراجع")
        self.assertIn("92,000",self.send("رصيد"))
    def test_pending(self):
        self.send("+1000 راتب")
        self.send("-500")
        self.assertIn("المبلغ السابق",self.send("+2000"))
        self.send("إلغاء")
        self.send("غداء")
        self.send("-200")
        self.send("تراجع")
        self.assertEqual(len(rows(self.db,"")),1)
        self.send("-300")
        self.send("تكسي")
        handle(self.db,self.i,"تكسي",DAY)
        self.assertEqual(totals(rows(self.db,""))[:2],(300,1000))

    def test_pending_restart_new_year(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/"test.sqlite3"
            db=connect(path)
            handle(db,1,"+٣٠٠٠",date(2027,12,31))
            db.close()
            db=connect(path)
            handle(db,2,"هدية",date(2028,1,1))
            self.assertEqual(rows(db,"2027")[0]["note"],"هدية")
            self.assertFalse(rows(db,"2028"))
            db.close()

    def test_iraqi(self):
        self.assertIn("8,000",self.send("صرفت ٥ آلاف غداء و٣ آلاف تكسي"))
        self.assertEqual(totals(rows(self.db,"2027"))[2],{"طعام":5000,"نقل":3000})
        self.send("بنزين ۲۵٬۰۰۰")
        self.send("٢٫٥ ألف چاي")
        self.send("٥ آلاف ونص قهوة")
        self.send("دخل 1,000,000 راتب")
        self.assertEqual(totals(rows(self.db,"2027"))[:2],(41000,1000000))
    def test_phrases(self):
        self.send("غداء ٥ آلاف وتكسي ٣ آلاف")
        self.send("راتبي ١ ونص مليون")
        self.assertEqual(totals(rows(self.db,"2027"))[:2],(8000,1500000))
    def test_dates(self):
        self.send("أمس 1000 خبز")
        self.send("2000 ماء")
        self.send("3000 دواء",date(2027,12,31))
        self.send("4000 عشاء",date(2028,1,1))
        self.assertEqual([totals(rows(self.db,y))[0] for y in ['2026','2027','2028']],[1000,5000,4000])
        self.assertIn("5,000",self.send("سنة ٢٠٢٧",date(2028,1,1)))
        self.assertIn("3,000", self.send("شهر ٢٠٢٧-١٢"))
        self.assertEqual(local_day({"date":datetime(2026,12,31,21,tzinfo=timezone.utc).timestamp()}),DAY)
    def test_bad(self):
        for s in ["500","--500","-0","++500","-100 +200","+100 -200","-500 غداء و٣ تكسي","2.5 غداء","0 غداء","2027-02-29 غداء 500","2027-01-02 غداء 5","10 دولار","5 غداء و3","5000 6000 تكسي","=cmd 50","5,00 غداء","1.000 غداء","/bad"]:
            self.send(s)
            self.assertFalse(rows(self.db,""),s)
    def test_duplicate(self):
        self.send("5000 غداء")
        handle(self.db,1,"5000 غداء",DAY)
        self.assertEqual(len(rows(self.db,"")),1)
    def test_changes(self):
        self.send("٥٠٠ غداء و١٠٠٠ تاكسي")
        self.send("حذف ٢")
        self.assertEqual(totals(rows(self.db,""))[0],500)
        self.send("استرجاع 2")
        self.send("تراجع")
        self.assertFalse(rows(self.db,""))
        self.send("استرجاع 1")
        self.assertEqual(len(rows(self.db,"")),1)
    def test_budget(self):
        self.send("ميزانية 2027-01 ١٠ آلاف")
        self.assertIn("باقي من الميزانية 2,000",self.send("8000 غداء"))
        self.assertIn("تجاوزت الميزانية بمقدار 3,000",self.send("5000 تكسي"))
        self.assertNotIn("تجاوزت",self.send("5000 تكسي", date(2027,2,1)))
        self.send("ميزانية 0")
        self.assertNotIn("تجاوزت",self.send("الشهر"))
    def test_buttons_and_export(self):
        self.send("دخل ٥٠٠ راتب")
        self.send("٤٠٠ <script>تجربة</script>")
        for k in sum(KEYS,[]):
            self.assertTrue(self.send(k))
        _, files = handle(self.db,100,"تصدير 2027",DAY)
        result = list(csv.reader(io.StringIO(files[0][1].decode('utf-8-sig'))))
        self.assertEqual(result[1][-2:],["0","500"])
        self.assertEqual(result[2][-2:],["400","0"])
        self.assertNotIn(b'<script>',files[1][1])
        self.assertIn(b'&lt;script&gt;',files[1][1])
    def test_all_days(self):
        from datetime import timedelta
        for i in range(365):
            self.send("1000 غداء",DAY+timedelta(days=i))
        self.assertEqual(totals(rows(self.db,"2027"))[0],365000)
        self.assertEqual(len(rows(self.db,"2027-02")),28)
        self.assertIn("365,000",self.send("/year 2027"))
    def test_private(self):
        with tempfile.TemporaryDirectory() as d, patch("builtins.print"):
            p=Path(d)
            api=Mock()
            bot=PersonalBot(p,api)
            def msg(uid,text,typ="private"):
                return {"from":{"id":uid},"chat":{"id":uid,"type":typ},"text":text,"message_id":5,"date":1800000000}
            code="/start "+bot.code
            bot.receive(msg(7,code,"group"))
            bot.receive(msg(7,"/start"))
            self.assertIsNone(bot.owner)
            bot.receive(msg(12,code))
            bot.receive(msg(7,"500 غداء"))
            bot.receive(msg(12,"500 غداء","group"))
            self.assertEqual(api.send.call_count,1)
            bot.receive(msg(12,"500 غداء"))
            bot.snapshot()
            bot.db.close()
            bot=PersonalBot(p,api)
            self.assertEqual(bot.owner,12)
            self.assertEqual(len(rows(bot.db,"")),1)
            bot.db.close()
            copy=connect(next((p/"backups").glob("*.sqlite3")))
            self.assertEqual(len(rows(copy,"")),1)
            copy.close()
    @patch('floosi.urlopen')
    def test_api(self,open_):
        open_.return_value.__enter__.return_value.read.return_value = b'{"ok":true,"result":true}'
        Telegram("placeholder").send(12,"اختبار",[("test.csv",b"1,2")])
        req=open_.call_args.args[0]
        self.assertIn(b'filename="test.csv"',req.data)
        self.assertIn(b'1,2',req.data)
        self.assertTrue(req.full_url.endswith("/sendDocument"))
