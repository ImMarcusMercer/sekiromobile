"""Refresh packed images only in this task's generated, marked editable sources."""
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / 'art_sources/blender_work/maps_pass2'
assert bpy.context.scene.get('automation_service'), 'Use marked disposable Blender worker'
paths = sorted(SOURCES.glob('*.blend'))
assert len(paths) == 20
for path in paths:
    assert path.resolve().parent == SOURCES.resolve()
    bpy.ops.wm.open_mainfile(filepath=str(path))
    assert bpy.context.scene.get('automation_service') and bpy.context.scene.get('pass2_module') == path.stem
    bpy.context.preferences.filepaths.save_version = 0
    count = 0
    for image in bpy.data.images:
        source = Path(bpy.path.abspath(image.filepath))
        if source.is_file():
            image.reload()
            count += 1
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(path))
    print('PASS packed source refresh', path.name, count, flush=True)
