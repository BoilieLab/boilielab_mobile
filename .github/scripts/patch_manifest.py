import xml.etree.ElementTree as ET
import sys

manifest_path = 'android/app/src/main/AndroidManifest.xml'
tree = ET.parse(manifest_path)
root = tree.getroot()
ns = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', ns)

# Debug: print full XML
print("=== MANIFEST AVANT ===")
ET.dump(root)

app = root.find('application')
if app is None:
    app = root.find(f'{{{ns}}}application')
if app is None:
    print("ERROR: <application> not found")
    sys.exit(1)

# Force add (remove existing first)
for child in list(app):
    if child.tag.endswith('meta-data'):
        name_attr = child.get(f'{{{ns}}}name')
        if name_attr == 'flutterEmbedding':
            app.remove(child)
            print("=== Removed existing flutterEmbedding ===")

meta = ET.SubElement(app, 'meta-data')
meta.set(f'{{{ns}}}name', 'flutterEmbedding')
meta.set(f'{{{ns}}}value', '2')
ET.indent(tree, space='    ')
tree.write(manifest_path, encoding='utf-8', xml_declaration=True)
print("=== Manifest patched (forced) ===")

# Debug: print after
print("=== MANIFEST APRÈS ===")
ET.dump(root)
