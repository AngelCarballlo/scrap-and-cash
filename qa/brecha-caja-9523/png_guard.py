"""Same local PNG guards as the approved Hitos native still transport."""
import struct
import zlib

SIGNATURE = b"\x89PNG\r\n\x1a\n"

def need(ok, explanation):
    if not ok:
        raise ValueError(explanation)

def plain_file(path):
    need(path.is_file() and not path.is_symlink(), "Nonregular or linked output")
    return path

def exact_keys(obj, keys, label):
    need(isinstance(obj,dict) and set(obj)==set(keys.split()), f"Unexpected fields in {label}")

def pairs_once(pairs):
    out = {}
    for key,value in pairs:
        need(key not in out, "Duplicate JSON property")
        out[key]=value
    return out

def check_pixels(compressed,w,h,color):
    bpp=3 if color==2 else 4
    row_size=w*bpp
    stride=row_size+1
    expected=stride*h
    decoder=zlib.decompressobj()
    try:
        # One sentinel byte detects overflow without an unbounded flush.
        decoded=decoder.decompress(compressed,expected+1)
    except zlib.error as exc:
        raise ValueError("Invalid PNG zlib stream") from exc
    need(len(decoded)==expected and decoder.eof and not decoder.unused_data and not decoder.unconsumed_tail,
         "PNG scanline length or zlib terminator does not match")
    need(all(mode<=4 for mode in decoded[::stride]),"Invalid PNG row filter")
    previous=bytearray(row_size)
    first=None
    for y in range(5*h//6):
        offset=y*stride
        mode=decoded[offset]
        row=bytearray(decoded[offset+1:offset+stride])
        if mode==1:
            for i in range(bpp,row_size):
                row[i]=(row[i]+row[i-bpp])&255
        elif mode==2:
            row=bytearray((a+b)&255 for a,b in zip(row,previous))
        elif mode==3:
            for i in range(row_size):
                left=row[i-bpp] if i>=bpp else 0
                row[i]=(row[i]+((left+previous[i])//2))&255
        elif mode==4:
            for i in range(row_size):
                left=row[i-bpp] if i>=bpp else 0
                above=previous[i]
                diagonal=previous[i-bpp] if i>=bpp else 0
                da,db,dc=abs(above-diagonal),abs(left-diagonal),abs(left+above-2*diagonal)
                predictor=left if da<=db and da<=dc else (above if db<=dc else diagonal)
                row[i]=(row[i]+predictor)&255
        previous=row
        if y<h//6:
            continue
        # Central picture, not edge UI; no minimum brightness or color spread.
        for i in range((w//6)*bpp,(5*w//6)*bpp,bpp):
            rgb=tuple(row[i:i+3])
            if bpp==4 and row[i+3]!=255:
                rgb=tuple(c*row[i+3]//255 for c in rgb)
            if first is None:
                first=rgb
            elif rgb!=first:
                return
    raise ValueError("Uniform PNG picture (black, flat, or invisible central pixels)")

def png_bytes(path,expected_size):
    path = plain_file(path)
    need(path.stat().st_size <= 8_388_608,"Oversized PNG")
    raw = path.read_bytes()
    need(raw.startswith(SIGNATURE), "Invalid PNG signature")
    cursor = len(SIGNATURE)
    seen = set()
    compressed = bytearray()
    while cursor < len(raw):
        need(cursor+12<=len(raw), "Truncated PNG chunk")
        length,kind=struct.unpack_from(">I4s",raw,cursor)
        end=cursor+12+length
        need(end<=len(raw),"Truncated PNG data")
        payload=raw[cursor+8:end-4]
        need(zlib.crc32(kind+payload)==struct.unpack_from(">I",raw,end-4)[0],"Invalid PNG CRC")
        if not seen:
            need(kind==b"IHDR" and length==13,"Missing PNG dimensions")
            w,h,depth,color,comp,filt,interlace=struct.unpack(">IIBBBBB",payload)
            need((w,h)==expected_size and depth==8 and color in (2,6) and comp==filt==interlace==0,"Image dimensions or RGB encoding do not match")
        elif kind==b"IDAT":
            compressed.extend(payload)
        elif kind==b"IEND":
            need(length==0 and end==len(raw),"Trailing PNG data")
        else:
            safe={b"sRGB":1,b"gAMA":4,b"cHRM":32,b"pHYs":9,b"sBIT":3 if color==2 else 4}
            need(kind in safe and length==safe.get(kind) and kind not in seen and b"IDAT" not in seen,
                 "Unexpected metadata in PNG")
        seen.add(kind)
        cursor=end
    need(b"IEND" in seen and compressed,"Incomplete PNG")
    check_pixels(compressed,w,h,color)
    return raw

