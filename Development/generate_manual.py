import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]


def generate():
    data=json.loads((ROOT/'Development/guide-source.json').read_text(encoding='utf-8'))
    version=json.loads((ROOT/'release-manifest.json').read_text(encoding='utf-8'))['version']
    lines=['-- Generated from Development/guide-source.json.','local _,ns=...','local guides={']
    for locale,paragraphs in data['locales'].items():
        paragraphs=[text.replace('{version}',version) for text in paragraphs]
        if len(paragraphs)!=len(data['chapters']): raise ValueError('incomplete guide')
        titles=data['titles'][locale]
        if len(titles)!=len(paragraphs):raise ValueError('incomplete guide titles')
        lines.append('['+json.dumps(locale)+']={')
        for chapter,text in zip(data['chapters'],paragraphs):
            lines.append('['+json.dumps(chapter)+']='+json.dumps(text,ensure_ascii=False)+',')
        lines.append('},')
        out=ROOT/'docs'/locale/'Manual.md';out.parent.mkdir(parents=True,exist_ok=True)
        out.write_text("# Mortoize's Realm Tools · "+locale+'\n\n'+ '\n\n'.join('## '+title+'\n\n'+text for title,text in zip(titles,paragraphs))+'\n',encoding='utf-8',newline='\n')
    lines.append('}')
    lines.append('local titles={')
    for locale,titles in data['titles'].items():lines.append('['+json.dumps(locale)+']={'+','.join(json.dumps(t,ensure_ascii=False) for t in titles)+'},')
    lines+=['}', 'function ns.RT:Manual(chapter,query)',
            ' local lang=self.db.language; if lang=="auto" then lang=GetLocale() end; if lang=="enGB" then lang="enUS" end',
            ' local guide=guides[lang] or guides.enUS; local text=guide[chapter or "start"] or guide.start',
            ' if query and query~="" then local found={}; for index,key in ipairs({"start","gm","bots","ff","dm","limits"}) do if self:FoldSearch(guide[key]):find(self:FoldSearch(query),1,true) then found[#found+1]=(titles[lang] or titles.enUS)[index].."\\n"..guide[key] end end; text=table.concat(found,"\\n\\n") end',
            ' return text','end']
    out=ROOT/'Source/Mortoizes_RealmTools/Help/Manual.lua';out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text('\n'.join(lines)+'\n',encoding='utf-8',newline='\n')


if __name__=='__main__':generate()
