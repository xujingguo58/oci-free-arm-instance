import sys, smtplib
from email.mime.text import MIMEText
body = sys.argv[1] if len(sys.argv) > 1 else "实例已创建"
is_success = "PROVISIONING" in body
subject = "🎉 Oracle ARM 抢到了！" if is_success else "[OCI 测试] 邮件通道正常（忽略本邮件）"
if is_success:
    text = ("🎉 第一台 Oracle ARM 抢到了（1核/6G, us-sanjose-1）！\n\n"
        "1. 去 OCI 控制台确认实例 a1-free-vm，记录公网 IP\n"
        "2. SSH 登录: ssh -i ~/.ssh/id_rsa ubuntu@<公网IP>\n"
        "3. 想凑满 2核/12G 配额（第二台 1核/6G）：联系助手重新开启抢机\n"
        "4. GitHub 备用任务可手动触发: https://github.com/xujingguo58/oci-free-grabber/actions\n\n"
        "Oracle API 返回：\n" + body)
else:
    text = "这是一条测试邮件，请忽略。\n\n" + body
msg = MIMEText(text, "plain", "utf-8")
msg["Subject"] = subject
msg["From"] = "1054923310@qq.com"
msg["To"] = "1054923310@qq.com"
s = smtplib.SMTP_SSL("smtp.qq.com", 465, timeout=30)
s.login("1054923310@qq.com", "noepcxtrdtenbdif")
s.sendmail(msg["From"], [msg["To"]], msg.as_string())
s.quit()
print("已发送:", subject)
