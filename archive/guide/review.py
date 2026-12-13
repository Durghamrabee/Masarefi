import fitz
from PIL import Image
d=fitz.open('raw.pdf')
print(len(d),d[0].rect,len(d.get_toc()),len(d[0].get_links()))
for n,p in enumerate(d,1):
 pix=p.get_pixmap(matrix=fitz.Matrix(4/3,4/3))
 pix.save(f'page{n}.png')
sheet=Image.new('RGB',(4*320,3*508),'#eeeeee')
for n in range(12):
 im=Image.open(f'page{n+1}.png')
 im.thumbnail((317,505))
 sheet.paste(im,(320*(n%4),508*(n//4)))
sheet.save('all.png')
