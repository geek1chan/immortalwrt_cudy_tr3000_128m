#!/bin/bash
set -e

# 1. DTS: ubi 分区改 122.25MB (0x5c0000 + 0x7a40000)
for f in target/linux/mediatek/dts/mt7981b-cudy-tr3000-v1.dts \
         target/linux/mediatek/dts/mt7981b-cudy-tr3000-v1.dtsi; do
  [ -f "$f" ] || continue
  sed -i '/label = "ubi"/{n;s/reg = <0x5c0000 0x[0-9a-f]\+>/reg = <0x5c0000 0x7a40000>/}' "$f"
  sed -i '/&ubi/ { n; s/reg = <0x5c0000 0x[0-9a-f]\+>;/reg = <0x5c0000 0x7a40000>;/; }' "$f"
  echo "== $f =="
  grep -n -A2 -B2 'ubi' "$f" | head -30
done
grep -rq 'reg = <0x5c0000 0x7a40000>' target/linux/mediatek/dts/mt7981b-cudy-tr3000-v1.dts \
  target/linux/mediatek/dts/mt7981b-cudy-tr3000-v1.dtsi 2>/dev/null \
  || { echo "ERROR: DTS 122MB patch not applied"; exit 1; }
echo "DTS 122MB patch OK"

# 2. IMAGE_SIZE 同步放大到 125184k (只改 cudy_tr3000-v1 这一块)
python3 - <<'EOF'
import re
p = 'target/linux/mediatek/image/filogic.mk'
s = open(p).read()
m = re.search(r'define Device/cudy_tr3000-v1\n(.*?)\nendef', s, re.S)
print(m.group(0) if m else 'cudy_tr3000-v1 block NOT FOUND')
if m and 'IMAGE_SIZE' in m.group(1):
    blk = re.sub(r'IMAGE_SIZE := \S+', 'IMAGE_SIZE := 125184k', m.group(0))
    open(p, 'w').write(s.replace(m.group(0), blk))
    print('IMAGE_SIZE -> 125184k')
EOF

# 3. 默认管理地址 192.168.10.1
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate
echo "diy done"
