from pathlib import Path
from playwright.sync_api import sync_playwright
root=Path('/workspace/guide')
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox'])
    tab=b.new_page(viewport={'width':640,'height':952})
    tab.emulate_media(media='print')
    tab.set_content((root/'guide.html').read_text())
    tab.evaluate('document.fonts.ready')
    print(tab.evaluate('''Array.from(document.querySelectorAll("section")).map(x=>[x.id,Math.round(x.querySelector("footer").getBoundingClientRect().top-x.querySelector("article").getBoundingClientRect().bottom),x.scrollWidth])'''))
    tab.pdf(path=str(root/'raw.pdf'),print_background=True,prefer_css_page_size=True,tagged=True,outline=True)
    b.close()
