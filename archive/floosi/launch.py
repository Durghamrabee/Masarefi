"""Single-file build. The install command targets a personal Ubuntu account."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import floosi

UNIT = """[Unit]
Description=Floosi personal expense bot
After=network-online.target

[Service]
Type=simple
WorkingDirectory=%h/floosi
ExecStart=/usr/bin/python3 %h/floosi/Floosi.pyz
Restart=on-failure
RestartSec=20
UMask=0077
NoNewPrivileges=true

[Install]
WantedBy=default.target
"""

def install(folder):
    if not sys.platform.startswith("linux") or os.getuid() == 0:
        raise SystemExit("Run as the regular Ubuntu user without sudo.")
    if os.environ.get("TELEGRAM_BOT_TOKEN"):
        raise SystemExit("For this installer, unset TELEGRAM_BOT_TOKEN and enter the token interactively.")
    def systemctl(*args):
        subprocess.run(["systemctl","--user",*args],check=True)
    service = Path.home()/".config/systemd/user/floosi.service"
    if service.exists() and service.read_text()!=UNIT:
        raise SystemExit("A different floosi.service is already installed. No files changed.")
    systemctl("list-units","--no-pager","--quiet","floosi.service")
    folder.mkdir(exist_ok=True,mode=0o700)
    target = folder/"Floosi.pyz"
    if Path(sys.argv[0]).resolve() != target:
        shutil.copyfile(sys.argv[0], folder/"Floosi.pyz.new")
        (folder/"Floosi.pyz.new").replace(target)
    floosi.run(pair_only=True)
    service.parent.mkdir(parents=True,exist_ok=True)
    service.write_text(UNIT)
    systemctl("daemon-reload")
    systemctl("enable","floosi.service")
    systemctl("restart","floosi.service")
    systemctl("is-active","floosi.service")
    print("Try /today in the private chat. Keep a separate backup of ~/floosi/data.")

def main():
    os.umask(0o077)
    folder=Path.home()/"floosi"
    os.environ["FLOOSI_DATA"]=str(folder/"data")
    if sys.argv[1:]==["install"]:
        install(folder)
    elif sys.argv[1:]==["test"]:
        import unittest
        unittest.main(module="test_floosi",argv=[sys.argv[0]])
    elif len(sys.argv)==1:
        floosi.run()
    else:
        raise SystemExit("Usage: python3 Floosi.pyz [install|test]")

if __name__=="__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("Stopped.")
