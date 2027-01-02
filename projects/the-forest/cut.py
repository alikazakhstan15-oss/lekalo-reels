# python3 cut.py T.mp4 ДИР : монтажная дорожка игры 1:1 по времени ролика + размытый фон без мерцания на склейках
import sys,subprocess,os
T,O=sys.argv[1:3];S=[(80.85,1.22),(17.3,1.83),(5.6,2.17),(10.87,1.28),(19.2,1.06),(76.25,.8),(84.15,1.37),(79.15,1.3),(69.22,1.53),(74.02,1.08),(34.0,2.6),(65.45,2.2),(77.32,1.05),(69.22,1.5),(80.55,1.5),(45.95,1.6),(45.95,1.4)]
os.makedirs(O+'/seq',exist_ok=True);os.makedirs(O+'/bl',exist_ok=True)
f='';t=0
for i,(a,d) in enumerate(S):
    n=round((t+d)*30)-round(t*30);dark=',eq=gamma=1.35:contrast=1.05' if a in(34.0,45.95) else ',eq=gamma=1.1:saturation=1.12'
    f+=f"[0:v]trim=start={a}:duration={d+.2},setpts=PTS-STARTPTS,fps=30,trim=end_frame={n},setpts=PTS-STARTPTS{dark},unsharp=5:5:.6[v{i}];";print(round(t,2),a);t+=d
f+=''.join(f'[v{i}]' for i in range(len(S)))+f'concat=n={len(S)}:v=1[a];[a]split[x][y];[y]crop=608:1080,scale=90:160,gblur=sigma=5,tmix=frames=14,scale=270:480:flags=bicubic[b]'
subprocess.run(['ffmpeg','-v','error','-y','-i',T,'-filter_complex',f,'-map','[x]','-q:v','2',O+'/seq/%04d.jpg','-map','[b]','-q:v','2',O+'/bl/%04d.jpg'],check=True);print(round(t,2),len(os.listdir(O+'/seq')),len(os.listdir(O+'/bl')))
