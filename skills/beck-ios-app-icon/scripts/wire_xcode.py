#!/usr/bin/env python3
"""Wire a built .icon bundle into an Xcode app target.

Usage:
    wire_xcode.py --project path/App.xcodeproj --icon out/AppIcon.icon [--target App]
                  [--dest path/to/App/sources/folder] [--alternate] [--dry-run]

What it does:
  1. Copies NAME.icon into the target's source folder (next to its asset catalog by
     default; where the target already references NAME.icon, over that copy).
  2. Classic groups: adds PBXFileReference (folder.iconcomposer.icon), PBXBuildFile and a
     Resources build phase entry, per target. Synchronized folders (Xcode 16+): copying
     is enough.
  3. Primary icon: sets ASSETCATALOG_COMPILER_APPICON_NAME = NAME on the target's configs.
     --alternate: appends NAME to ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES instead.
  4. If Assets.xcassets holds NAME.appiconset, moves it to <project dir>/.icon-backup/
     so the asset name is not defined twice.

XcodeGen projects (project.yml next to the .xcodeproj) are refused: the .xcodeproj is
regenerated, so edit project.yml instead (see references/xcode-integration.md).
"""
import argparse
import hashlib
import os
import re
import shutil
import sys
import time


def new_id(seed):
    return hashlib.md5(f"{seed}{time.time_ns()}".encode()).hexdigest()[:24].upper()


OBJECT = re.compile(
    r"^\t\t([0-9A-F]{24}) (?:/\* (?:(?!\*/).)*\*/ )?= \{(?:(isa = [^\n]*)\};$|\n(.*?)^\t\t\};$)",
    re.M | re.S)


def parse_objects(text):
    """{id: body} for every object in the project file."""
    return {m.group(1): m.group(2) or m.group(3) for m in OBJECT.finditer(text)}


def field(body, key):
    m = re.search(rf"(?<![\w]){key} = (\"(?:[^\"\\]|\\.)*\"|[^;\n]*);", body)
    if not m:
        return None
    v = m.group(1)
    return v[1:-1].replace('\\"', '"') if v.startswith('"') else v


def ids_in(body, key):
    m = re.search(rf"(?<![\w]){key} = \((.*?)\);", body, re.S)
    return re.findall(r"([0-9A-F]{24})", m.group(1)) if m else []


def isa(body):
    return field(body, "isa")


def resolve(objs, proj_dir, oid):
    """Absolute on-disk path of a group or file reference."""
    body = objs.get(oid, "")
    path = field(body, "path") or ""
    tree = field(body, "sourceTree")
    if tree == "<absolute>":
        return path
    if tree == "SOURCE_ROOT":
        return os.path.normpath(os.path.join(proj_dir, path))
    parent = next((k for k, b in objs.items() if oid in ids_in(b, "children")), None)
    base = resolve(objs, proj_dir, parent) if parent else proj_dir
    return os.path.normpath(os.path.join(base, path))


def app_target(objs, wanted):
    targets = [(i, field(b, "name"), field(b, "productType") or "", b)
               for i, b in objs.items() if isa(b) == "PBXNativeTarget"]
    if wanted:
        for t in targets:
            if t[1] == wanted:
                return t
        sys.exit(f"target {wanted!r} not found; have: {[t[1] for t in targets]}")
    apps = [t for t in targets if t[2] == "com.apple.product-type.application"]
    if len(apps) != 1:
        sys.exit(f"pick --target; app targets: {[t[1] for t in apps] or [t[1] for t in targets]}")
    return apps[0]


def set_build_setting(text, target_body, key, value, append=False):
    objs = parse_objects(text)
    cfg_list = field(target_body, "buildConfigurationList").split()[0]
    for cid in ids_in(objs[cfg_list], "buildConfigurations"):
        m = re.search(rf"(^\t\t{cid} (?:/\* .*? \*/ )?= \{{.*?buildSettings = \{{)(.*?)(\n\t\t\t\}};)",
                      text, re.S | re.M)
        settings = m.group(2)
        km = re.search(rf"\n(\t+){key} = (.*?);", settings, re.S)
        if append:
            cur = km.group(2) if km else ""
            if cur.startswith("("):  # array form
                flat = [x.strip().strip('"') for x in cur.strip("()").split(",") if x.strip()]
            else:
                if len(cur) > 1 and cur[0] == cur[-1] == '"':
                    cur = cur[1:-1]  # one outer quote only: inner names may end in \"
                names = re.findall(r'\\"(.*?)\\"|(\S+)', cur)
                flat = [a or b for a, b in names]
            if value not in flat:
                flat.append(value)
            quoted = " ".join(f'\\"{n}\\"' if " " in n else n for n in flat)
            line = f'{key} = "{quoted}";'
        else:
            line = f"{key} = {fmt(value)};"
        if km:
            new = settings.replace(km.group(0), f"\n{km.group(1)}{line}")
        else:
            new = settings + f"\n\t\t\t\t{line}"
        inc = "ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS"
        if append:
            new = re.sub(rf"({inc} = )NO;", r"\1YES;", new)
            if inc not in new:
                new += f"\n\t\t\t\t{inc} = YES;"
        text = text[:m.start()] + m.group(1) + new + m.group(3) + text[m.end():]
    return text


def fmt(v):
    return v if re.fullmatch(r"[A-Za-z0-9_./]+", v) else f'"{v}"'


def add_object(text, section, line):
    end = f"/* End {section} section */"
    if end in text:
        return text.replace(end, f"{line}\n{end}", 1)
    return text.replace("objects = {\n", f"objects = {{\n\n/* Begin {section} section */\n{line}\n{end}\n", 1)


def find_assets_dir(proj_dir, target_name):
    best = None
    for root, dirs, _ in os.walk(proj_dir):
        dirs[:] = [d for d in dirs if d not in ("build", "DerivedData", "Pods", "node_modules", ".git",
                                                ".icon-backup")
                   and not d.endswith((".xcodeproj", ".icon", ".appiconset"))]
        for d in list(dirs):
            if d.endswith(".xcassets"):
                p = os.path.join(root, d)
                parts = os.path.relpath(p, proj_dir).split(os.sep)
                score = (target_name in parts, d == "Assets.xcassets", -p.count(os.sep))
                if best is None or score > best[0]:
                    best = (score, p)
                dirs.remove(d)
    return best[1] if best else None


def inside(path, folder):
    return os.path.commonpath([path, folder]) == folder


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--project", required=True)
    ap.add_argument("--icon", required=True)
    ap.add_argument("--target")
    ap.add_argument("--dest")
    ap.add_argument("--alternate", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    xcodeproj = os.path.abspath(a.project.rstrip("/"))
    proj_dir = os.path.dirname(xcodeproj)
    if os.path.exists(os.path.join(proj_dir, "project.yml")):
        sys.exit("XcodeGen project (project.yml): edit project.yml, then run `xcodegen generate`. "
                 "See references/xcode-integration.md.")
    pbx = os.path.join(xcodeproj, "project.pbxproj")
    if not os.path.isfile(pbx):
        sys.exit(f"not an Xcode project: {xcodeproj}")
    icon = os.path.abspath(a.icon.rstrip("/"))
    if not (icon.endswith(".icon") and os.path.isfile(os.path.join(icon, "icon.json"))):
        sys.exit(f"not an .icon bundle (no icon.json): {icon}")
    name = os.path.splitext(os.path.basename(icon))[0]
    if not re.fullmatch(r"[A-Za-z0-9 _.\-]+", name):
        sys.exit(f"icon name {name!r}: use letters, digits, spaces, - _ . only")
    with open(pbx, encoding="utf-8") as f:
        text = f.read()
    objs = parse_objects(text)

    tid, tname, _, tbody = app_target(objs, a.target)
    res_id = next((p for p in ids_in(tbody, "buildPhases")
                   if isa(objs.get(p, "")) == "PBXResourcesBuildPhase"), None)
    res_files = []
    for bf in ids_in(objs.get(res_id, ""), "files"):
        ref = (field(objs.get(bf, ""), "fileRef") or "").split()
        if ref:
            res_files.append(ref[0])
    synced_dirs = [resolve(objs, proj_dir, g) for g in ids_in(tbody, "fileSystemSynchronizedGroups")]

    existing = next((resolve(objs, proj_dir, r) for r in res_files
                     if os.path.basename(resolve(objs, proj_dir, r)) == f"{name}.icon"), None)
    catalogs = [p for p in (resolve(objs, proj_dir, r) for r in res_files) if p.endswith(".xcassets")]
    for d in synced_dirs:
        if os.path.isdir(d):
            catalogs += [os.path.join(r, x) for r, ds, _ in os.walk(d) for x in ds if x.endswith(".xcassets")]
    assets = next((c for c in catalogs if os.path.basename(c) == "Assets.xcassets"),
                  catalogs[0] if catalogs else find_assets_dir(proj_dir, tname))

    if a.dest:
        dest_dir = os.path.abspath(a.dest)
    elif existing:
        dest_dir = os.path.dirname(existing)
    elif synced_dirs and not (assets and any(inside(assets, d) for d in synced_dirs)):
        dest_dir = synced_dirs[0]
    elif assets:
        dest_dir = os.path.dirname(assets)
    else:
        sys.exit("could not find the app source folder; pass --dest")
    dest = os.path.join(dest_dir, f"{name}.icon")
    if existing and os.path.realpath(existing) != os.path.realpath(dest):
        sys.exit(f"target {tname} already uses {os.path.relpath(existing, proj_dir)}; "
                 "drop --dest or remove that reference in Xcode first")
    rel_dest = os.path.relpath(dest, proj_dir)
    synced_here = any(inside(dest, d) for d in synced_dirs)
    add_ref = not synced_here and not existing
    if add_ref and not res_id:
        sys.exit("target has no Resources build phase; add the .icon in Xcode")

    same = os.path.exists(dest) and os.path.samefile(icon, dest)
    plan = [f"{name}.icon already at {rel_dest}" if same else f"copy {name}.icon -> {rel_dest}"]
    if add_ref:
        plan.append("add file reference + Resources build phase entry")
    key = "ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES" if a.alternate else "ASSETCATALOG_COMPILER_APPICON_NAME"
    plan.append(f"set {key} {'+= ' if a.alternate else '= '}{name} on target {tname}")
    old_set = os.path.join(assets, f"{name}.appiconset") if assets else None
    if old_set and os.path.exists(old_set):
        plan.append(f"move {os.path.relpath(old_set, proj_dir)} -> .icon-backup/")
    print("\n".join("- " + p for p in plan))
    if a.dry_run:
        return

    # build the new project file completely before touching anything on disk
    new_text = text
    if add_ref:
        fref, bfile = new_id("ref" + name), new_id("build" + name)
        new_text = add_object(new_text, "PBXFileReference",
            f"\t\t{fref} /* {name}.icon */ = {{isa = PBXFileReference; lastKnownFileType = folder.iconcomposer.icon; "
            f"name = {fmt(name + '.icon')}; path = {fmt(rel_dest)}; sourceTree = SOURCE_ROOT; }};")
        new_text = add_object(new_text, "PBXBuildFile",
            f"\t\t{bfile} /* {name}.icon in Resources */ = {{isa = PBXBuildFile; fileRef = {fref} /* {name}.icon */; }};")
        group = next((k for k, b in objs.items() if isa(b) == "PBXGroup" and assets and
                      os.path.dirname(assets) == dest_dir and
                      any(resolve(objs, proj_dir, c) == assets for c in ids_in(b, "children"))), None)
        if not group:
            project = next(b for b in objs.values() if isa(b) == "PBXProject")
            group = field(project, "mainGroup").split()[0]
        for oid, line in ((group, f"{fref} /* {name}.icon */,"),
                          (res_id, f"{bfile} /* {name}.icon in Resources */,")):
            key_name = "children" if oid == group else "files"
            new_text, n = re.subn(rf"(^\t\t{oid} (?:/\* .*? \*/ )?= \{{.*?{key_name} = \()",
                                  lambda m: f"{m.group(1)}\n\t\t\t\t{line}", new_text, count=1, flags=re.S | re.M)
            if not n:
                sys.exit("unrecognised project layout; add the .icon in Xcode")
    new_text = set_build_setting(new_text, tbody, key, name, append=a.alternate)

    if not same:
        tmp = dest + ".new"
        shutil.rmtree(tmp, ignore_errors=True)
        shutil.copytree(icon, tmp)
        shutil.rmtree(dest, ignore_errors=True)
        os.rename(tmp, dest)
    if new_text != text:
        shutil.copy(pbx, pbx + ".bak")
        with open(pbx, "w", encoding="utf-8") as f:
            f.write(new_text)
        print(f"backup of project file: {os.path.relpath(pbx + '.bak', proj_dir)}")

    if old_set and os.path.exists(old_set):
        bk = os.path.join(proj_dir, ".icon-backup")
        os.makedirs(bk, exist_ok=True)
        spot = os.path.join(bk, f"{name}.appiconset")
        if os.path.exists(spot):
            spot += f".{int(time.time())}"
        shutil.move(old_set, spot)
    print("done.")


if __name__ == "__main__":
    main()
