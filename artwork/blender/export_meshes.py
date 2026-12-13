"""Re-export the centered mesh of each Blender object for Godot."""

from pathlib import Path

import bpy


output = Path(bpy.data.filepath).parent.parent / "meshes"
output.mkdir(exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for obj in bpy.context.scene.objects:
    if obj.type != "MESH":
        continue
    obj.select_set(True)
    # Layout offsets only arrange the parts for editing in Blender. Parts
    # such as the eyes and crest share their origin with the jade head.
    location = obj.location.copy()
    obj.location.zero()
    bpy.context.view_layer.update()
    bpy.ops.wm.obj_export(
        filepath=str(output / f"{obj.name}.obj"),
        export_selected_objects=True,
        export_materials=False,
        export_normals=True,
        forward_axis="NEGATIVE_Z",
        up_axis="Y",
    )
    obj.location = location
    obj.select_set(False)
