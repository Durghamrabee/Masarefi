from pathlib import Path
from playwright.sync_api import sync_playwright
root=Path('/workspace/work32')
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
    tab=b.new_page(viewport={'width':640,'height':952})
    tab.emulate_media(media='print')
    tab.set_content((root/'guide.html').read_text())
    tab.evaluate('document.fonts.ready')
    print(tab.evaluate('''Array.from(document.querySelectorAll("section")).map(x=>[x.id,Math.round(x.querySelector("footer").getBoundingClientRect().top-x.querySelector("article").getBoundingClientRect().bottom),x.scrollWidth])'''))
    tab.pdf(path=str(root/'raw.pdf'),print_background=True,prefer_css_page_size=True,tagged=True,outline=True)
    for w in [360,1080]:
        page=b.new_page(viewport={'width':w,'height':920})
        errors=[]
        page.on('pageerror',lambda e:errors.append(str(e)))
        page.set_content((root.parent/'Masarefi-3.2-demo.html').read_text())
        page.locator('summary').first.click(timeout=3000)
        assert page.evaluate('document.body.scrollWidth')==w
        assert '125,000' in page.locator('#jobs').inner_text()
        assert '30,000' in page.locator('#openFees').inner_text()
        assert not errors
        page.screenshot(path=str(root/f'screen-{w}.png'))
        print('Dashboard OK',w)
    b.close()
