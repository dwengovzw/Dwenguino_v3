#!/bin/bash
# JLCPCB export: gerbers + drill zip, BOM and CPL built from the PCB (PCB reference names), CPL fixes for J2, BUS, J10, J11, JP1, UART.
# usage: scripts/jlc_export.sh [output dir]   (run from the project directory; default production/jlcpcb-motor-current)
set -e
O=${1:-production/jlcpcb-motor-current}
export O
rm -rf $O/gerber $O/*.zip && mkdir -p $O/gerber
kicad-cli pcb export gerbers --layers F.Cu,In1.Cu,In2.Cu,B.Cu,F.Paste,B.Paste,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,Edge.Cuts \
  --use-drill-file-origin --subtract-soldermask --no-netlist -o $O/gerber/ dwenguino_v3.kicad_pcb >/dev/null 2>&1
kicad-cli pcb export drill --format excellon --excellon-units mm --drill-origin plot -o $O/gerber/ dwenguino_v3.kicad_pcb >/dev/null 2>&1
kicad-cli pcb export pos --format csv --units mm --side both --use-drill-file-origin -o $O/pos.csv dwenguino_v3.kicad_pcb >/dev/null 2>&1
python3 - 2>&1 <<'EOF' | grep -v assert
import pcbnew, csv, collections
import os
O = os.environ['O'].rstrip('/') + '/'
b = pcbnew.LoadBoard('dwenguino_v3.kicad_pcb')
pos = {r['Ref']: r for r in csv.DictReader(open(O + 'pos.csv'))}
groups = collections.OrderedDict(); cpl = []
# ref -> JLC rotation override (None = keep KiCad rotation). BUS model is 180 deg from KiCad, 1-row headers/sockets
# have their pins along X at 0 deg in the JLC library.
PADCENTRE = {'BUS': 90.0, 'J10': None, 'J11': None, 'JP1': 90.0, 'UART': 0.0}
for fp in sorted(b.GetFootprints(), key=lambda f: (f.GetReference()[0], f.GetReference())):
    ref = fp.GetReference(); lc = fp.GetFieldText('LCSC').strip() if fp.HasField('LCSC') else ''
    if fp.IsDNP() or fp.IsExcludedFromBOM() or not lc:
        continue
    groups.setdefault((fp.GetValue(), fp.GetFPID().GetLibItemName().wx_str(), lc), []).append(ref)
    p = pos[ref]
    x, y, rot = float(p['PosX']), float(p['PosY']), float(p['Rot'])
    if ref == 'J2':
        # MA02-2W footprint origin is pin 4 and pins point up; JLC's model is centred on the pin field,
        # pins pointing down at 0 deg: centre of the 4 pads, rotation 270
        x, y, rot = 108.4962, -81.9055, 270.0
    if ref in PADCENTRE:
        # footprint origin is pin 1 (or off-centre); JLC models are centred on the pad field
        pp = [q for q in fp.Pads() if q.GetNumber()]
        x = sum(q.GetX() for q in pp) / len(pp) / 1e6; y = -sum(q.GetY() for q in pp) / len(pp) / 1e6
        rot = PADCENTRE[ref] if PADCENTRE[ref] is not None else rot
    cpl.append([ref, f"{x:.4f}mm", f"{y:.4f}mm", 'Top' if p['Side'] == 'top' else 'Bottom', f"{rot:.1f}"])
with open(O + 'BOM-JLCPCB.csv', 'w', newline='') as f:
    w = csv.writer(f); w.writerow(['Comment', 'Designator', 'Footprint', 'LCSC Part #'])
    for (v, fpn, lc), refs in groups.items():
        w.writerow([v, ','.join(refs), fpn, lc])
with open(O + 'CPL-JLCPCB.csv', 'w', newline='') as f:
    w = csv.writer(f); w.writerow(['Designator', 'Mid X', 'Mid Y', 'Layer', 'Rotation']); w.writerows(cpl)
print(len(groups), 'BOM lines,', len(cpl), 'placements')
EOF
(cd $O/gerber && zip -q ../dwenguino_v3_gerbers.zip *.g* *.drl -x '*.gbrjob') && unzip -l $O/dwenguino_v3_gerbers.zip | tail -1
# CE / RoHS order options (see CE_NOTES.md): these are not in the files, set them on the JLC order page
echo "JLC order: surface finish LeadFree HASL or ENIG (RoHS); Remove Order Number = Specify a location (prints the batch code at 'JLCJLCJLCJLC' on the back)"
