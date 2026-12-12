import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]


def generate():
    data=json.loads((ROOT/'Development/guide-source.json').read_text(encoding='utf-8'))
    lines=['-- Generated from Development/guide-source.json.','local _,ns=...','local guides={']
    for locale,paragraphs in data['locales'].items():
        if len(paragraphs)!=len(data['chapters']): raise ValueError('incomplete guide')
        lines.append('['+json.dumps(locale)+']={')
        for chapter,text in zip(data['chapters'],paragraphs):
            lines.append('['+json.dumps(chapter)+']='+json.dumps(text,ensure_ascii=False)+',')
        lines.append('},')
        out=ROOT/'docs'/locale/'Manual.md';out.parent.mkdir(parents=True,exist_ok=True)
        out.write_text("# Mortoize's Realm Tools · "+locale+'\n\n'+ '\n\n'.join('## '+chapter+'\n\n'+text for chapter,text in zip(data['chapters'],paragraphs))+'\n',encoding='utf-8',newline='\n')
    lines+=['}', 'function ns.RT:Manual(chapter,query)',
            ' local lang=self.db.language; if lang=="auto" then lang=GetLocale() end; if lang=="enGB" then lang="enUS" end',
            ' local guide=guides[lang] or guides.enUS; local text=guide[chapter or "start"] or guide.start',
            ' if query and query~="" then local found={}; for _,key in ipairs({"start","gm","bots","ff","dm","limits"}) do if guide[key]:lower():find(query:lower(),1,true) then found[#found+1]=key.."\\n"..guide[key] end end; text=table.concat(found,"\\n\\n") end',
            ' return text','end']
    out=ROOT/'Source/Mortoizes_RealmTools/Help/Manual.lua';out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text('\n'.join(lines)+'\n',encoding='utf-8',newline='\n')


if __name__=='__main__':generate()
