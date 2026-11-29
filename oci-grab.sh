#!/bin/bash
# Oracle A1 抢机脚本（抖动版）
FLAG="$HOME/.oci-grab-success"
STATE="$HOME/.oci-grab-next"
[ -f "$FLAG" ] && exit 0

# 防并发：429 时 oci SDK 内部重试会让单次运行超过 60 秒，
# 与下一分钟的 cron tick 重叠会竞态覆盖状态文件，用 flock 串行化
exec 9>"$HOME/.oci-grab.lock"
flock -n 9 || exit 0

# 随机间隔门控：距上次尝试不足 180~210 秒则直接退出
NOW=$(date +%s)
NEXT=$(cat "$STATE" 2>/dev/null || echo 0)
if [ "$NOW" -lt "$NEXT" ]; then exit 0; fi

OCI="$HOME/.local/bin/oci"
TENANCY="ocid1.tenancy.oc1..aaaaaaaaaqfeusxrdrmylxgjp434cshnyws3ncb4soeprpzdl2dgwdz4sy2q"
AD="FjDA:US-SANJOSE-1-AD-1"
SUBNET="ocid1.subnet.oc1.us-sanjose-1.aaaaaaaafjtwx7v7p3xkay3tdfur4mfpl53mr6ulrgwwlqi7t4yb24wyvbnq"
IMAGE="ocid1.image.oc1.us-sanjose-1.aaaaaaaaeo7mlzmf5hysaz67j2dlgk27as7j7yujda2dahdu6lbkk7g5lz7a"

OUT=$("$OCI" compute instance launch \
  --compartment-id "$TENANCY" \
  --availability-domain "$AD" \
  --shape "VM.Standard.A1.Flex" \
  --shape-config '{"ocpus":1,"memoryInGBs":6}' \
  --subnet-id "$SUBNET" \
  --image-id "$IMAGE" \
  --ssh-authorized-keys-file "$HOME/grab_ssh_key.pub" \
  --assign-public-ip true \
  --display-name "a1-free-vm" \
  --boot-volume-size-in-gbs 50 2>&1 || true)

# 安排下一次：正常 180~210 秒；被限流(429)则退避 300~360 秒
if echo "$OUT" | grep -q '"code": "TooManyRequests"'; then
  JITTER=$((300 + RANDOM % 61))
else
  JITTER=$((180 + RANDOM % 31))
fi
echo "$((NOW + JITTER))" > "$STATE"

if echo "$OUT" | grep -q '"lifecycle-state": "PROVISIONING"'; then
  echo "[$(date '+%F %T')] 🎉 成功创建实例"
  touch "$FLAG"
  python3 "$HOME/oci-mail.py" "$OUT" || true
  crontab -l 2>/dev/null | grep -v oci-grab.sh | crontab -
  echo "[$(date '+%F %T')] cron 自停完成"
else
  echo "[$(date '+%F %T')] 未抢到 $(echo "$OUT" | grep -oE '"code": "[^"]*"' | head -1)，下次 $((JITTER)) 秒后"
fi
