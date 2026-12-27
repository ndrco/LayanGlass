import os
os.environ['QT_QPA_PLATFORM']='offscreen'
import glass as g
import sys
a=g.QApplication([])
with g.tempfile.TemporaryDirectory() as tmp:
    g.ROOT=g.Path(tmp)
    g.SRC=g.shutil.copytree(g.Path(sys.argv[1]),g.ROOT/g.BASE)
    original={p:p.read_bytes() for p in g.SRC.rglob('*') if p.is_file()}
    state=[g.BASE]
    def command(cmd,*args):
        if cmd=='plasma-apply-desktoptheme':state[0]=args[0]
        return state[0]
    g.command=command
    w=g.Window()
    w.show()
    a.processEvents()
    for top in (99, 99.9, 100):
        svg=g.shape((g.SRC/g.PANEL).read_text(),dict(g.DEFAULT,top=top),True,False,False)
        assert ("layan-clear-top" in svg)==(top==100)
    for pos in [None,2,3,None]:
        if pos:
            for v in g.OPTIONS:w.boxes[v[0]].setValue(v[pos])
            w.setcolor('#4576EE')
        else:w.fill(g.original())
        a.processEvents()
        o=w.preview.o
        n=g.apply(o)
        print(n,o)
        folder=g.ROOT/n
        def node(f,id):
            return g.ET.parse(folder/f).find(f'.//*[@id="{id}"]')
        for id in ('focus-bottom','focus-hover-bottom'):
            mark=node(g.TASKS,id)[-1]
            assert mark.get('fill')==o['color']
            assert float(mark.get('height'))==o['height']
            assert float(mark.get('width'))==o['length']
        for f in (g.PANEL,'translucent/'+g.PANEL):
            assert abs(float(node(f,'north-center').get('opacity'))-(1-o['top']/100))<.0001
            assert (node(f,'layan-clear-top') is not None)==(o['top']==100)
            assert node(f,'mask-north-center').get('opacity')=='1'
            assert float(node(f,'mask-right')[0].get('width'))==o['radius']
        assert float(node('translucent/'+g.PANEL,'center')[0].get('opacity'))==round(1-o['dock']/100,4)
        assert float(node('translucent/'+g.DIALOG,'center')[0].get('opacity'))==round(1-o['menu']/100,4)
        w.load()
        assert w.preview.o==o
    w.commit(True)
    assert g.current()==g.BASE
    assert all(p.read_bytes()==b for p,b in original.items())
    print('OK')
    for gap in range(9):
        val=dict(g.DEFAULT,gap=gap)
        source=(g.SRC/g.TASKS).read_text()
        root=g.ET.fromstring(g.tasks(source,val))
        for kind in ('focus','normal','attention','minimized'):
            for extra in ('','-hover'):
                name=kind+extra
                def element(n):return root.find(f'.//*[@id="{name}-{n}"]')
                bottom=element("bottom")
                assert float(bottom[0].get('height'))==4+gap
                assert float(element('hint-bottom-margin').get('height'))==4
                mark=bottom[-1]
                assert abs(float(mark.get('y'))+float(mark.get('height'))/2-38)<1e-5
                for side in ('left','right'):
                    corner=element("bottom"+side)
                    if len(corner)==2:
                        assert int(corner[0].get('height'))==gap
                        assert f' {36+gap})' in corner[1].get('transform')
                    elif corner[0].tag.endswith('rect'):
                        assert int(corner[0].get('height'))==4+gap
    legacy=dict(g.DEFAULT,color='#7022EE',length=20)
    del legacy['gap']
    (g.ROOT/'LayanStudioB'/g.MARK).write_text(g.json.dumps(legacy))
    state[0]='LayanStudioB'
    w.load()
    assert w.preview.o==dict(legacy,gap=4)
    print('Migration and all offsets OK')
