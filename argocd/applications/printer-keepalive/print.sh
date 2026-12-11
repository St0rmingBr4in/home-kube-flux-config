#!/bin/sh
# Sends page.jpg to the printer as an IPP Print-Job, failing unless the printer accepts it.
set -eu

PRINTER_IP="${PRINTER_IP:?}"
PAGE="${PAGE:?}"

# IPP attribute: tag, then name and value each prefixed by a 2-byte length (all short here).
attr() {
  printf "\\$(printf %03o "$1")\\000\\$(printf %03o ${#2})%s\\000\\$(printf %03o ${#3})%s" "$2" "$3"
}

{
  printf '\001\001\000\002\000\000\000\001\001'
  attr 71 attributes-charset utf-8
  attr 72 attributes-natural-language en
  attr 69 printer-uri "ipp://$PRINTER_IP/ipp/print"
  attr 66 requesting-user-name keepalive
  attr 66 job-name ink-keepalive
  attr 73 document-format image/jpeg
  printf '\002'
  attr 68 print-color-mode color
  attr 68 media iso_a4_210x297mm
  printf '\003'
  cat "$PAGE"
} > /tmp/request.ipp

curl -sSf --max-time 60 -H 'Content-Type: application/ipp' \
  --data-binary @/tmp/request.ipp -o /tmp/response.ipp \
  "http://$PRINTER_IP:631/ipp/print"

# Status code is bytes 2-3 of the response; 0x0000-0x00ff are successful-ok variants.
status=$(od -An -tx1 -j2 -N2 /tmp/response.ipp | tr -d ' \n')
case "$status" in
  00??) echo "Printer accepted the job (IPP status 0x$status)" ;;
  *) echo "Printer rejected the job (IPP status 0x$status)" >&2; exit 1 ;;
esac
