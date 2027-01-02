# python3 -I cut.py T.mp4 ПАК/mv film/assets : 21 план встык, 1080×1920
import sys,subprocess,glob
T,M,A=sys.argv[1:4]
# начало, источник, вход, центр кадра по x (0..1)
S=[(0,'034',2.0,.5),(.54,T,80.9,.55),(1.06,'F',0,0),(1.8,'061',4.2,.35),(2.6,'175',3.3,.5),(3.96,T,57.3,.45),(4.42,T,54.7,.5),(4.92,T,61.6,.5),(5.42,'172',1,.47),(6.3,'N',0,0),(7.22,'156',.3,.5),(8.02,'064',3.9,.5),(8.46,T,70.85,.58),(9.18,T,81.45,.5),(9.64,T,76.28,.3),(10.44,T,84.15,.47),(11.5,'175',4.0,.5),(12.9,'N',0,0),(14.16,'064',.6,.5),(15.36,'175',3.4,.5),(16.4,'048',1.5,.5),(17.6,'F',0,0),(19.7,'175',4.75,.5),(20.66,'F',0,0)];END=23
f='';I=[]
for i,(t,s,a,x) in enumerate(S):
    n=round((S[i+1][0] if i+1<len(S) else END)*30)-round(t*30)
    if s in'FN':I+=['-loop','1','-t','4','-i',A+('/fog.jpg' if s=='F' else '/night.jpg')]
    else:I+=['-ss',str(a),'-t',str(n/30+.4),'-i',s if s==T else glob.glob(f'{M}/{s}.*')[0]]
    g=',eq=gamma=1.15:saturation=1.25:contrast=1.06' if s==T else ',eq=saturation=1.15'
    fit=f"scale=1080:1920:force_original_aspect_ratio=increase:flags=lanczos,crop=1080:1920:(iw-1080)*{x}:0"
    if s=='175':fit="crop=iw*.84:ih*.84:iw*.08:0,"+fit   # без чужой подписи внизу
    if s=='156':fit='crop=iw*.9:ih*.9:iw*.05:0,'+fit
    if s in('064','172'):fit=f"split[a{i}][b{i}];[a{i}]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,gblur=sigma=40,eq=brightness=-.12[c{i}];[b{i}]crop=iw*.66:ih:iw*.17:0,scale=1080:-2:flags=lanczos,crop=1080:min(ih\\,1400),format=yuva444p,geq=lum='lum(X,Y)':cb='cb(X,Y)':cr='cr(X,Y)':a='255*clip(min(Y,H-Y)/160,0,1)'[d{i}];[c{i}][d{i}]overlay=0:(H-h)/2-60"
    f+=f"[{i}:v]fps=30,{fit},setsar=1,unsharp=5:5:.5{g if s not in 'FN' else ''},tpad=stop_mode=clone:stop_duration=3,trim=end_frame={n},setpts=PTS-STARTPTS,format=yuv420p[v{i}];"
f+=''.join(f'[v{i}]' for i in range(len(S)))+f'concat=n={len(S)}:v=1[o]'
subprocess.run(['ffmpeg','-v','error','-y']+I+['-filter_complex',f,'-map','[o]','-an','-c:v','libx264','-preset','fast','-crf','15','-g','15',A+'/cut.mp4'],check=True)
subprocess.run(['ffmpeg','-v','error','-y','-ss','76.25','-t','0.78','-i',T,'-an','-vf','fps=30,tpad=stop_mode=clone:stop_duration=1','-c:v','libx264','-crf','16','-g','10','-pix_fmt','yuv420p',A+'/ph.mp4'],check=True)
