# Moving over from another cloud

How to move from a third-party cloud storage to this server without losing things.

## 1. Files

Easiest way: the Nextcloud desktop client.

1. Install the Nextcloud client on your computer and connect it to `https://cloud.example.lan` (the VPN must be on).
2. Choose a local folder for it. Copy the files you want into that folder. They are uploaded by the client.
3. For big libraries, copy in parts, a few GB at a time, and let each part finish.

If the old provider lets you download everything as an archive, unpack it and copy from there. Many providers have a "download my data" page.

Keep the old files until you have checked that the new copy is complete (number of files, a few random opens).

## 2. Calendar and contacts

- export calendar as `.ics` and contacts as `.vcf` from the old provider
- import them in the Nextcloud web interface (Calendar, Contacts apps)
- on a phone, use CalDAV and CardDAV. On Android the app DAVx5 does this, on iOS it is built in. The server address is `https://cloud.example.lan/remote.php/dav`

## 3. Phone

- install the Nextcloud app, log in, and (if you want) turn on automatic photo upload
- the VPN must be on, or the upload waits. Set the app to upload only on Wi-Fi if you have little mobile data

## 4. Sharing

A link to a file only works for people who can reach the server, and with a VPN-only server that means people on your VPN. You can't send a link to a friend without giving them VPN access. Decide this before you move anything that you used to share by link.

## 5. Switching off the old one

1. keep both running side by side for a few weeks
2. check that every device syncs with the new server
3. make a backup of the new server (`maintenance.md`)
4. only then close the old account
