# Proxmox Backup Notifications on Your Phone (Free Push Alerts with Pushimo)

**Get a push notification on your phone after every Proxmox VE backup: a calm "Backup OK" when it worked, and a red "Backup failed" the moment it didn't.** This repo gives you a ready-made body, headers and matcher for Proxmox's built-in **Webhook** notification target, which sends each backup result to the [Pushimo](https://pushimo.com/) push API. No script on your node, no extra server, free plan, about 10 minutes.

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/how-it-works-dark.svg">
  <img src="assets/how-it-works-light.svg" alt="Proxmox backup notifications flow: a backup job fails in Proxmox VE Tasks, the Webhook target posts JSON to the Pushimo API and a Backup failed push appears on the phone, then a Backup OK push the next night" width="100%">
</picture>
</p>

📖 Full illustrated guide: **[Proxmox backup notifications: get push alerts on your phone](https://pushimo.com/proxmox-backup-notifications/)**

---

## Contents

- [What you get](#what-you-get)
- [How Proxmox backup notifications work](#how-proxmox-backup-notifications-work)
- [What you need](#what-you-need)
- [Setup, step by step](#setup-step-by-step)
  - [Step 1: Get your free Pushimo API key](#step-1-get-your-free-pushimo-api-key)
  - [Step 2: Add a Webhook target in Proxmox VE](#step-2-add-a-webhook-target-in-proxmox-ve)
  - [Step 3: Paste the body](#step-3-paste-the-body)
  - [Step 4: Send a test notification](#step-4-send-a-test-notification)
  - [Step 5: Add a matcher for backup events](#step-5-add-a-matcher-for-backup-events)
  - [Step 6: Check your backup jobs](#step-6-check-your-backup-jobs)
- [What the alerts look like](#what-the-alerts-look-like)
- [Test your key from a terminal (optional)](#test-your-key-from-a-terminal-optional)
- [Customize it](#customize-it)
- [Is it free?](#is-it-free)
- [Troubleshooting](#troubleshooting)
- [FAQ](#faq)

---

## What you get

- 🔴 **"Backup failed on pve1"** push with high priority (red bar) the moment a backup job fails.
- 🟢 **"Backup OK on pve1"** push when it worked, so you know every morning that last night's backup ran.
- 🔕 **No spam:** one push per backup job run, not one per virtual machine. Or only failures, if you prefer.
- 🔐 **Key kept safe:** your API key is saved as a Proxmox *secret*, in a file only root can read.
- 🖥️ **Phone and desktop:** the same push reaches [Pushimo Desktop](https://pushimo.com/desktop/) on Mac and Windows if you use it.
- 💸 **Free:** the Pushimo Free plan includes 100 sends a month. One nightly job uses about 30.

## How Proxmox backup notifications work

Since version 8.3, Proxmox VE can call any web address when something happens. That is its **Webhook** notification target.

1. A backup job (Proxmox calls the backup tool `vzdump`) finishes or fails.
2. A **notification matcher** sees an event of type `vzdump` and hands it to the Webhook target.
3. The target fills in [`webhook-body.hbs`](webhook-body.hbs) and posts it as JSON to `https://api.pushimo.com/v1/push`, with your key in the headers.
4. Pushimo delivers the notification to your phone in seconds, and keeps it in the app's history.

## What you need

- A free [Pushimo account](https://pushimo.com/signup/) (no credit card) and the Pushimo app on your phone, from the [download page](https://pushimo.com/download/).
- **Proxmox VE 8.3 or newer** (9.x works too). Your version is shown at the top of the web interface.
- A Proxmox login with admin rights, for example `root@pam`.
- Your Proxmox node must be able to reach the internet.

## Setup, step by step

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/webhook-setup-dark.svg">
  <img src="assets/webhook-setup-light.svg" alt="Proxmox VE Add Webhook dialog: Endpoint Name pushimo, POST to api.pushimo.com/v1/push, headers Content-Type and Authorization Bearer secrets.key, a secret named key, the Pushimo body, then Test sends a notification" width="100%">
</picture>
</p>

### Step 1: Get your free Pushimo API key

1. Log in to [pushimo.com](https://pushimo.com/) and open **Dashboard › API keys**.
2. Click **Create API key**, then **Copy**. The key starts with `pak_live_`.
3. Make sure your phone is linked in the Pushimo app.

> 🔒 **Keep your key secret.** Anyone who has it can send notifications to your phone. **Never commit your real key to GitHub.**

### Step 2: Add a Webhook target in Proxmox VE

1. In the Proxmox web interface, click **Datacenter › Notifications**.
2. Under **Notification Targets**, click **Add › Webhook**.
3. Fill in:
   - **Endpoint Name:** `pushimo`
   - **Method/URL:** `POST` and `https://api.pushimo.com/v1/push`
   - **Headers:** click **Add Header** twice (see [`webhook-headers.txt`](webhook-headers.txt)):
     - `Content-Type` = `application/json`
     - `Authorization` = `Bearer {{ secrets.key }}`

   - **Secrets:** click **Add Secret**, name `key`, value = your `pak_live_...` key.

Type `{{ secrets.key }}` exactly like that, with the curly brackets. Proxmox replaces it with your key when it sends, so the key never shows in the dialog or in `/etc/pve/notifications.cfg`.

### Step 3: Paste the body

Paste the full content of [`webhook-body.hbs`](webhook-body.hbs) into the **Body** box. You don't need to change anything in it.

```handlebars
{
  "source": "Proxmox",
  "title": "{{#if (eq fields.type "vzdump")}}{{#if (eq severity "error")}}Backup failed{{else}}Backup OK{{/if}} on {{ fields.hostname }}{{else}}{{ escape title }}{{/if}}",
  "message": "{{ escape title }}",
  "priority": "{{#if (eq severity "error")}}high{{else}}normal{{/if}}"
}
```

Click **OK** to save the target.

What the template does:

- **Title:** `Backup OK` or `Backup failed`, then your node's name, for example `Backup failed on pve1`. Other events (test, updates…) keep Proxmox's own title.
- **Message:** Proxmox's short subject line, like `vzdump backup status (pve1): backup failed`.
- **Priority:** `high` when the backup failed (red bar in the app), `normal` when it worked.
- **Short on purpose:** Proxmox's full message (`{{ message }}`) contains the whole backup log, which can be thousands of characters. The log stays in **Tasks**, the push stays readable.
- **Safe text:** the `escape` helper keeps quotes and line breaks from breaking the JSON.

### Step 4: Send a test notification

In the **Notification Targets** list, select **pushimo**, click **Test**, then **Yes**. Proxmox says *Sent test notification to 'pushimo'* and your phone shows **Test notification**.

### Step 5: Add a matcher for backup events

A matcher decides which events go to which target (see [`matcher.txt`](matcher.txt)).

1. Under **Notification Matchers**, click **Add**.
2. **General:** Matcher Name `backups`.
3. **Match Rules:** select **All rules match**, click **Add**, then **Node type** `Match Field`, **Field** `type`, **Value** `vzdump`.
4. **Targets to Notify:** tick **pushimo**.
5. Click **OK**.

> 💡 **Only failed backups?** Add a second rule in the same matcher: **Node type** `Match Severity`, **Severities to Match** `Error`. Good nights stay quiet.

### Step 6: Check your backup jobs

Go to **Datacenter › Backup**, double-click each job, open the **Notifications** tab and select **Use global notification settings**. New jobs use it already. Jobs set to *Use sendmail to send an email (legacy)* skip your matcher, so they never reach your phone.

## What the alerts look like

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/alerts-dark.svg">
  <img src="assets/alerts-light.svg" alt="Proxmox backup notifications on a phone lock screen: Backup OK on pve1 from yesterday, then Backup failed on pve1 on top with a red High tag" width="100%">
</picture>
</p>

- **Backup worked:** `Backup OK on pve1`. Normal priority.
- **Backup failed:** `Backup failed on pve1`. High priority, red bar.
- **Test button:** `Test notification`.

## Test your key from a terminal (optional)

Want to check your key before you open Proxmox? [`test-push.sh`](test-push.sh) sends the same JSON the Webhook target sends. It runs fine on the Proxmox node itself, which also proves the node can reach Pushimo:

```bash
PUSHIMO_API_KEY=pak_live_YOUR_KEY bash test-push.sh        # a "Backup failed" test push
PUSHIMO_API_KEY=pak_live_YOUR_KEY bash test-push.sh ok     # a "Backup OK" test push
```

It prints `OK: Pushimo answered 202` and the push appears on your phone.

## Customize it

**One source per cluster:** change `"source": "Proxmox"` to `"Proxmox Home"`, `"Proxmox Office"`… Pushimo groups notifications by source in the app.

**Make good backups silent on the lock screen:** change `normal` to `low` in the last line of the body.

**Other Proxmox alerts:** remove the matcher rule, or add types such as `replication`, `fencing` or `package-updates`. Those events keep Proxmox's own title.

## Is it free?

Yes. The Pushimo Free plan includes **100 sends per month**. One nightly backup job uses about **30**. Several jobs or nodes? Use the "only failures" rule, or see [pricing](https://pushimo.com/pricing/) for more sends and devices.

## Troubleshooting

- **Test fails with 401.** The key is wrong or missing. The secret must be named exactly `key` and the header value must be `Bearer {{ secrets.key }}`.
- **Test fails with 400 or 422.** The body was changed, or the `Content-Type` header is missing. Paste both again exactly.
- **Test fails with 402.** You used all your monthly sends. Wait for the monthly reset or [upgrade](https://pushimo.com/pricing/).
- **Timeout or connection error.** The node can't reach `api.pushimo.com`. Check DNS, gateway and firewall. If you need a proxy, set it in **Datacenter › Options › HTTP proxy**. Running `test-push.sh` on the node shows the same problem faster.
- **Test works, backups send nothing.** Check the matcher (`type` = `vzdump`, **pushimo** ticked) and the job's **Notifications** tab (Step 6). Errors are written to the system log: `journalctl --since today | grep -i notif`.
- **Pushes arrive, but emails too.** That is the built-in matcher that mails root. Keep it as a second channel, or disable it under **Notification Matchers**.
- **Test works, nothing on the phone.** Check that your phone is linked in the Pushimo app and that notifications are allowed for Pushimo.

## FAQ

**How do I get Proxmox backup notifications on my phone?**
Add a Webhook notification target in Proxmox VE (Datacenter › Notifications) that posts to the Pushimo API with the body in this repo, then add a matcher for `type = vzdump`. Every backup job result shows up as a push in the Pushimo app.

**Can I get a push only when a Proxmox backup fails?**
Yes. Add a Match Severity rule set to Error in the matcher, next to `type = vzdump`.

**Which Proxmox VE version do I need?**
8.3 or newer. Older versions only send email notifications; those can reach your phone with [email to push notifications](https://pushimo.com/email-to-push-notification/).

**Does it work with Proxmox Backup Server?**
Yes. Proxmox Backup Server 3.3 and newer has the same Webhook target under Configuration › Notifications. Use the same URL, headers, secret and body, and match the job types you care about, such as `verification`, `sync` or `prune`.

**Why not send the full backup log?**
Proxmox's message contains the whole log, often thousands of characters, which doesn't fit a phone notification. The push tells you *what* happened; the log in **Tasks** tells you *why*.

**Is my API key safe in Proxmox?**
Yes. As a secret it lives in `/etc/pve/priv/notifications.cfg`, readable only by root, and is only sent to Pushimo over HTTPS. If you think it leaked, delete it in your Pushimo dashboard and create a new one.

**Does it work on a cluster?**
Yes. Notification settings are cluster-wide, and the title shows which node ran the backup.

## More guides

- [Proxmox backup notifications, full illustrated guide](https://pushimo.com/proxmox-backup-notifications/)
- [Uptime Kuma push notifications](https://github.com/pushimo/uptime-kuma-push-notifications)
- [Free website downtime alerts](https://github.com/pushimo/website-downtime-alerts)
- [Turn webhooks into push notifications](https://pushimo.com/webhooks-to-push-notifications/)
- [Push notification API](https://pushimo.com/push-notification-api/)
- [Pushimo documentation](https://pushimo.com/docs/)
- [Proxmox VE notifications documentation](https://pve.proxmox.com/pve-docs/chapter-notifications.html)

## License

[MIT](LICENSE). Free to use, copy and change.

---

<p align="center"><b>Pushimo</b> · Push notifications to your phone and desktop from websites, servers, scripts and apps · <a href="https://pushimo.com/">pushimo.com</a></p>
