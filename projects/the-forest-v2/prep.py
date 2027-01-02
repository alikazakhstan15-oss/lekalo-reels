# python3 -I prep.py T.mp4 ДИР_СКРИНШОТОВ ПАПКА_assets [запись_с_телефона.mp4] : экран телефона, фоны, джинса, бумага
import sys,subprocess,numpy as np
from PIL import Image,ImageFilter
T,SS,A=sys.argv[1:4];END=26.4
S=[(5.6,2.14),(10.88,1.1),(17.35,1.5),(57.1,1.8),(49.98,1.18),(76.25,.8),(84.15,1.3),(79.15,1.1),(69.22,1.5),(61.45,1.9),(64.15,1.2),(65.45,2.2)]
if len(sys.argv)>4: subprocess.run(['ffmpeg','-v','error','-y','-stream_loop','-1','-i',sys.argv[4],'-t',str(END),'-vf','fps=30,scale=1408:640:force_original_aspect_ratio=increase,crop=1408:640','-an','-c:v','libx264','-crf','15','-g','15','-pix_fmt','yuv420p',A+'/screen.mp4'],check=True)
else:
    f='';t=0
    for i,(a,d) in enumerate(S):
        n=round((t+d)*30)-round(t*30);f+=f'[0:v]trim=start={a}:duration={d+.2},setpts=PTS-STARTPTS,fps=30,trim=end_frame={n},setpts=PTS-STARTPTS[v{i}];';t+=d
    f+=''.join(f'[v{i}]' for i in range(len(S)))+f'concat=n={len(S)}:v=1,eq=gamma=1.12:saturation=1.1,tpad=stop_mode=clone:stop_duration=12[o]'
    subprocess.run(['ffmpeg','-v','error','-y','-i',T,'-filter_complex',f,'-map','[o]','-t',str(END),'-c:v','libx264','-crf','15','-g','15','-pix_fmt','yuv420p',A+'/screen.mp4'],check=True);print('кадры до',round(t,2))
def bg(n,o,x,b,g):
    im=Image.open(f'{SS}/{n}.jpg').convert('RGB');h=im.height;w=int(h*.64);im=im.crop((x,0,x+w,h)).resize((1228,1920),3).filter(ImageFilter.GaussianBlur(b));a=np.asarray(im,float)/255;Image.fromarray((255*np.clip(a**g,0,1)).astype('uint8')).save(f'{A}/{o}.jpg',quality=92)
bg('13','fog',560,7,.82);bg('06','lake',820,9,.85);bg('09','night',360,0,.36)
r=np.random.default_rng(1);H,W=1920,1080;y,x=np.mgrid[:H,:W]
def soft(s,k):return np.asarray(Image.fromarray((r.random((H//s+2,W//s+2))*255).astype('uint8')).resize((W,H),3),float)/255-.5
tw=((x+y*2)%7<3)*.10;d=.0+tw+r.normal(0,.045,(H,W))+soft(300,1)*.05+soft(6,1)*.05+(r.random((1,W))-.5)*.08
Image.fromarray(np.clip(np.stack([43+d*190,71+d*220,112+d*250],2),0,255).astype('uint8')).save(A+'/denim.jpg',quality=90)
d=soft(200,1)*.10+soft(24,1)*.05+r.normal(0,.018,(H,W));e=np.minimum(np.minimum(x,W-x),np.minimum(y,H-y))/260.;d-=.16*np.clip(1-e,0,1)**2
Image.fromarray(np.clip(np.stack([222+d*255,208+d*255,172+d*270],2),0,255).astype('uint8')).save(A+'/paper.jpg',quality=92)
