import sys, zlib, struct
def conv(src, dst, step=3):
    d=open(src,'rb').read(); parts=d.split(b'\n',3); w,h=map(int,parts[1].split()); px=parts[3]
    W,H=w//step,h//step; rows=[]
    for y in range(H):
        r=bytearray([0]); base=(y*step)*w*3
        for x in range(W): o=base+x*step*3; r+=px[o:o+3]
        rows.append(bytes(r))
    def ch(t,b): return struct.pack('>I',len(b))+t+b+struct.pack('>I',zlib.crc32(t+b)&0xffffffff)
    open(dst,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',W,H,8,2,0,0,0))+ch(b'IDAT',zlib.compress(b''.join(rows)))+ch(b'IEND',b''))
for a,b in zip(sys.argv[1::2],sys.argv[2::2]): conv(a,b)
