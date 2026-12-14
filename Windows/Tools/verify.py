"""Parse each generated CUR/ANI without invoking the Windows loader."""
import struct
import sys
from pathlib import Path
from xml.etree import ElementTree
from zipfile import ZipFile

root=Path(sys.argv[1])
with ZipFile(Path(__file__).resolve().parents[1]/'Assets'/'DotCursor.pack') as pack:
    specs={n.get('id'):n for n in ElementTree.fromstring(pack.read('catalog.xml')).findall('sprite')}

def chunks(b):
    pos=0
    while pos<len(b):
        tag,n=struct.unpack_from('<4sI',b,pos)
        pos+=8
        assert 0<n<=len(b)-pos
        yield tag,b[pos:pos+n]
        pos+=n+n%2
    assert pos==len(b)

def read_ani(b,n,total):
    assert b[:4]==b'RIFF' and b[8:12]==b'ACON' and len(b)==8+struct.unpack_from('<I',b,4)[0]
    data=dict(chunks(b[12:]))
    header=struct.unpack('<9I',data[b'anih'])
    assert header[:7]==(36,n,n,0,0,0,0) and header[-1]==1
    ticks=struct.unpack('<%dI'%n,data[b'rate'])
    assert sum(ticks)==total and max(ticks)-min(ticks)<=1 and min(ticks)>0
    assert data[b'LIST'][:4]==b'fram'
    frames=[v for k,v in chunks(data[b'LIST'][4:]) if k==b'icon']
    assert len(frames)==n
    return frames

def cloud_area(alphas, n):
    # DIB scanlines start at the bottom. Ignore the mark at the top left.
    center=(n-1-n*2//3)*n+n*2//3
    assert alphas[center]>=192
    seen={center}
    pending=[center]
    while pending:
        p=pending.pop()
        assert 0 < p % n < n-1 and 0 < p // n < n-1, 'clipped cloud'
        for q in (p-1,p+1,p-n,p+n):
            if alphas[q]>=192 and q not in seen:
                seen.add(q)
                pending.append(q)
    return len(seen)/(n*n)

def check(cur,s,base):
    assert struct.unpack_from('<HHH',cur)==(0,2,6)
    offset=102
    for i,n in enumerate((32,40,48,64,80,96)):
        w,h,c,r,x,y,length,pos=struct.unpack_from('<4BHHII',cur,6+i*16)
        assert (w,h,c,r)==(n,n,0,0)
        assert abs(x-n*float(s.get('x')))<=.501 and abs(y-n*float(s.get('y')))<=.501
        assert pos==offset and pos<65536 and struct.unpack_from('<IIIHHI',cur,pos)==(40,n,2*n,1,32,0)
        stride=((n+31)//32)*4
        assert length==40+n*n*4+stride*n
        start=pos+40
        bits=cur[start:start+n*n*4]
        alphas=bits[3::4]
        assert min(alphas)==0 and max(alphas)==255
        area=cloud_area(alphas,n)
        # Allow for antialiasing at low resolutions and seasonal ornaments.
        seasonal=s.get('id') in ('sky-sprout','sky-bloom','sky-maple','sky-frost')
        assert .19 <= area <= (.249 if seasonal else .232), (s.get('id'), n, area)
        mask=cur[start+n*n*4:pos+length]
        for row in range(n):
            expected=sum((1<<(stride*8-1-x)) for x,a in enumerate(alphas[row*n:row*n+n]) if a==0)
            assert int.from_bytes(mask[row*stride:row*stride+stride],'big')==expected
        if not s.get('id').startswith(('sky-wind-','sky-role-')):
            assert alphas[(n-y-1)*n+x]>32
            for j in range(n//4):
                p=start+(n-1-j)*n*4
                assert cur[p:p+n]==base[p:p+n]
        offset+=length
    assert offset==len(cur)

total=0
lines=(root/'Index.tsv').read_text().splitlines()
assert len(lines)==len(specs)==46
for line in lines:
    stem,name,num,ticks=line.split('\t')
    n=int(num)
    s=specs[name]
    assert n==int(s.get('count')) and int(ticks)==int(s.get('ticks'))
    still=(root/(stem+'.cur')).read_bytes()
    if n>1:
        frames=read_ani((root/(stem+'.ani')).read_bytes(),n,int(ticks))
        assert frames[0]==still and len(set(frames))>1
    else: frames=[still]
    for frame in frames:
        check(frame,s,still)
        total+=6
print('Verified',total,'cursor images, cloud areas at all sizes, frame delays, click positions and AND masks.')
