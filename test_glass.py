import os
os.environ['QT_QPA_PLATFORM']='offscreen'
import tempfile
config = tempfile.TemporaryDirectory()
os.environ["XDG_CONFIG_HOME"] = config.name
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

# The button and CLI share the installed layout template. Do not execute it
# against the developer's desktop during an offscreen UI test.
with g.tempfile.TemporaryDirectory() as tmp:
    g.DOCK_LAYOUT = g.Path(tmp)/'add-dock.js'
    g.DOCK_LAYOUT.write_text('// template')
    calls = []
    def evaluate(*args):
        calls.append(args)
        return 'OK'
    g.command = evaluate
    assert g.add_dock() == 'OK'
    assert g.add_dock(1) == 'OK'
    assert calls[0][-1] == 'var layanLanguage = "ru";\nvar layanScreen = null;\n// template'
    assert calls[1][-1] == 'var layanLanguage = "ru";\nvar layanScreen = 1;\n// template'
    for invalid in (-1, '1;ignored()', True):
        try:
            g.add_dock(invalid)
        except ValueError:
            pass
        else:
            raise AssertionError(invalid)
    assert len(calls) == 2
    print('Dock screen selection OK')

# Exercise the real settings button without contacting the user's Plasma.
with g.tempfile.TemporaryDirectory() as tmp:
    g.ROOT = g.Path(tmp)
    g.SRC = g.Path(sys.argv[1])
    g.DOCK_LAYOUT = g.ROOT/'add-dock.js'
    g.DOCK_LAYOUT.touch()
    targets = []
    opened = []
    def config_command(*args):
        if args[0] == 'kreadconfig6':
            return g.BASE
        if args[2] == '/PlasmaShell':
            assert args[3] == 'org.kde.PlasmaShell.evaluateScript'
            return g.json.dumps(targets)
        assert args[3] == 'org.ndrco.LayanDock.configure'
        opened.append(args[2])
        return 'true'
    g.command = config_command
    window = g.Window()
    button, = (b for b in window.findChildren(g.QPushButton) if b.text() == 'Настроить Layan Dock…')
    button.click()
    assert not opened and 'Добавить док' in window.status.text()
    targets.append([1, 38])
    button.click()
    assert opened == ['/org/ndrco/LayanDock/widget_38']
    targets.append([0, 29])
    from unittest.mock import patch
    with patch.object(g.QInputDialog, 'getItem', return_value=('', False)):
        button.click()
        assert len(opened) == 1
    with patch.object(g.QInputDialog, 'getItem', return_value=('Экран 0 · виджет №29', True)):
        button.click()
        assert opened[-1] == '/org/ndrco/LayanDock/widget_29'
    print('Dock settings button, missing widget, screen chooser and cancellation OK')

    before = window.preview.o.copy()
    window.select_language(1)
    assert g.read_language() == 'en' and button.text() == 'Configure Layan Dock…'
    assert window.preview.o == before
    assert not any(g.re.search('[А-Яа-я]', w.text()) for w, _, _ in window.labels)
    with patch.object(g, 'plasma_script', return_value='[[0,"DP-3"],[1,"DP-1"]]'), \
         patch.object(g, 'add_dock', return_value='OK') as add, \
         patch.object(g.QInputDialog, 'getItem', side_effect=[('', False), ('Screen 1 · DP-1', True)]):
        window.create_dock()
        add.assert_not_called()
        window.create_dock()
        add.assert_called_once_with(1)
    window.select_language(0)
    assert button.text() == 'Настроить Layan Dock…' and window.preview.o == before
    print('Shared language preference, unsaved values and monitor selection OK')

    with patch.object(g.QMessageBox, 'about') as about:
        window.about()
        assert 'Codex (OpenAI)' in about.call_args.args[2]
