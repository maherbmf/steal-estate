import sys
from PIL import Image
F = '/tmp/claude-0/s/810715013722/scratchpad/look2/final/'
O = '/tmp/claude-0/s/810715013722/scratchpad/mock/'


def save(im, name, w=2400):
    if im.width > w:
        im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.convert('RGB').save(O + name, quality=88, optimize=True)


for n in ['hero', 'crew', 'street', 'rush']:
    save(Image.open(F + n + '.png'), n + '.jpg')
for i in range(4):
    im = Image.open(F + f'p{i}.png')
    save(im.crop((700, 0, 2160, 1800)), f'p{i}_t.jpg', 900)
h = Image.open(F + 'hero.png')
save(Image.open(F + 'win.png').crop((700, 700, 2300, 1800)), 'z1.jpg', 900)
save(h.crop((2150, 1250, 3200, 1800)), 'z2.jpg', 900)
s = Image.open(F + 'street.png')
save(s.crop((1180, 1180, 1980, 1730)), 'z3.jpg', 900)
save(Image.open(F.replace('final/', 'final_r1/') + 'hero.png'), 'ba_old.jpg', 1300)
save(h, 'ba_new.jpg', 1300)
A = '/tmp/claude-0/s/810715013722/scratchpad/anim/'
for i, f in enumerate([0, 14, 28, 42, 56, 71]):
    save(Image.open(A + f'f{f:03d}.png'), f'fs{i}.jpg', 640)
save(Image.open(A + 'f036.png'), 'fs_big.jpg', 1280)
print('ok')
