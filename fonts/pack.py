"""校验官方构建输出，打包所有用户指定字重及字体授权信息。"""
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from fontTools.ttLib import TTFont

root = Path(__file__).resolve().parents[1]
upstream = root / "upstream"
config_path = root / "fonts" / "maple-mono.json"
config = json.loads(config_path.read_text(encoding="utf-8"))
actual = json.loads((upstream / "fonts" / "build-config.json").read_text(encoding="utf-8"))
for key in ("family_name", "weight_mapping", "line_height", "use_hinted", "feature_freeze"):
    assert config[key] == actual[key], f"实际配置不符: {key}"
assert actual["ligature"] == config["enable_ligature"]
for section in ("nerd_font", "cn"):
    for key, value in config[section].items():
        if key == "enable":
            continue
        expected = value
        if section == "cn" and key == "scale_factor":
            # 官方构建将单一缩放倍率归一化成 [x, y]，数值不变。
            expected = [value, value] if isinstance(value, (int, float)) else value
        assert actual[section][key] == expected, f"实际配置不符: {section}.{key}"

fonts = sorted((upstream / "fonts" / "NF-CN").glob("*.ttf"))
styles = ["Thin", "ExtraLight", "Light", "Regular", "Medium", "SemiBold", "Bold", "ExtraBold"]
# 每个字重应包含正体与斜体。以字形和字宽验证中文与 Nerd Font 未丢失。
assert len(fonts) == 16, f"期望 16 个字体文件，实际 {len(fonts)}"
for font_path in fonts:
    with TTFont(font_path) as font:
        cmap = font.getBestCmap()
        for point in (0x41, 0x4e2d, 0xe0a0, 0xf36f):
            assert point in cmap, f"{font_path.name} 缺少 U+{point:04X}"
        metrics = font["hmtx"].metrics
        assert metrics[cmap[0x4e2d]][0] == 2 * metrics[cmap[0x41]][0], font_path.name
        assert font["name"].getDebugName(16) == "Maple Mono NF CN" or font["name"].getDebugName(1).startswith("Maple Mono NF CN"), font_path.name
        assert font["name"].getDebugName(13), f"{font_path.name} 缺少授权元数据"
assert all(any(p.stem.lower().endswith("-" + s.lower()) for p in fonts)
           and any(p.stem.lower().endswith("-" + s.lower() + "italic") or
                   (s == "Regular" and p.stem.lower().endswith("-italic")) for p in fonts)
           for s in styles), "字重或斜体不完整"

dist = root / "dist"
dist.mkdir(exist_ok=True)
archive = dist / "MapleMono-NF-CN.zip"
manifest = {
    "upstream": "https://github.com/subframe7536/maple-font",
    "upstream_commit": "4d847729cbfc5b5d8cbae5795fd2348c70112648",
    "cn_base_sha256": "1e40511a88d70685a7277ab48ac99569abf4186b998fe86cd2f3866c7f1762fb",
    "config_sha256": hashlib.sha256(config_path.read_bytes()).hexdigest(),
    "fonts": {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in fonts},
}
with ZipFile(archive, "w", ZIP_DEFLATED, compresslevel=5) as z:
    for p in fonts:
        z.write(p, p.name)
    z.write(upstream / "OFL.txt", "LICENSE.txt")
    z.write(upstream / "AUTHORS.txt", "AUTHORS.txt")
    z.write(config_path, "config.json")
    z.write(upstream / "fonts" / "build-config.json", "build-config.json")
    z.writestr("manifest.json", json.dumps(manifest, indent=2) + "\n")
    z.writestr("fonts.sha256", "".join(f"{digest}  {name}\n" for name, digest in manifest["fonts"].items()))
with ZipFile(archive) as z:
    assert z.testzip() is None
(dist / "SHA256SUMS").write_text(f"{hashlib.sha256(archive.read_bytes()).hexdigest()}  {archive.name}\n", encoding="ascii")
print(f"已校验并打包 {len(fonts)} 个字体")
