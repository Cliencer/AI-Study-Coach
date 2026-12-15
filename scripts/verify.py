"""Check localized data and product/target configuration with no external packages."""
import json
import re
import subprocess
from pathlib import Path
import plistlib
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
app = root / "Tideleaf"
langs = {"zh-Hans", "zh-Hant", "en", "ja", "ko"}
tables = {}
names = {}
localized = {}
for country in langs:
    folder = app / "Resources" / (country + ".lproj")
    for table in ["InfoPlist", "Localizable"]:
        file = folder / (table + ".strings")
        obj = json.loads(subprocess.check_output(["plutil", "-convert", "json", "-o", "-", file]))
        assert all(text.strip() for text in obj.values()), file
        assert len(obj) == len(file.read_text().splitlines()), "Duplicate key"
        if table == "InfoPlist":
            names[country] = obj["CFBundleDisplayName"]
            assert names[country] == obj["CFBundleName"]
    assert obj["brand"] == names[country]
    assert obj["plus"].startswith(obj["brand"]) and "AI" in obj["brand"]
    assert "Tideleaf" not in str(obj) and "汐页" not in str(obj) and "汐頁" not in str(obj)
    tables[country] = set(obj)
    localized[country] = obj
keys = tables["en"]
for key in ["openrouterPlan", "poePlan", "huggingfacePlan", "mainland", "international", "platforms",
            "useAccount", "useKey", "setupTitle", "skipSetup", "verifyConnect", "loginConnect", "probeNotice",
            "malformedCode","authFailed","expiredAuth","invalidKey","noCredit","connectionFailed",
            "accessDenied","unavailableModel","rateLimited", "probeFailed", "connectionPrivacy"]:
    assert key in keys, key
registration = plistlib.loads((app / "Resources/AIAccounts.plist").read_bytes())
assert set(registration) == {"poe", "huggingface", "callbackBase"}
assert registration["callbackBase"].startswith(("app.tideleaf.study://oauth", "https://"))
assert all(table == keys for table in tables.values())
code = "\n".join(file.read_text() for file in app.rglob("*.swift"))
used = set(re.findall(r'\bt\("([\w.]+)"\)', code))
assert not used - keys, used - keys
catalog = json.loads((root / "StoreKit/Tideleaf.storekit").read_text())
lifetime = catalog["products"][0]
monthly = catalog["subscriptionGroups"][0]["subscriptions"][0]
assert lifetime["type"] == "NonConsumable"
assert monthly["type"] == "RecurringSubscription" and monthly["recurringSubscriptionPeriod"] == "P1M"
assert {lifetime["productID"],monthly["productID"]} == set(re.findall(r'"(app\.tideleaf\.plus\.[a-z]+)"',code))
for product in (lifetime, monthly):
    assert {x["locale"] for x in product["localizations"]} == {"en_US","zh_Hans","zh_Hant","ja","ko"}
    for entry in product["localizations"]:
        lang = entry["locale"].replace("en_US","en").replace("_","-")
        assert entry["displayName"].startswith(localized[lang]["plus"])
        assert len(entry["displayName"]) <= 30
project = root / "Tideleaf.xcodeproj"
pbx = project / "project.pbxproj"
subprocess.run(["plutil","-lint",pbx,app/"PrivacyInfo.xcprivacy"],check=True)
contents = pbx.read_text()
for file in app.rglob("*.swift"):
    assert file.name + " in Sources" in contents, file
for item in ["LICENSE", "NOTICE", "AIAccounts.plist", "PrivacyInfo.xcprivacy", "Assets.xcassets","InfoPlist.strings","Localizable.strings"]:
    assert item + " in Resources" in contents, item
for name in ["Tideleaf", "Tideleaf-StoreKit"]:
    tree = ET.parse(project / "xcshareddata/xcschemes" / (name + ".xcscheme"))
    assert tree.find(".//BuildableReference").attrib["BuildableName"] == "AIStudyCoach.app"
    config = tree.find(".//StoreKitConfigurationFileReference")
    assert (config is None) == (name == "Tideleaf")
    if config is not None:
        assert config.attrib["identifier"].endswith("StoreKit/Tideleaf.storekit")
plistlib.loads((app/"PrivacyInfo.xcprivacy").read_bytes())
folder = app/"Assets.xcassets/AppIcon.appiconset"
icons = json.loads((folder / "Contents.json").read_text())["images"]
variants = {a.get("appearances",[{"value":"standard"}])[0]["value"] for a in icons}
assert variants == {"standard","dark","tinted"}
assert len({(folder / a["filename"]).read_bytes() for a in icons}) == 3
for image in icons:
    assert image["size"] == "1024x1024" and image["platform"] == "ios"
    icon = folder / image["filename"]
    props = subprocess.check_output(["sips","-g","pixelWidth","-g","pixelHeight","-g","hasAlpha",icon],text=True)
    assert "hasAlpha: no" in props and "pixelWidth: 1024" in props and "pixelHeight: 1024" in props
assert "preferredColorScheme(.light)" not in code
print(f"PASS – {len(keys)} keys × {len(langs)} languages, names, resources, schemes, 3 icons and products")
