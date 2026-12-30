import sys,glob,numpy as np
from PIL import Image
from scipy import ndimage as nd
for f in sorted(glob.glob(sys.argv[1]+'_*.png'),key=lambda s:int(s.rsplit('_',1)[1][:-4])):
    a=np.asarray(Image.open(f).convert('RGB')).astype(float)/255; m=(a[...,0]>.8)&(a[...,2]>.8)&(a[...,1]<.45)
    l,n=nd.label(m,np.ones((3,3))); g=nd.sum(m,l,range(1,n+1)) if n else []; o=nd.find_objects(l)
    print(f.split('/')[-1], 'Himmel %d%%'%(100*m.mean()), 'Flecken ohne Himmel:', [(int(g[i]),o[i][1].start,o[i][0].start) for i in range(n) if g[i]<m.size*.004][:8], 'farbe',a[2,a.shape[1]//2].round(2))
