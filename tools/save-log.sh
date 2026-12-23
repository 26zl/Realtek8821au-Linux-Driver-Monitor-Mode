#!/bin/sh

# Purpose: Save a log file with RTW lines only.
#
# To make this file executable:
#
# $ chmod +x tools/save-log.sh
#
# To execute this file:
#
# $ sudo ./tools/save-log.sh
#
# or
#
# $ sudo sh tools/save-log.sh

SCRIPT_NAME="tools/save-log.sh"


# check to ensure sudo was used to start the script
if [ "$(id -u)" -ne 0 ]; then
	echo "You must run this script with superuser (root) privileges."
	echo "Try: \"sudo ./${SCRIPT_NAME}\""
	exit 1
fi


# deletes existing log
rm -f -- rtw.log

# The log is usually pasted into public issues: hide the last three bytes of every MAC address.
# SSIDs and other names that the driver logs are not masked.
rtw_lines="$(dmesg | cut -d"]" -f2- | grep "RTW")"
RESULT=$?
if [ "$RESULT" -eq 0 ]; then
	printf '%s\n' "$rtw_lines" \
		| sed -E 's/([0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){2}):[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}/\1:xx:xx:xx/g' >> rtw.log
fi


# grep exit status: 0 = matched, 1 = no lines matched (not an error), >1 = real error
if [ "$RESULT" -gt 1 ]; then
	echo "An error occurred while running: ${SCRIPT_NAME}"
	exit 1
elif [ "$RESULT" -eq 1 ]; then
	echo "No RTW lines found in the kernel log. Did you set a log level > 0 ?"
else
	echo "rtw.log saved successfully. MAC addresses are masked; check it for SSIDs before sharing it."
fi
