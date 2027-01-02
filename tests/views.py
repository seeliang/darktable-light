# Draws three photos of one scene for the test of the panorama: views.py FOLDER. Each is turned 25
# degrees further to the right, like a camera on a tripod, and not quite as bright as the one before.
# The names have letters and signs that programs on Windows stumble over
import math, random, struct, sys
random.seed(3); W,H=4200,1300; row0=bytes((140,180,220))*W; pan=[bytearray(row0) for _ in range(H)]
for n in range(1700):
    sky=n>1450; x=random.randrange(W); y=int(random.random()*H*.28) if sky else int(H*.25+random.random()*H*.75); s=random.randrange(8,70)
    c=bytes((235,240,245)) if sky else bytes(random.randrange(20,235) for _ in range(3)); tri=random.random()<.5
    for k in range(s):
        if y+k>=H: break
        a=k if tri else 0; n2=min(W,x+s-a//2)-(x+a//2)
        if n2>0: pan[y+k][3*(x+a//2):3*(x+a//2+n2)]=c*n2
deg=150/W; w,h,hfov=1200,800,50; f=w/2/math.tan(math.radians(hfov/2))
def tiff(path,data):
    tags=[(256,4,1,w),(257,4,1,h),(258,3,3,0),(259,3,1,1),(262,3,1,2),(273,4,1,0),(277,3,1,3),(278,4,1,h),(279,4,1,len(data))]
    off=8+2+12*len(tags)+4; t=b''
    for tag,ty,cnt,v in tags:
        v={258:off,273:off+6}.get(tag,v); t+=struct.pack('<HHI',tag,ty,cnt)+(struct.pack('<HH',v,0) if ty==3 and cnt==1 else struct.pack('<I',v))
    open(path,'wb').write(b'II*\0'+struct.pack('<I',8)+struct.pack('<H',len(tags))+t+b'\0\0\0\0'+struct.pack('<HHH',8,8,8)+data)
cols=[(math.degrees(math.atan2(x-w/2,f)),math.hypot(x-w/2,f)) for x in range(w)]
for i,yaw in enumerate((-25,0,25)):
    px=[min(W-1,max(0,int((a+yaw+75)/deg)))*3 for a,_ in cols]; k=(1,.94,.9)[i]; lut=bytes(min(255,int(v*k)) for v in range(256)); out=bytearray()
    for y in range(h):
        line=bytearray(3*w)
        for x in range(w):
            r=pan[min(H-1,max(0,int(H/2+(y-h/2)/cols[x][1]*57.29578/deg)))]; p=px[x]; line[3*x:3*x+3]=r[p:p+3]
        out+=line.translate(lut)
    tiff(f'{sys.argv[1]}/Zürich 100% & Söhne {i+1}.tif',bytes(out))
