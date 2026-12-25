import bpy, os, sys, glob, json, shutil, subprocess

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "converted_assets")
TMP = os.path.join(ROOT, "_weapon_import_tmp")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)

def reset_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.materials, bpy.data.armatures, bpy.data.cameras, bpy.data.lights):
        for block in list(datablocks):
            if block.users == 0:
                datablocks.remove(block)

def export_glb(source, destination):
    ext = os.path.splitext(source)[1].lower()
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=source)
    else:
        reset_scene()
        if ext == ".fbx":
            bpy.ops.import_scene.fbx(filepath=source)
        elif ext == ".obj":
            bpy.ops.wm.obj_import(filepath=source)
        else:
            return False
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        print("SKIP no mesh:", source)
        return False
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=destination, export_format="GLB", use_selection=False)
    print("EXPORTED", destination, "mesh_objects=", len(meshes))
    return True

sources = [
    (os.path.join(ROOT, "AK47.blend"), "AK47_visual.glb"),
    (os.path.join(ROOT, "Missouri2.fbx"), "Missouri2.glb"),
    (os.path.join(ROOT, "f104starfighterexport.fbx"), "F104_starfighter.glb"),
    (os.path.join(ROOT, "ORCA_4.5GEN_JET.fbx"), "ORCA_fighter_jet.glb"),
]

def convert_archive(archive_name, output_name, preferred_exts):
    archive = os.path.join(ROOT, archive_name)
    if not os.path.isfile(archive):
        return
    extract_dir = os.path.join(TMP, os.path.splitext(archive_name)[0].replace(" ", "_"))
    os.makedirs(extract_dir, exist_ok=True)
    try:
        subprocess.run(["7z", "x", "-y", "-o" + extract_dir, archive], check=True,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        candidates = []
        for ext in preferred_exts:
            candidates.extend(glob.glob(os.path.join(extract_dir, "**", "*" + ext), recursive=True))
        if candidates:
            source = sorted(candidates, key=lambda p: (preferred_exts.index(os.path.splitext(p)[1].lower()), len(p)))[0]
            export_glb(source, os.path.join(OUT, output_name))
        else:
            print("ARCHIVE has no supported model:", archive_name)
    except Exception as exc:
        print("ARCHIVE conversion failed:", archive_name, repr(exc))

for source, name in sources:
    if os.path.isfile(source):
        try:
            export_glb(source, os.path.join(OUT, name))
        except Exception as exc:
            print("FAILED", source, repr(exc))

# User-uploaded bundles: convert only the visual meshes; no weapon operation or projectile logic.
convert_archive("Range+Rover+Sports+2018+(.FBX).zip", "Range_Rover_Sport_2018.glb", [".fbx", ".obj"])
convert_archive("V-07_Armored_Vehicle_obj.zip", "V07_Armored_Vehicle.glb", [".obj", ".fbx"])
convert_archive("RPG-7_fbx.rar", "RPG7_visual.glb", [".fbx", ".obj"])
for source, name in sources:
    if os.path.isfile(source):
        try:
            export_glb(source, os.path.join(OUT, name))
        except Exception as exc:
            print("FAILED", source, repr(exc))

rar = os.path.join(ROOT, "Glock17.rar")
if os.path.isfile(rar):
    extract_dir = os.path.join(TMP, "glock")
    os.makedirs(extract_dir, exist_ok=True)
    try:
        subprocess.run(["7z", "x", "-y", "-o" + extract_dir, rar], check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        candidates = []
        for ext in ("*.blend", "*.fbx", "*.obj"):
            candidates.extend(glob.glob(os.path.join(extract_dir, "**", ext), recursive=True))
        if candidates:
            source = sorted(candidates, key=lambda p: (os.path.splitext(p)[1].lower() != ".blend", len(p)))[0]
            export_glb(source, os.path.join(OUT, "Glock17_visual.glb"))
        else:
            print("GLOCK archive extracted but no Blender/FBX/OBJ source was found.")
    except Exception as exc:
        print("GLOCK extraction/conversion failed:", repr(exc))

# Record a deterministic inventory of conversion outputs for the next integration pass.
inventory = []
for path in sorted(glob.glob(os.path.join(OUT, "*.glb"))):
    inventory.append({"file": os.path.basename(path), "bytes": os.path.getsize(path)})
with open(os.path.join(OUT, "conversion_inventory.json"), "w", encoding="utf-8") as f:
    json.dump(inventory, f, indent=2)
print("CONVERSION INVENTORY", json.dumps(inventory))
