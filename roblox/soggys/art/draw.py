"""Draws pictures of the models with Blender, lit like the game, to check how they look."""
import math
import os

import addon_utils
import bpy
import numpy as np

from kit import to_blender


def linear(c):
    c = np.asarray(c, float) / 255
    return np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)


def material(name):
    key = "m_" + name
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    col = nt.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    nt.links.new(col.outputs[0], bsdf.inputs["Base Color"])
    rough = {"SmoothPlastic": 0.32, "Fabric": 0.95, "Metal": 0.45, "CorrodedMetal": 0.7, "CeramicTiles": 0.25, "Neon": 1}.get(name, 0.8)
    bsdf.inputs["Roughness"].default_value = rough
    if name in ("Metal", "CorrodedMetal"):
        bsdf.inputs["Metallic"].default_value = 0.5
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    side, clear, pick2 = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeBsdfTransparent"), nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(side.outputs["Backfacing"], pick2.inputs[0])
    nt.links.new(bsdf.outputs[0], pick2.inputs[1])
    nt.links.new(clear.outputs[0], pick2.inputs[2])
    nt.links.new(pick2.outputs[0], out.inputs["Surface"])
    if name == "Neon":
        nt.links.new(col.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 6
        return mat
    # a stand-in for Roblox's own surface textures
    coord = nt.nodes.new("ShaderNodeTexCoord")
    bump = nt.nodes.new("ShaderNodeBump")
    if name == "CeramicTiles":
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        brick = nt.nodes.new("ShaderNodeTexBrick")
        brick.offset = 0
        for k, val in (("Scale", 1.0), ("Mortar Size", 0.035), ("Brick Width", 1.0), ("Row Height", 1.0)):
            brick.inputs[k].default_value = val
        brick.inputs["Color1"].default_value = brick.inputs["Color2"].default_value = (1, 1, 1, 1)
        brick.inputs["Mortar"].default_value = (0.25, 0.25, 0.25, 1)
        # use the floor or the wall direction, whichever the surface faces
        sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        nrm = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(coord.outputs["Object"], sep.inputs[0])
        nt.links.new(geo.outputs["Normal"], nrm.inputs[0])
        up = nt.nodes.new("ShaderNodeMath"); up.operation = "ABSOLUTE"
        nt.links.new(nrm.outputs[2], up.inputs[0])
        gt = nt.nodes.new("ShaderNodeMath"); gt.operation = "GREATER_THAN"; gt.inputs[1].default_value = 0.6
        nt.links.new(up.outputs[0], gt.inputs[0])
        add = nt.nodes.new("ShaderNodeMath"); add.operation = "ADD"
        nt.links.new(sep.outputs[0], add.inputs[0]); nt.links.new(sep.outputs[1], add.inputs[1])
        floor, wall = nt.nodes.new("ShaderNodeCombineXYZ"), nt.nodes.new("ShaderNodeCombineXYZ")
        nt.links.new(sep.outputs[0], floor.inputs[0]); nt.links.new(sep.outputs[1], floor.inputs[1])
        nt.links.new(add.outputs[0], wall.inputs[0]); nt.links.new(sep.outputs[2], wall.inputs[1])
        pick = nt.nodes.new("ShaderNodeMix"); pick.data_type = "VECTOR"
        nt.links.new(gt.outputs[0], pick.inputs[0]); nt.links.new(wall.outputs[0], pick.inputs[4]); nt.links.new(floor.outputs[0], pick.inputs[5])
        nt.links.new(pick.outputs[1], brick.inputs["Vector"])
        mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs[0].default_value = 1
        nt.links.new(col.outputs[0], mul.inputs[6]); nt.links.new(brick.outputs[0], mul.inputs[7])
        nt.links.new(mul.outputs[2], bsdf.inputs["Base Color"])
        nt.links.new(brick.outputs[1], bump.inputs["Height"])
        bump.invert = True
        bump.inputs["Strength"].default_value = 0.4
    else:
        tex = nt.nodes.new("ShaderNodeTexNoise")
        tex.inputs["Scale"].default_value = {"Fabric": 9, "Concrete": 3, "SmoothPlastic": 1.5}.get(name, 4)
        tex.inputs["Detail"].default_value = 8
        nt.links.new(coord.outputs["Object"], tex.inputs["Vector"])
        nt.links.new(tex.outputs[0], bump.inputs["Height"])
        bump.inputs["Strength"].default_value = {"Fabric": 0.55, "Concrete": 0.4, "SmoothPlastic": 0.05}.get(name, 0.25)
        bump.inputs["Distance"].default_value = 0.12
    nt.links.new(bump.outputs[0], bsdf.inputs["Normal"])
    return mat


def place(name, arrays, mat, r=None, at=(0, 0, 0)):
    v, f, c = arrays
    v = v @ (np.eye(3) if r is None else r).T + np.asarray(at)
    me = bpy.data.meshes.new(name)
    me.from_pydata(to_blender(v).tolist(), [], f.tolist())
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    rgba = np.concatenate([linear(c), np.ones((len(c), 1))], 1)
    attr.data.foreach_set("color", rgba.astype(np.float32).ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.materials.append(material(mat))
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    return obj


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable("cycles")


def light(kind, at, color, power, size=0.5, aim_at=None, angle=60, blend=0.5):
    data = bpy.data.lights.new("l", kind)
    data.color, data.energy = linear(color), power
    if kind == "SPOT":
        data.spot_size, data.spot_blend = math.radians(angle), blend
    if kind != "SUN":
        data.shadow_soft_size = size
    obj = bpy.data.objects.new("l", data)
    at = to_blender([at])[0]
    obj.location = at
    if aim_at is not None:
        from mathutils import Vector
        obj.rotation_euler = (Vector(to_blender([aim_at])[0]) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(obj)


def fog(density, color, low, high):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    a, b = to_blender([low])[0], to_blender([high])[0]
    o.location, o.scale = (a + b) / 2, np.abs(b - a)
    mat = bpy.data.materials.new("fog")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out, vol = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeVolumeScatter")
    vol.inputs["Density"].default_value, vol.inputs["Anisotropy"].default_value = density, 0.35
    vol.inputs["Color"].default_value = (*linear(color), 1)
    nt.links.new(vol.outputs[0], out.inputs["Volume"])
    o.data.materials.append(mat)


def shoot(path, eye, at, fov=50, size=(1280, 720), samples=48, sky=(10, 14, 24), sky_power=1.0, exposure=0.0, up=None):
    from mathutils import Vector
    scene = bpy.context.scene
    cam = bpy.data.cameras.new("c")
    cam.angle = math.radians(fov)
    cam.clip_end = 2000
    obj = bpy.data.objects.new("c", cam)
    e, t = Vector(to_blender([eye])[0]), Vector(to_blender([at])[0])
    obj.location, obj.rotation_euler = e, (t - e).to_track_quat("-Z", "Y").to_euler()
    if up is not None:  # a tilted head
        from mathutils import Matrix
        back = np.array(e - t) / np.linalg.norm(np.array(e - t))
        top = to_blender([up])[0]
        obj.rotation_euler = Matrix(np.stack([np.cross(top, back), top, back], 1).tolist()).to_euler()
    bpy.context.collection.objects.link(obj)
    scene.camera = obj
    world = scene.world or bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (*linear(sky), 1), sky_power
    scene.render.engine = "CYCLES"
    scene.cycles.samples, scene.cycles.use_denoising = samples, True
    scene.cycles.max_bounces, scene.cycles.volume_bounces = 5, 0
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.view_settings.view_transform, scene.view_settings.exposure = "AgX", exposure
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = os.path.abspath(path)
    bpy.ops.render.render(write_still=True)
