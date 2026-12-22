"""Exercise installed closed-test R8 APK through Android accessibility on disposable emulator."""
import os
import re
import subprocess
import time
import xml.etree.ElementTree as ET

PKG = "com.finpocket.budget.uat"
ADB = [os.path.join(os.environ["ANDROID_HOME"], "platform-tools", "adb"), "-s", os.environ["ANDROID_SERIAL"]]
def adb(*args):
    return subprocess.check_output(ADB + list(args), text=True, timeout=40)
def shell(*args):
    return adb("shell", *args)
def tree():
    try:
        shell("rm", "-f", "/sdcard/finpocket-rc-ui.xml")
        shell("uiautomator", "dump", "/sdcard/finpocket-rc-ui.xml")
        return ET.fromstring(shell("cat", "/sdcard/finpocket-rc-ui.xml"))
    except (subprocess.SubprocessError, ET.ParseError):
        return ET.Element("empty")
def find(root, tag=None, text=None):
    for n in root.iter("node"):
        rid = n.get("resource-id", "")
        if tag is not None and (rid == tag or rid.endswith(":id/" + tag)):
            return n
        if text is not None and n.get("text") == text:
            return n
    return None
def swipe():
    sizes = re.findall(r"(\d+)x(\d+)", shell("wm", "size"))
    w, h = map(int, sizes[-1])
    shell("input", "swipe", str(w//2), str(h*7//10), str(w//2), str(h*3//10), "350")
def wait(tag=None, text=None, scroll=False):
    for i in range(12):
        node = find(tree(), tag, text)
        if node is not None:
            b = [int(x) for x in re.findall(r"\d+", node.get("bounds", ""))]
            if len(b) == 4 and b[2] > b[0] and b[3] > b[1]:
                return node, b
        if scroll and i % 2 == 1:
            swipe()
        time.sleep(.5)
    visible_tags = [n.get("resource-id") for n in tree().iter("node") if n.get("resource-id")]
    raise AssertionError(f"Element not found: tag={tag}, text={text}; visible resource IDs={visible_tags}")
def tap(tag=None, text=None, scroll=False):
    _, (x1,y1,x2,y2) = wait(tag, text, scroll)
    shell("input", "tap", str((x1+x2)//2), str((y1+y2)//2))
def launch():
    output = shell("am", "start", "-W", "-n", PKG + "/com.finpocket.budget.MainActivity")
    total = re.search(r"TotalTime:\s*(\d+)", output)
    state = re.search(r"LaunchState:\s*(\w+)", output)
    if total and state:
        print("SR00 launch", state.group(1), "TotalTime_ms", total.group(1), flush=True)
    else:
        print("SR00 launch metrics unavailable", flush=True)
def check_home():
    wait(tag="journal-ready")
    root = tree()
    assert find(root, tag="sample-load") is None
    assert not any(n.get("text") in {"PREVIEW","ТЕСТ","SINAQ"} for n in root.iter("node"))
launch()
tap(tag="lang-en", scroll=True)
tap(tag="rc-start", scroll=True)
check_home()
tap(tag="home-budget", scroll=True)
tap(tag="budget-amount", scroll=True)
shell("input", "text", "123")
shell("input", "keyevent", "4")
tap(tag="budget-save", scroll=True)
node, _ = wait(tag="budget-usage", scroll=True)
assert "123.00 AZN" in node.get("text", ""), node.attrib
shell("am", "force-stop", PKG)
launch()
check_home()
tap(tag="home-budget", scroll=True)
node, _ = wait(tag="budget-usage", scroll=True)
assert "123.00 AZN" in node.get("text", ""), node.attrib
print("PASS: 123.00 AZN budget survives actual process stop and relaunch")
# Select four real layouts; financial writes are not part of changing preferences.
for mode in ("intelligence", "lifestyle", "minimal", "emerald"):
    tap(tag="nav-4")
    tap(tag="layout-mode-" + mode, scroll=True)
    tap(tag="nav-0")
    wait(tag="layout-home-" + mode, scroll=True)
    tap(tag="home-budget", scroll=True)
    node, _ = wait(tag="budget-usage", scroll=True)
    assert "123.00 AZN" in node.get("text", ""), node.attrib
    print(f"PASS: {mode} layout shares budget", flush=True)
tap(tag="nav-4")
tap(tag="layout-mode-minimal", scroll=True)
# Confirm the newly selected layout is visible before force-stop, not just an input event.
tap(tag="nav-0")
wait(tag="layout-home-minimal")
shell("am", "force-stop", PKG)
launch()
check_home()
wait(tag="layout-home-minimal")
tap(tag="home-budget", scroll=True)
node, _ = wait(tag="budget-usage", scroll=True)
assert "123.00 AZN" in node.get("text", ""), node.attrib
print("PASS: four layouts share budget and selected layout survives process restart")

# Disposable R8 UAT only. These are emulator samples, not device targets.
tap(tag="nav-3")
_, (left, top, right, bottom) = wait(tag="cal-analytics-tab")
start = time.monotonic()
shell("input", "tap", str((left+right)//2), str((top+bottom)//2))
wait(tag="cal-period")
print("SR00 analytics accessibility upper_bound_ms", round((time.monotonic()-start)*1000), flush=True)
shell("dumpsys", "gfxinfo", PKG, "reset")
swipe()
wait(tag="cal-actual-income", scroll=True)
time.sleep(1)
frames = shell("dumpsys", "gfxinfo", PKG)
for label in ("Total frames rendered", "Janky frames", "90th percentile", "95th percentile"):
    metric = re.search(r"^\s*" + re.escape(label) + r":\s*([0-9.]+(?:ms)?)", frames, re.M)
    print("SR00 analytics swipe", label, metric.group(1) if metric else "unavailable", flush=True)
