import bpy
import os
import sys
import glob
import json
import shutil
import subprocess
import hashlib
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "converted_assets")
TMP = os.path.join(ROOT, "_asset_conversion_tmp")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)

MODEL_EXTS = {".blend", ".fbx", ".obj", ".dae", ".stl", ".ply", ".gltf"}
ARCHIVE_EXTS = {".zip", ".rar", ".7z"}
results = []
used_names = set()

def safe_name(value):
    value = os.path.splitext(os.path.basename(value))[0]
    value = re.sub(r"[^A-Za-z0-9._-]+", "_", value).strip("._-")
    return value or "asset"

def unique_output(source_key):
    base = safe_name(source_key.replace(os.sep, "__"))
    candidate = base + ".glb"
    if candidate.lower() in used_names:
        digest = hashlib.sha1(source_key.encode("utf-8", "replace")).hexdigest()[:8]
        candidate = base + "_" + digest + ".glb"
    used_names.add(candidate.lower())
    return os.path.join(OUT, candidate)

def reset_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.materials, bpy.data.armatures,
                       bpy.data.cameras, bpy.data.lights, bpy.data.actions):
        for block in list(datablocks):
            if block.users == 0:
                datablocks.remove(block)

def import_source(source):
    ext = os.path.splitext(source)[1].lower()
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=source)
        return
    reset_scene()
    if ext == ".fbx":
        # Blender 5.x exposes the FBX importer under bpy.ops.wm;
        # older Blender releases use bpy.ops.import_scene.
        if hasattr(bpy.ops.wm, "fbx_import"):
            bpy.ops.wm.fbx_import(filepath=source)
        else:
            bpy.ops.import_scene.fbx(filepath=source)
    elif ext == ".obj":
        if hasattr(bpy.ops.wm, "obj_import"):
            bpy.ops.wm.obj_import(filepath=source)
        else:
            bpy.ops.import_scene.obj(filepath=source)
    elif ext == ".glb":
        bpy.ops.import_scene.gltf(filepath=source)
    elif ext == ".gltf":
        bpy.ops.import_scene.gltf(filepath=source)
    elif ext == ".dae":
        bpy.ops.wm.collada_import(filepath=source)
    elif ext == ".stl":
        if hasattr(bpy.ops.wm, "stl_import"):
            bpy.ops.wm.stl_import(filepath=source)
        else:
            bpy.ops.import_mesh.stl(filepath=source)
    elif ext == ".ply":
        if hasattr(bpy.ops.wm, "ply_import"):
            bpy.ops.wm.ply_import(filepath=source)
        else:
            bpy.ops.import_mesh.ply(filepath=source)
    else:
        raise RuntimeError("Unsupported source extension: " + ext)

def convert_one(source, source_key):
    destination = unique_output(source_key)
    try:
        import_source(source)
        objects = list(bpy.context.scene.objects)
        meshes = [o for o in objects if o.type == "MESH"]
        if not meshes:
            raise RuntimeError("No mesh objects found in source")
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(
            filepath=destination,
            export_format="GLB",
            use_selection=False,
            export_animations=True,
            export_image_format="AUTO"
        )
        size = os.path.getsize(destination)
        if size < 20:
            raise RuntimeError("Exported GLB is unexpectedly small")
        results.append({
            "source": source_key,
            "file": os.path.basename(destination),
            "status": "converted",
            "bytes": size,
            "mesh_objects": len(meshes)
        })
        print("CONVERTED", source_key, "->", destination, "meshes=", len(meshes))
    except Exception as exc:
        if os.path.exists(destination):
            os.remove(destination)
        results.append({"source": source_key, "status": "failed", "error": repr(exc)})
        print("FAILED", source_key, repr(exc))

def extract_archive(archive):
    archive_key = os.path.relpath(archive, ROOT)
    folder = safe_name(archive_key) + "_" + hashlib.sha1(archive_key.encode()).hexdigest()[:8]
    extract_dir = os.path.join(TMP, folder)
    os.makedirs(extract_dir, exist_ok=True)
    try:
        subprocess.run(
            ["7z", "x", "-y", "-o" + extract_dir, archive],
            check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True
        )
    except Exception as exc:
        results.append({"source": archive_key, "status": "archive_failed", "error": repr(exc)})
        print("ARCHIVE FAILED", archive_key, repr(exc))
        return
    candidates = []
    for root, _, names in os.walk(extract_dir):
        for name in names:
            if os.path.splitext(name)[1].lower() in MODEL_EXTS:
                candidates.append(os.path.join(root, name))
    candidates.sort()
    if not candidates:
        results.append({"source": archive_key, "status": "no_supported_3d_source"})
        print("NO SUPPORTED 3D SOURCE", archive_key)
        return
    for source in candidates:
        relative = os.path.relpath(source, extract_dir)
        convert_one(source, archive_key + "__" + relative)

# Scan all repository folders for loose 3D sources and archives, excluding
# generated output, temporary extraction data, and Git internals.
for current, dirs, names in os.walk(ROOT):
    dirs[:] = sorted(d for d in dirs if d not in {
        ".git", ".godot", "converted_assets", "_asset_conversion_tmp"
    })
    for name in sorted(names):
        source = os.path.join(current, name)
        ext = os.path.splitext(name)[1].lower()
        relative = os.path.relpath(source, ROOT)
        if ext == ".glb":
            results.append({"source": relative, "status": "already_glb"})
        elif ext in MODEL_EXTS:
            convert_one(source, relative)
        elif ext in ARCHIVE_EXTS:
            extract_archive(source)

# Include a complete inventory, including failures and unsupported archive contents.
inventory_path = os.path.join(OUT, "conversion_inventory.json")
with open(inventory_path, "w", encoding="utf-8") as handle:
    json.dump(results, handle, indent=2, ensure_ascii=False)

converted = sum(1 for item in results if item.get("status") == "converted")
failed = sum(1 for item in results if item.get("status") in {"failed", "archive_failed"})
skipped = len(results) - converted - failed
print("CONVERSION SUMMARY", json.dumps({
    "converted": converted,
    "failed": failed,
    "skipped_or_no_supported_source": skipped,
    "inventory": inventory_path
}, ensure_ascii=False))
