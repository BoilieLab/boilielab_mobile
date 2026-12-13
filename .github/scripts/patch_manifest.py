import xml.etree.ElementTree as ET
import sys

manifest_path = 'android/app/src/main/AndroidManifest.xml'
tree = ET.parse(manifest_path)
root = tree.getroot()
ns = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', ns)

app = root.find('application')
if app is None:
    app = root.find(f'{{{ns}}}application')
if app is None:
    sys.exit(1)

existing = app.find(f'.//meta-data[@android:name=\'flutterEmbedding\']', namespaces={'android': ns})
if existing is None:
    meta = ET.SubElement(app, 'meta-data')
    meta.set(f'{{{ns}}}name', 'flutterEmbedding')
    meta.set(f'{{{ns}}}value', '2')
    ET.indent(tree, space='    ')
    tree.write(manifest_path, encoding='utf-8', xml_declaration=True)
    print('=== Manifest patched ===')
else:
    print('=== Already present ===')
