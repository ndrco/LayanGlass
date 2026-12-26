"""Validate the static VioletGlass15 Aurorae decoration assets."""
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

theme = Path(sys.argv[1] if len(sys.argv) > 1 else 'VioletGlass15')
assert (theme / 'COPYING').is_file()
metadata = (theme / 'metadata.desktop').read_text()
assert 'X-KDE-PluginInfo-Name=VioletGlass15' in metadata
config = (theme / 'VioletGlass15rc').read_text()
assert 'ButtonWidth=38' in config and 'ButtonHeight=24' in config

for name in ('close', 'minimize', 'maximize', 'restore', 'keepabove', 'keepbelow', 'decoration'):
    ET.parse(theme / f'{name}.svg')

states = ('active', 'inactive', 'hover', 'hover-inactive', 'pressed',
          'pressed-inactive', 'deactivated', 'deactivated-inactive')
for name in ('keepabove', 'keepbelow'):
    root = ET.parse(theme / f'{name}.svg').getroot()
    assert root.attrib['viewBox'] == '0 0 320 24'
    for index, state in enumerate(states):
        group = root.find(f'./*[@id="{state}-center"]')
        assert group is not None, (name, state)
        assert group.attrib['transform'] == f'translate({40 * index} 0)'
        background, glyph = group
        assert background.attrib['width'] == '38'
        assert background.attrib['height'] == '24'
        assert background.attrib['rx'] == '4'
        assert glyph.attrib['stroke-width'] == '1.25'
        if state.startswith('pressed'):
            assert background.attrib['fill'] == '#8054c4'
            assert float(background.attrib['opacity']) > 0
print('VioletGlass15: SVG structure and all button states OK')
