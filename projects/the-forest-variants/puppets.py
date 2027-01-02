import sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter,ImageEnhance
C,O=sys.argv[1:3]
def mk(n,out,w,crop=None,poly=None,br=1.15,keep=1,thr=110):
    im=Image.open(f'{C}/{n}.png').convert('RGBA');a=im.getchannel('A')
    if poly:
        m=Image.new('L',im.size,0);ImageDraw.Draw(m).polygon(poly,fill=255);a=Image.fromarray(np.minimum(np.array(a),np.array(m.filter(ImageFilter.GaussianBlur(1.5)))))
    im.putalpha(a)
    if crop:im=im.crop(crop)
    # только самый большой кусок
    b=(np.array(im.getchannel('A'))>thr).astype(np.uint8)
    try:
        from scipy import ndimage as nd
        l,k=nd.label(b);z=np.bincount(l.ravel());z[0]=0;b=(l==z.argmax())
        b=nd.binary_fill_holes(b) if n!='spider' else b
    except ImportError:print('no scipy');b=b>0
    al=np.array(im.getchannel('A')).astype(float);al=np.where(b,np.clip((al-60)*1.6,0,255),0)
    im.putalpha(Image.fromarray(al.astype(np.uint8)))
    bb=im.getchannel('A').getbbox();im=im.crop(bb);r=w/im.width;im=im.resize((w,round(im.height*r)),Image.LANCZOS)
    c=Image.new('RGBA',(im.width+40,im.height+20),(0,0,0,0));c.paste(im,(20,20));a=c.getchannel('A')
    rgb=ImageEnhance.Color(ImageEnhance.Brightness(c.convert('RGB')).enhance(br)).enhance(1.2)
    o=a
    for _ in range(4):o=o.filter(ImageFilter.MaxFilter(7))
    o=o.filter(ImageFilter.GaussianBlur(3)).point(lambda v:max(0,min(255,int((v-110)*9))));o=o.filter(ImageFilter.GaussianBlur(.8))
    R=Image.new('RGBA',c.size,(251,246,234,0));R.putalpha(o);rgb=rgb.convert('RGBA');rgb.putalpha(a);R.alpha_composite(rgb);R.save(f'{O}/p_{out}.png');print(out,R.size)
mk('dog','dog',560,(130,0,690,560))
mk('kit','kit',560,poly=[(50,0),(93,267),(122,514),(217,590),(170,629),(166,800),(659,800),(642,594),(608,590),(665,476),(684,286),(718,114),(712,0),(684,0),(598,67),(512,76),(360,67),(217,76),(131,10),(112,0)])
mk('man','man',680,(0,0,980,560),br=1.35)
mk('spider','spider',680,(0,20,820,850),br=1.7)
mk('mut','mut',520,br=1.4);mk('can','can',560,br=1.4);mk('saw','saw',460,br=1.25)
