"""Regenerate the cross-platform Windows pack on a Mac after Scripts/build.sh."""
import json, pathlib, subprocess, struct, tempfile, xml.etree.ElementTree as ET, zipfile
from pathlib import Path
root=Path(__file__).resolve().parents[2]
app=root/'.build/DotCursor.app/Contents/Resources'
out=root/'Windows/Assets'
with tempfile.TemporaryDirectory(dir=root/'.build') as tmp:
    d=Path(tmp)
    subprocess.run(['xcrun','swiftc','-O','-module-cache-path',str(root/'.build/cache'),str(root/'Windows/Tools/Export.swift'),'-o',str(d/'export')],check=True)
    subprocess.run([str(d/'export'),str(app),tmp],check=True)
    spec=json.loads((d/'specs.json').read_bytes())
    assert len(spec)==46
    catalog=ET.Element('catalog',version='1',side='128')
    for c in json.loads((root/'Artwork/Choices.json').read_bytes()):
        ET.SubElement(catalog,'design', {k:str(v) for k,v in c.items()})
    notes=json.loads((root/'Artwork/RoleNotes.json').read_bytes())
    for name, note in notes.items():
        ET.SubElement(catalog,'role',id=name,note=note)
    for s in spec:
        ET.SubElement(catalog,'sprite',{k:str(v) for k,v in s.items()})
    ET.indent(catalog)
    def add(z,name,data):
        item=zipfile.ZipInfo(name)
        item.compress_type=zipfile.ZIP_DEFLATED
        z.writestr(item,data,compresslevel=9)
    with zipfile.ZipFile(out/'DotCursor.pack','w') as z:
        add(z,'catalog.xml',ET.tostring(catalog,encoding='utf-8',xml_declaration=True))
        add(z,'Dot.png',(app/'Dot.png').read_bytes())
        for s in spec:
            n=s['id']+'.bgra'
            b=(d/n).read_bytes()
            assert len(b)==s['count']*128*128*4
            add(z,n,b)
    # Windows supports PNG-compressed ICO entries at these sizes.
    icon=(root/'Docs/icon.png').read_bytes()
    (out/'DotCursor.ico').write_bytes(struct.pack('<HHHBBBBHHII',0,1,1,0,0,0,0,1,32,len(icon),22)+icon)
