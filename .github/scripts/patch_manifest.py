import xml.etree.ElementTree as ET
import sys

manifest_path = "android/app/src/main/AndroidManifest.xml"
print(f"=== Patching {manifest_path} ===")

try:
    tree = ET.parse(manifest_path)
    root = tree.getroot()
except Exception as e:
    print(f"ERROR parsing XML: {e}")
    sys.exit(1)

ns = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ns)

app = root.find("application")
if app is None:
    app = root.find(f"{{{ns}}}application")
if app is None:
    print("ERROR: <application> not found")
    sys.exit(1)

existing = app.find(f".//meta-data[@android:name='flutterEmbedding']", namespaces={"android": ns})
if existing is not None:
    print("=== flutterEmbedding already present ===")
    sys.exit(0)

meta = ET.SubElement(app, "meta-data")
meta.set(f"{{{ns}}}name", "flutterEmbedding")
meta.set(f"{{{ns}}}value", "2")

ET.indent(tree, space="    ")
tree.write(manifest_path, encoding="utf-8", xml_declaration=True)
print("=== Manifest patched ===")
