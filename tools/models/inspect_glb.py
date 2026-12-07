# Task 28: what a Meshy fixed.glb holds - objects, meshes (triangles), the armature's
# bones (hands, spine, head and where they are), materials and their textures.
#   blender -b --factory-startup -P inspect_glb.py -- <glb>
import sys

import bpy

path = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
print("FILE", path)
for ob in bpy.context.scene.objects:
    line = f"OB {ob.name} type={ob.type} parent={ob.parent.name if ob.parent else '-'}"
    if ob.type == "MESH":
        me = ob.data
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        line += f" verts={len(me.vertices)} tris={tris} groups={len(ob.vertex_groups)} mats={[m.name for m in me.materials]}"
        xs = [ob.matrix_world @ v.co for v in me.vertices]
        lo = [min(p[i] for p in xs) for i in range(3)]
        hi = [max(p[i] for p in xs) for i in range(3)]
        line += f" box=({lo[0]:.2f},{lo[1]:.2f},{lo[2]:.2f})..({hi[0]:.2f},{hi[1]:.2f},{hi[2]:.2f})"
    print(line)
    if ob.type == "ARMATURE":
        for bone in ob.data.bones:
            if any(k in bone.name for k in ("Hand", "Spine", "Head", "Neck", "Hips", "ForeArm")) and "Thumb" not in bone.name and "Index" not in bone.name:
                head = ob.matrix_world @ bone.head_local
                tail = ob.matrix_world @ bone.tail_local
                print(f"  BONE {bone.name} head=({head.x:.3f},{head.y:.3f},{head.z:.3f}) tail=({tail.x:.3f},{tail.y:.3f},{tail.z:.3f})")
        print(f"  BONES {len(ob.data.bones)}")
for mat in bpy.data.materials:
    images = []
    if mat.use_nodes:
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image:
                link = node.outputs[0].links[0].to_socket.name if node.outputs[0].links else "-"
                images.append(f"{node.image.name}[{node.image.size[0]}x{node.image.size[1]}]->{link}")
    print(f"MAT {mat.name} {images}")
for action in bpy.data.actions:
    print(f"ACTION {action.name} frames={tuple(action.frame_range)}")
