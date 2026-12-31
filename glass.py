#!/usr/bin/env python3
"""Layan Glass Configurator — local Plasma style editor for LayanGlass17."""
import os, sys, re, json, shutil, tempfile, subprocess, uuid
from pathlib import Path
import xml.etree.ElementTree as ET

BASE = 'LayanGlass17'
ROOT = Path(os.getenv('XDG_DATA_HOME') or Path.home()/'.local/share')/'plasma/desktoptheme'
SHARE = Path(__file__).resolve().parent.parent
SYSTEM = SHARE/'plasma/desktoptheme'/BASE
DOCK_LAYOUT = SHARE/'layan-glass-dock/add-dock.js'
SRC = ROOT/BASE if (ROOT/BASE).exists() else SYSTEM
MARK = '.layan-configurator.json'
MENU = '#5657F5'
PANEL = 'widgets/panel-background.svg'
DIALOG = 'dialogs/background.svg'
TASKS = 'widgets/tasks.svg'
OPTIONS = [
 ('top','Прозрачность верхней панели',0,100,95,'%'),
 ('dock','Прозрачность дока',0,100,95,'%'),
 ('menu','Прозрачность меню и всплывающих окон',0,100,78,'%'),
 ('rim','Яркость окантовки дока и меню',0,180,100,'%'),
 ('radius','Радиус углов дока',4,24,18,''),
 ('length','Длина активной полоски',8,30,16,''),
 ('height','Толщина активной полоски',2,4,4,''),
 ('normal','Длина белых индикаторов',3,20,4,''),
 ('gap','Отступ индикаторов снизу',0,8,4,'')]
DEFAULT = {k:v for k,_,_,_,v,_ in OPTIONS}
DEFAULT['color']=MENU

def require(test, msg='Структура темы отличается от LayanGlass17'):
    if not test: raise ValueError(tr(msg))

def check(o):
    for k,_,lo,hi,_,_ in OPTIONS:
        require(lo<=o[k]<=hi and (k in ('top','menu','dock') or int(o[k])==o[k]))
    require(re.fullmatch('#[a-fA-F0-9]{6}',o['color']))

def attr(s,key,val):
    s,n=re.subn(r'\b'+key+'="[^"]*"',f'{key}="{val}"',s,count=1)
    require(n==1)
    return s

def update(s,pattern,fn,count):
    s,n=re.subn(pattern,fn,s,flags=re.S)
    require(n==count,tr('Ожидалось элементов {}, найдено {}. Проверь версию темы.').format(count,n))
    return s

def shape(s,o,panel,solid,translucent):
    # Keep the original shadow, hints, transforms and palette outside the frames.
    if panel and not solid:
        s=update(s,r'<rect id="north-[^"]+"[^>]+/>',lambda m:attr(m[0],'opacity',f'{1-o["top"]/100:.4f}'),9)
        if o['top'] == 100:
            # Marker for the optional Plasma widget. Keep the popup alignment mask intact.
            s=s.replace('</svg>', '<rect id="layan-clear-top" width="1" height="1" opacity="0"/></svg>')
    r=int(o['radius']) if panel else 16
    factor=o['rim']/100
    def rim(m):
        return re.sub(r'stop-opacity="([.0-9]+)"',lambda a:f'stop-opacity="{min(1,float(a[1])*factor):.4f}"',m[0])
    s=update(s,r'<linearGradient id="rim(?:top|bottom)".*?</linearGradient>',rim,2)
    def frame(m):
        mask,vert,hor=m[1],m[2],m[3]
        vert=vert or ''; hor=hor or ''
        if vert=='center': vert=''
        body=m[0]
        if not mask and translucent:
            alpha=1-o['dock' if panel else 'menu']/100
            body=attr(body,'opacity',f'{alpha:.4f}')
        if vert and hor:
            arc=f'M0 {r} A{r} {r} 0 0 1 {r} 0'
            paths=iter([arc+f' V{r} Z',arc+f' v1 A{r-1} {r-1} 0 0 0 1 {r} Z',
                        f'M1 {r} A{r-1} {r-1} 0 0 1 {r} 1 v1 A{r-2} {r-2} 0 0 0 2 {r} Z'])
            return update(body,r'<path [^>]+/>',lambda p:attr(p[0],'d',next(paths)),1 if mask else 3)
        if not (vert or hor): return body
        def edge(a):
            b=attr(a[0],'width' if hor else 'height',r) if a.start()==body.index('<rect') else a[0]
            if not mask and (' x="' in b and hor=='right' or ' y="' in b and vert=='bottom'):
                key='x' if hor else 'y'
                b=attr(b,key,r-(2 if '#000000' in b else 1))
            if not mask and '#ffffff' in b and ('height="1"' in b or 'width="1"' in b):
                if 'y="1"' not in b or not vert:
                    value=float(ET.fromstring(b).get('opacity'))
                    b=attr(b,'opacity',f'{min(1,value*factor):.4f}')
            return b
        return re.sub(r'<rect [^>]+/>',edge,body)
    return update(s,r'<g id="(mask-)?(top|bottom|center)?(left|right)?"[^>]*>.*?</g>',frame,18)

def tasks(s,o):
    def group(m):
        active=m[1]=='focus'
        a=m[0]
        old=re.findall(r'<rect [^>]+/>',a)[-1]
        e=ET.fromstring(old)
        cx=float(e.get('x'))+float(e.get('width'))/2
        cy=float(e.get('y'))+float(e.get('height'))/2
        w=o['length' if active else 'normal']
        h=o['height'] if active else 3
        new=old
        for k,v in dict(x=cx-w/2,y=cy-h/2,width=w,height=h,rx=h/2,ry=h/2).items():
            new=attr(new,k,f'{v:g}')
        if active: new=attr(new,'fill',o['color'])
        return a.replace(old,new)
    s=update(s,r'<g id="(focus|normal)(?:-hover)?-bottom">.*?</g>',group,4)

    # Extend all three lower frame slices. The 4-unit margin hints stay
    # untouched, so the task icon and the hit area retain their layout.
    gap=int(o['gap'])
    if not gap:
        return s
    def expand(m):
        tag,side,body,end=m.groups()
        if not side or '<rect' in body:
            return tag+attr(body,'height',4+gap)+end
        # The existing curved corner stays 4x4 at the new bottom.
        shape=ET.fromstring(body.strip())
        tr=shape.get('transform')
        x=int(re.fullmatch(r'translate[(]([0-9]+) 36[)] rotate[(][0-9]+[)]',tr)[1])
        if side=='left': x-=4
        strip=(f'<rect x="{x}" y="36" width="4" height="{gap}" '
               f'fill="{shape.get("fill")}" opacity="{shape.get("opacity")}"/>')
        return tag+strip+attr(body,'transform',tr.replace(' 36)',f' {36+gap})'))+end
    return update(s,r'(<g id="(?:focus|normal|minimized|attention)(?:-hover)?-bottom(left|right)?">)(.*?)(</g>)',expand,24)

def render(folder,o):
    check(o)
    for variant in ('','translucent','solid'):
        for name in (PANEL,DIALOG):
            p=folder/variant/name
            s=shape(p.read_text(),o,name==PANEL,variant=='solid',variant=='translucent')
            ET.fromstring(s)
            p.write_text(s)
    p=folder/TASKS
    s=tasks(p.read_text(),o)
    ET.fromstring(s)
    p.write_text(s)

def original():
    require((SRC/TASKS).is_file(),tr('Установи LayanGlass17 в {}').format(ROOT))
    o=DEFAULT.copy()
    for key,name,element in [('top',PANEL,'north-center'),('dock',PANEL,'center'),('menu',DIALOG,'center')]:
        root=ET.parse(SRC/'translucent'/name)
        node=root.find(f'.//*[@id="{element}"]')
        if len(node): node=node[0]
        o[key]=round(100-100*float(node.get('opacity')),1)
    return o

def command(*args):
    p=subprocess.run(args,capture_output=True,text=True,timeout=25)
    require(p.returncode==0,p.stderr or p.stdout or args[0])
    return p.stdout.strip()

def current():
    return command('kreadconfig6','--file','plasmarc','--group','Theme','--key','name')

def plasma_script(script):
    return command('qdbus6', 'org.kde.plasmashell', '/PlasmaShell',
                   'org.kde.PlasmaShell.evaluateScript', script)

def add_dock(screen=None):
    require(DOCK_LAYOUT.is_file(), 'Установи пакет layan-glass-dock.')
    require(screen is None or (type(screen) is int and screen >= 0), 'Номер экрана начинается с 0.')
    script = f'var layanLanguage = "{language}";\nvar layanScreen = {json.dumps(screen)};\n' + DOCK_LAYOUT.read_text()
    result = plasma_script(script)
    require(result, 'Plasma не подтвердила создание панели.')
    return result

def dock_targets():
    # Read the live layout, including panels not yet written to appletsrc.
    # A migrated desktop copy must not steal the panel's settings action.
    widgets = json.loads(plasma_script("""
        (function () {
            function docks(containers) {
                var result = [];
                containers.forEach(function (c) {
                    if (c.screen < 0) return;
                    c.widgets().forEach(function (w) {
                        if (w.type === 'org.ndrco.layandock') result.push([c.screen, w.id]);
                    });
                });
                return result;
            }
            var targets = docks(panels());
            print(JSON.stringify(targets.length ? targets : docks(desktopsForActivity(currentActivity()))));
        })();
    """))
    return {tr('Экран {} · виджет №{}').format(screen,widget): widget for screen, widget in sorted(widgets)}

def configure_dock(widget):
    require(type(widget) is int and widget > 0, 'Неизвестный виджет Layan Dock.')
    result = command('qdbus6', 'org.kde.plasmashell', f'/org/ndrco/LayanDock/widget_{widget}',
                     'org.ndrco.LayanDock.configure')
    require(result == 'true', 'Этот виджет сейчас недоступен. Проверь, что его экран подключён.')

def activate(name):
    command('plasma-apply-desktoptheme',name)
    require(current()==name,'Plasma не подтвердила смену темы. Проверь «Стиль Plasma».')
    
def apply(o):
    ROOT.mkdir(parents=True,exist_ok=True)
    active=current()
    name='LayanStudioB' if active=='LayanStudioA' else 'LayanStudioA'
    dest=ROOT/name
    require(not dest.is_symlink() and (not dest.exists() or (dest/MARK).is_file()),'Каталог занят другой темой.')
    require(not any(p.is_symlink() for p in SRC.rglob('*')),'Обнаружены ссылки в исходной теме.')
    with tempfile.TemporaryDirectory(dir=ROOT,prefix='.layan-') as tmp:
        stage=Path(tmp)/'new'
        shutil.copytree(SRC,stage)
        render(stage,o)
        p=stage/'metadata.json'
        data=json.loads(p.read_text())
        data['KPlugin'].update(Id=name,Name='Layan Glass Studio '+name[-1],Version='1.7.'+str(uuid.uuid4().int%100000000))
        p.write_text(json.dumps(data,indent=2))
        (stage/MARK).write_text(json.dumps(o))
        old=Path(tmp)/'previous'
        if dest.exists(): dest.rename(old)
        try: stage.rename(dest)
        except Exception:
            if old.exists(): old.rename(dest)
            raise
        try:
            activate(name)
        except Exception:
            if current()!=name:
                dest.rename(stage)
                if old.exists(): old.rename(dest)
            raise
    return name

try:
    from PyQt6.QtWidgets import *
    from PyQt6.QtGui import QColor,QPainter,QLinearGradient,QPen,QIcon
    from PyQt6.QtCore import Qt,QRectF,QSettings,QStandardPaths,QFileSystemWatcher,QTranslator,QLibraryInfo
except ImportError:
    from PySide6.QtWidgets import *
    from PySide6.QtGui import QColor,QPainter,QLinearGradient,QPen,QIcon
    from PySide6.QtCore import Qt,QRectF,QSettings,QStandardPaths,QFileSystemWatcher,QTranslator,QLibraryInfo

ENGLISH = {
    'О программе': 'About',
    'Разработка и интеграция — ndrco': 'Development and integration by ndrco',
    'ИИ-помощник в разработке и тестировании — Codex (OpenAI)': 'AI assistance with development and testing by Codex (OpenAI)',
    'Прозрачность верхней панели': 'Top panel transparency',
    'Прозрачность дока': 'Dock transparency',
    'Прозрачность меню и всплывающих окон': 'Menu and popup transparency',
    'Яркость окантовки дока и меню': 'Dock and menu border brightness',
    'Радиус углов дока': 'Dock corner radius',
    'Длина активной полоски': 'Active indicator length',
    'Толщина активной полоски': 'Active indicator thickness',
    'Длина белых индикаторов': 'White indicator length',
    'Отступ индикаторов снизу': 'Indicator bottom margin',
    'Структура темы отличается от LayanGlass17': 'The theme structure differs from LayanGlass17.',
    'Ожидалось элементов {}, найдено {}. Проверь версию темы.': 'Expected {} elements, found {}. Check the theme version.',
    'Установи LayanGlass17 в {}': 'Install LayanGlass17 in {}',
    'Установи пакет layan-glass-dock.': 'Install the layan-glass-dock package.',
    'Номер экрана начинается с 0.': 'Screen numbers start at 0.',
    'Plasma не подтвердила создание панели.': 'Plasma did not confirm panel creation.',
    'Экран {} · виджет №{}': 'Screen {} · widget #{}',
    'Неизвестный виджет Layan Dock.': 'Unknown Layan Dock widget.',
    'Этот виджет сейчас недоступен. Проверь, что его экран подключён.': 'This widget is unavailable. Check that its screen is connected.',
    'Plasma не подтвердила смену темы. Проверь «Стиль Plasma».': 'Plasma did not confirm the theme change. Check Plasma Style.',
    'Каталог занят другой темой.': 'Another theme already uses this directory.',
    'Обнаружены ссылки в исходной теме.': 'The source theme contains symbolic links.',
    'Файл': 'File',
    'Правка': 'Edit',
    'Вид': 'View',
    'Отменить': 'Undo',
    'Повторить': 'Redo',
    'Копировать': 'Copy',
    'Язык': 'Language',
    'Эскиз  ·  Реальное размытие зависит от KWin': 'Preview  ·  Actual blur depends on KWin',
    'Цвет активной полоски': 'Active indicator color',
    'Как в меню': 'Match menu',
    'Настроить Layan Dock…': 'Configure Layan Dock…',
    'Открыть настройки виджета «Layan Dock» в Plasma': 'Open the Layan Dock widget settings in Plasma',
    'Добавить док': 'Add Dock',
    'Создать нижнюю панель и скопировать настройки Layan Dock с рабочего стола': 'Create a bottom panel and copy the desktop widget settings',
    'Исходная тема': 'Original theme',
    'Сбросить значения': 'Reset values',
    'Применить': 'Apply',
    'Конфигуратор Layan Glass': 'Layan Glass Configurator',
    'Экран {}': 'Screen {}',
    'Выбери экран': 'Choose a screen',
    'Не удалось добавить док': 'Could not add Dock',
    'Виджет Layan Dock не найден. Нажми «Добавить док», чтобы создать панель.': 'Layan Dock was not found. Click Add Dock to create a panel.',
    'Настроить Layan Dock': 'Configure Layan Dock',
    'Выбери док': 'Choose a dock',
    'Открыты настройки Layan Dock · ': 'Opened Layan Dock settings · ',
    'Не удалось открыть настройки Layan Dock': 'Could not open Layan Dock settings',
    'После обновления виджета выйди из сеанса Plasma и войди снова.\n\n': 'After updating the widget, log out of Plasma and back in.\n\n',
    'Активная тема — ': 'Active theme — ',
    '  ·  Изменения вступят в силу после применения.': '  ·  Changes take effect when you click Apply.',
    'Цвет активного приложения': 'Active application color',
    'Включена исходная LayanGlass17. Эскиз показывает предлагаемые изменения.': 'Restored LayanGlass17. The preview shows the proposed changes.',
    'Применено · ': 'Applied · ',
    '   Для возврата нажми «Исходная тема».': '   Click Original theme to undo.',
    'Не удалось переключить тему': 'Could not switch themes',
}

preferences = Path(QStandardPaths.writableLocation(
    QStandardPaths.StandardLocation.GenericConfigLocation)) / 'layan-glass.ini'

def read_language():
    settings = QSettings(str(preferences), QSettings.Format.IniFormat)
    settings.sync()
    return 'en' if settings.value('language') == 'en' else 'ru'

language = read_language()

def tr(text):
    return ENGLISH.get(text, text) if language == 'en' else text

class Preview(QWidget):
    def __init__(self):
        super().__init__()
        self.setFixedHeight(148)
        self.o=DEFAULT
    def paintEvent(self,event):
        o=self.o
        p=QPainter(self)
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        w=self.width()
        grad=QLinearGradient(0,0,w,100)
        for t,c in [(0,'#383556'),(.34,'#80768b'),(.63,'#43415b'),(1,'#898782')]:
            grad.setColorAt(t,QColor(c))
        p.fillRect(self.rect(),grad)
        def box(x,y,a,b,r,c,opacity=1,edge=False):
            col=QColor(c)
            col.setAlphaF(opacity)
            p.setBrush(col)
            p.setPen(QPen(QColor(255,255,255,round(o['rim']*.86)),1) if edge else Qt.PenStyle.NoPen)
            p.drawRoundedRect(QRectF(x,y,a,b),r,r)
        def label(x,y,t):
            p.setPen(QColor('white'))
            p.drawText(int(x),int(y),tr(t))
        box(0,0,w,33,0,'#31313a',1-o['top']/100)
        box(70,3,78,27,6,MENU)
        label(15,22,'Файл');label(82,22,'Правка');label(162,22,'Вид');label(w-63,22,'21:30')
        box(9,39,132,97,14,'#31313a',1-o['menu']/100,True)
        for i,t in enumerate(['Отменить','Повторить','Копировать']):label(22,63+28*i,t)
        x=(w+140)/2-146
        box(x,69,292,67,o['radius'],'#31313a',1-o['dock']/100,True)
        for i,c in enumerate(['#ffbf49','#49aafe','#ff786c','#302e40','#6bcbbb']):
            cx=x+34+56*i
            box(cx-19,78,38,38,10,c)
            label(cx-5,102,['D','K','C','>','T'][i])
            if i==4:continue
            active=i==2
            a=o['length'] if active else o['normal']
            h=o['height'] if active else 3
            box(cx-a/2,134-o["gap"]-h/2,a,h,h/2,o['color'] if active else 'white')
        p.end()

class Window(QWidget):
    def __init__(self):
        super().__init__()
        self.translator = QTranslator(self)
        self.translator.load('qtbase_ru', QLibraryInfo.path(QLibraryInfo.LibraryPath.TranslationsPath))
        self.watcher = QFileSystemWatcher([str(preferences.parent)], self)
        self.watcher.directoryChanged.connect(self.reload_language)
        self.setWindowIcon(QIcon.fromTheme('layan-glass-configurator'))
        layout=QVBoxLayout(self)
        layout.setContentsMargins(20,14,20,16)
        language_row = QHBoxLayout()
        about = QPushButton(QIcon.fromTheme('help-about'), 'О программе')
        about.clicked.connect(self.about)
        language_row.addWidget(about)
        language_row.addStretch()
        language_row.addWidget(QLabel('Язык'))
        self.language_box = QComboBox()
        self.language_box.addItems(['Русский', 'English'])
        self.language_box.activated.connect(self.select_language)
        language_row.addWidget(self.language_box)
        layout.addLayout(language_row)
        self.preview=Preview()
        layout.addWidget(self.preview)
        layout.addWidget(QLabel('Эскиз  ·  Реальное размытие зависит от KWin'))
        grid=QGridLayout()
        grid.setColumnStretch(1,1)
        layout.addLayout(grid)
        self.boxes={}
        for i,(k,title,lo,hi,val,unit) in enumerate(OPTIONS):
            grid.addWidget(QLabel(title),i,0)
            slider=QSlider(Qt.Orientation.Horizontal)
            slider.setMinimumWidth(145)
            precision=10 if k in ('top','dock','menu') else 1
            slider.setRange(lo*precision,hi*precision)
            box=QDoubleSpinBox()
            box.setRange(lo,hi)
            box.setDecimals(1 if precision==10 else 0)
            box.setSingleStep(.5 if precision==10 else 1)
            box.setSuffix(' '+unit if unit else '')
            box.setMinimumWidth(104)
            slider.valueChanged.connect(lambda v,b=box,f=precision:b.setValue(v/f))
            box.valueChanged.connect(lambda v,s=slider,f=precision:s.setValue(round(v*f)))
            box.valueChanged.connect(self.refresh)
            grid.addWidget(slider,i,1);grid.addWidget(box,i,2)
            self.boxes[k]=box
        self.pick=QPushButton()
        self.pick.clicked.connect(self.choose)
        grid.addWidget(QLabel('Цвет активной полоски'),len(OPTIONS),0)
        grid.addWidget(self.pick,len(OPTIONS),1)
        reset=QPushButton('Как в меню')
        reset.clicked.connect(lambda:self.setcolor(MENU))
        grid.addWidget(reset,len(OPTIONS),2)
        self.status=QLabel()
        self.status.setWordWrap(True)
        layout.addWidget(self.status)
        if DOCK_LAYOUT.is_file():
            dock_row=QHBoxLayout()
            layout.addLayout(dock_row)
            settings=QPushButton(QIcon.fromTheme('layan-glass-dock'),'Настроить Layan Dock…')
            settings.setToolTip('Открыть настройки виджета «Layan Dock» в Plasma')
            settings.clicked.connect(self.open_dock_settings)
            dock_row.addWidget(settings)
            dock=QPushButton(QIcon.fromTheme('list-add'),'Добавить док')
            dock.setToolTip('Создать нижнюю панель и скопировать настройки Layan Dock с рабочего стола')
            dock.clicked.connect(self.create_dock)
            dock_row.addWidget(dock)
            dock_row.addStretch()
        row=QHBoxLayout()
        layout.addLayout(row)
        for title,fn in [('Исходная тема',lambda:self.commit(True)),('Сбросить значения',lambda:self.fill(DEFAULT)),('Применить',lambda:self.commit(False))]:
            b=QPushButton(title)
            b.clicked.connect(fn)
            row.addWidget(b)
        b.setDefault(True)
        self.labels = [(w, w.text(), w.toolTip()) for w in
                       self.findChildren(QLabel) + self.findChildren(QPushButton)
                       if w is not self.status and w is not self.pick]
        self.translate_ui()
        self.resize(650,650)
        self.load()
    def about(self):
        QMessageBox.about(self, tr('О программе'), self.windowTitle() + '\n\n'
                          + tr('Разработка и интеграция — ndrco') + '\n'
                          + tr('ИИ-помощник в разработке и тестировании — Codex (OpenAI)')
                          + '\n\nhttps://github.com/ndrco/LayanGlass')

    def select_language(self, index):
        settings = QSettings(str(preferences), QSettings.Format.IniFormat)
        settings.setValue('language', ('ru', 'en')[index])
        settings.sync()
        self.reload_language()

    def reload_language(self):
        global language
        new = read_language()
        if new != language:
            language = new
            self.translate_ui()
            self.status.clear()

    def translate_ui(self):
        self.language_box.setCurrentIndex(int(language == 'en'))
        app = QApplication.instance()
        if language == 'ru':
            app.installTranslator(self.translator)
        else:
            app.removeTranslator(self.translator)
        self.setWindowTitle(tr('Конфигуратор Layan Glass') + ' 1.6.1')
        for widget, text, tip in self.labels:
            widget.setText(tr(text))
            if tip:
                widget.setToolTip(tr(tip))
        self.preview.update()

    def create_dock(self):
        try:
            # Plasma indices need not match Qt's screen list or KScreen output IDs.
            connectors = json.dumps([screen.name() for screen in QApplication.screens()])
            screens = json.loads(plasma_script("""
                (function(names) {
                    var result = [];
                    for (var i = 0; i < screenCount; ++i) {
                        var name = names.find(function(n) { return screenForConnector(n) === i; });
                        result.push([i, name || ""]);
                    }
                    print(JSON.stringify(result));
                })(%s);
            """ % connectors))
            target = None
            if len(screens) > 1:
                choices = {tr('Экран {}').format(i) + (' · ' + name if name else ''): i
                           for i, name in screens}
                choice, ok = QInputDialog.getItem(self, tr('Добавить док'), tr('Выбери экран'),
                                                  list(choices), 0, False)
                if not ok:
                    return
                target = choices[choice]
            self.status.setText(add_dock(target))
        except Exception as e:
            QMessageBox.warning(self,tr('Не удалось добавить док'),str(e))
    def open_dock_settings(self):
        try:
            targets=dock_targets()
            if not targets:
                self.status.setText(tr('Виджет Layan Dock не найден. Нажми «Добавить док», чтобы создать панель.'))
                return
            choice=next(iter(targets))
            if len(targets)>1:
                choice,ok=QInputDialog.getItem(self,tr('Настроить Layan Dock'),tr('Выбери док'),list(targets),0,False)
                if not ok: return
            configure_dock(targets[choice])
            self.status.setText(tr('Открыты настройки Layan Dock · ')+choice)
        except Exception as e:
            QMessageBox.warning(self,tr('Не удалось открыть настройки Layan Dock'),
                                tr('После обновления виджета выйди из сеанса Plasma и войди снова.\n\n')+str(e))
    def load(self):
        val=original()
        name=current()
        if name in ('LayanStudioA','LayanStudioB') and (ROOT/name/MARK).is_file():
            val.update(json.loads((ROOT/name/MARK).read_text()))
        self.fill(val)
        self.status.setText(tr('Активная тема — ')+name+tr('  ·  Изменения вступят в силу после применения.'))
    def fill(self,o):
        check(o)
        self.color=o['color']
        for k,b in self.boxes.items(): b.setValue(o[k])
        self.setcolor(self.color)
    def setcolor(self,c):
        self.color=c
        self.pick.setText(c)
        fg='black' if QColor(c).lightnessF()>.65 else 'white'
        self.pick.setStyleSheet(f'background-color:{c};color:{fg};border-radius:5px;padding:6px;')
        self.refresh()
    def choose(self):
        c=QColorDialog.getColor(QColor(self.color),self,tr('Цвет активного приложения'))
        if c.isValid(): self.setcolor(c.name().upper())
    def refresh(self,*args):
        if not hasattr(self,'color'):return
        self.preview.o={k:b.value() for k,b in self.boxes.items()}|{'color':self.color}
        self.preview.update()
    def commit(self,restore):
        try:
            if restore:
                activate(BASE)
                self.fill(original())
                self.status.setText(tr('Включена исходная LayanGlass17. Эскиз показывает предлагаемые изменения.'))
            else:
                name=apply(self.preview.o)
                self.status.setText(tr('Применено · ')+name+tr('   Для возврата нажми «Исходная тема».'))
        except Exception as e:
            QMessageBox.warning(self,tr('Не удалось переключить тему'),str(e))

if __name__=='__main__':
    app=QApplication(sys.argv)
    try: win=Window()
    except Exception as e:
        QMessageBox.critical(None,'Layan Glass',str(e))
        sys.exit(1)
    win.show()
    sys.exit(app.exec())
