# shellcheck shell=bash
# The rule for BOMs in pom.xml. Every project inherits an imported BOM, and with it the versions of all the libraries that it lists, so:
#   1. None is imported here. Only its version is set, in the 'BOM Versions' properties, and the projects that use it import it.
#   2. Each of those properties is in the configuration of versions-maven-plugin. Nothing else here uses them, so they'd never be updated.

add_step boms "No BOM is imported in pom.xml, and the versions of all BOMs are updated" 'pom.xml'

step_boms() {
    python3 - "${@}" << 'PYTHON'
import re
import sys
import xml.etree.ElementTree as ET

NS = {"m": "http://maven.apache.org/POM/4.0.0"}
errors = []

for path in sys.argv[1:]:
    with open(path, encoding="utf-8") as file:
        text = file.read()
    root = ET.fromstring(text)

    for dependency in root.iterfind(".//m:dependencyManagement/m:dependencies/m:dependency", NS):
        if dependency.findtext("m:scope", "", NS).strip() == "import":
            name = dependency.findtext("m:artifactId", "?", NS).strip()
            errors.append(f"{path}: '{name}' is imported. Only set its version, in the 'BOM Versions' properties, and import it in the projects that use it")

    # The block is from its comment to the next empty line
    block = re.search(r"<!-- BOM Versions -->\n(.*?)\n[ \t]*\n", text, re.DOTALL)
    if block is None:
        errors.append(f"{path}: there is no '<!-- BOM Versions -->' block of properties, with an empty line after it")
        continue
    versions = set(re.findall(r"^\s*<([\w.-]+)>", block.group(1), re.MULTILINE))

    updated = set()
    for plugin in root.iterfind("m:build/m:plugins/m:plugin", NS):
        if plugin.findtext("m:artifactId", "", NS).strip() == "versions-maven-plugin":
            names = plugin.iterfind("m:configuration/m:properties/m:property/m:name", NS)
            updated.update((name.text or "").strip() for name in names)

    for name in sorted(versions - updated):
        errors.append(f"{path}: '{name}' is never updated. Add it to the <properties> of versions-maven-plugin")
    for name in sorted(updated - versions):
        errors.append(f"{path}: '{name}' is in the <properties> of versions-maven-plugin, but not in the 'BOM Versions' properties")

for error in errors:
    print(f"❌ {error}")
sys.exit(1 if errors else 0)
PYTHON
}
