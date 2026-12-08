#!/bin/bash
passwd="$1"
if [[ -z "$passwd" ]]; then
    echo -e "请输入新的root密码"
    read -p "请输入(默认Pwd@xiandan): " passwd
    if [[ -z "$passwd" ]]; then
        passwd="Pwd@xiandan"
    fi
fi

if ! command -v chpasswd >/dev/null 2>&1; then
    if command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update && sudo apt-get install -y passwd
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y passwd
    elif command -v yum >/dev/null 2>&1; then
        sudo yum install -y passwd
    fi
fi

echo "root:${passwd}" | sudo chpasswd

if grep -qE '^[# ]*PermitRootLogin' /etc/ssh/sshd_config; then
    sudo sed -i 's/^[# ]*PermitRootLogin.*/PermitRootLogin yes/g' /etc/ssh/sshd_config
else
    echo "PermitRootLogin yes" | sudo tee -a /etc/ssh/sshd_config >/dev/null
fi

if grep -qE '^[# ]*PasswordAuthentication' /etc/ssh/sshd_config; then
    sudo sed -i 's/^[# ]*PasswordAuthentication.*/PasswordAuthentication yes/g' /etc/ssh/sshd_config
else
    echo "PasswordAuthentication yes" | sudo tee -a /etc/ssh/sshd_config >/dev/null
fi

# 兼容 Debian 12 / Ubuntu 22+ / GCP 等云主机的 sshd_config.d 覆盖配置
if [ -d /etc/ssh/sshd_config.d ]; then
    sudo sed -i 's/^[# ]*PasswordAuthentication.*/PasswordAuthentication yes/g' /etc/ssh/sshd_config.d/*.conf 2>/dev/null
    sudo sed -i 's/^[# ]*PermitRootLogin.*/PermitRootLogin yes/g' /etc/ssh/sshd_config.d/*.conf 2>/dev/null
fi

sudo systemctl restart ssh 2>/dev/null || sudo systemctl restart sshd 2>/dev/null || sudo service ssh restart 2>/dev/null || sudo service sshd restart
echo "root密码及SSH密码登录配置完成！"
