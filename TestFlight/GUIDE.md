# Sola Reader on TestFlight and the App Store

A step-by-step guide from this repository to testers and then to the App
Store. Steps 1–7 get the app to **internal testers** (you and up to 100 people
in your App Store Connect team, no review). Step 8 adds **external testers**
(up to 10,000 people by email or public link, after a short Beta App Review).
Step 11 submits the app to the **App Store**.

## What is already prepared in the repo

| File | Purpose |
| --- | --- |
| `Config/SolaReader-Info.plist` | `ITSAppUsesNonExemptEncryption = NO`. The app uses no encryption beyond what iOS provides, so App Store Connect won't ask the export compliance question for each build. |
| `SolaReader/PrivacyInfo.xcprivacy` | Privacy manifest: no tracking, no data collected, and the reasons for the two "required reason" APIs the app uses: `UserDefaults` (`CA92.1`) and file dates of files in the folder you picked (`3B52.1`). Builds without it get flagged with ITMS-91053. |
| `Config/ExportOptions-TestFlight.plist` | Tells Xcode to sign the archive for App Store Connect and upload it. |
| `build.sh --archive` | Archives a Release build into Xcode's archive folder, for uploading from the Organizer. |
| `build.sh --testflight` | Archives and uploads in one go. |
| `../fiddlehead.eu/sola-reader/` | App page, privacy policy and support page for the website (German and English). |
| `appstore/metadata.md` | Every store text, in German and English, with checked character counts. |
| `appstore/screenshots/` | iPhone 6.9″ and iPad 13″ screenshots, German and English. |
| This guide | The steps, plus the texts App Store Connect asks for (sections 4 and 8). |

Every archive gets a new build number from the date and time, such as
`20261121.1430`. The version stays `1.0` (`MARKETING_VERSION` in the project)
until you change it.

Already checked: the app icon is 1024 × 1024 without alpha, the app builds for
the simulator without warnings, the bundle contains the privacy manifest, the
German translation and `ITSAppUsesNonExemptEncryption`, and iPad supports all
orientations. **Not yet checked:** a signed archive. That needs your team and
registers the bundle ID in your developer account, so it happens in step 5.

---

## Step 1: Check your Apple Developer account

TestFlight needs a **paid** Apple Developer Program membership (99 € per year).
The free Personal Team can't upload.

1. Open [developer.apple.com/account](https://developer.apple.com/account) and
   check **Membership details**. The team ID must be `Z4Z62632W2`, which is the
   team in `Config/Config.xcconfig`. If your paid team has a different ID, put
   it in `../sola-local.xcconfig` as `SOLA_TEAM = <ID>`.
2. Open [appstoreconnect.apple.com](https://appstoreconnect.apple.com) →
   **Business** (or **Agreements, Tax, and Banking**) and accept any pending
   agreements. For a free app, the Apple Developer Program License Agreement is
   enough. You don't need the paid apps agreement or tax forms.
3. Your role must be **Account Holder** or **Admin**. With a lower role, Xcode
   can't create the distribution certificate in step 5.

## Step 2: Sign in to Xcode

1. Xcode → **Settings…** → **Accounts**.
2. Add your Apple Account with **+** if it isn't listed.
3. Select the team. It must **not** say "(Personal Team)".

## Step 3: Freeze what you upload

```sh
./build.sh --sim        # compiles?
./build.sh              # try it on your own iPhone once more
git add -A && git commit -m "TestFlight 1.0"
```

After the upload in step 5, tag the commit with the build number it printed,
for example `git tag testflight-20261121.1430`.

## Step 4: Create the app in App Store Connect

1. App Store Connect → **Apps** → **+** → **New App**.
2. Fill in the form:

   | Field | Value |
   | --- | --- |
   | Platforms | iOS |
   | Name | `Sola Reader` (30 characters max, must be unique in the whole App Store; if it's taken, try `Sola Reader – Markdown`) |
   | Primary Language | German (or English, if most users read English) |
   | Bundle ID | `eu.fiddlehead.sola.reader` |
   | SKU | `eu.fiddlehead.sola.reader` (internal only, never shown) |
   | User Access | Full Access |

3. **If the bundle ID isn't in the list:** register it at
   [developer.apple.com/account/resources/identifiers](https://developer.apple.com/account/resources/identifiers/list):
   **+** → **App IDs** → **App** → **Explicit**, enter
   `eu.fiddlehead.sola.reader`, give it the description "Sola Reader", and
   leave all capabilities off. Then reload the New App form.
4. In the new app, open **App Information** and set the **Category** to
   *Productivity*, the second category to *Utilities*.

## Step 5: Upload the first build

Pick one of the three ways. **A** is the quickest.

### A. With the script (uses your Xcode account)

```sh
./build.sh --testflight
```

It prints two ✓ lines, for the archive and the upload. The first upload takes
longer, because Xcode creates an **Apple Distribution** certificate in your
account (managed by Apple, nothing to install).

### B. With Xcode's Organizer

```sh
./build.sh --archive
```

Then in Xcode: **Window** → **Organizer** → **Archives** → select *Sola Reader
\<build number\>* → **Distribute App** → **TestFlight & App Store** →
**Distribute**.

### C. With an App Store Connect API key (no Xcode login, also for CI)

1. App Store Connect → **Users and Access** → **Integrations** → **App Store
   Connect API** → **Team Keys** → **+**. Name it "Sola upload" and give it
   the **Admin** role. One key works for all Sola apps.
2. Download the `.p8` file. **This is only possible once.** Store it as
   `~/.appstoreconnect/private_keys/AuthKey_<KEY ID>.p8` and keep it out of
   git.
3. Note the **Key ID** and the **Issuer ID**, then run:

```sh
ASC_KEY_ID=<Key ID> ASC_ISSUER_ID=<Issuer ID> \
ASC_KEY_PATH=~/.appstoreconnect/private_keys/AuthKey_<Key ID>.p8 \
./build.sh --testflight
```

## Step 6: Wait for processing

App Store Connect → your app → **TestFlight**. The build appears as
*Processing* for 5–30 minutes, and Apple emails you when it's done. If Apple
finds a problem (icon, privacy manifest, Info.plist), the email names it with
an ITMS error number. Because of `ITSAppUsesNonExemptEncryption = NO`, there is
no "Missing Compliance" warning.

## Step 7: Internal testing (you and your team)

1. **TestFlight** → **Internal Testing** → **+** → create a group, for example
   "Team". Leave *Enable automatic distribution* on.
2. Add testers (they must be users of your App Store Connect team).
3. On the iPhone: install **TestFlight**, open the invitation, tap
   **Install**.

## Step 8: External testing (friends, family, anyone)

### 8.1 Put the privacy policy online

External testing and the App Store need a privacy policy URL. The pages are
ready in the website repository:

1. Read `../fiddlehead.eu/sola-reader/privacy.md` once and check that it
   describes the app as you want.
2. Commit and push the `fiddlehead.eu` repository. GitHub Pages publishes it.
3. After about a minute, the policy is at
   `https://fiddlehead.eu/sola-reader/privacy/` and support at
   `https://fiddlehead.eu/sola-reader/support/`.

### 8.2 Fill in the Test Information

**TestFlight** → **Test Information**. Fill it in for the primary language and
add the other one with the language menu.

**Beta App Description, German:**

```text
Sola Reader zeigt einen Ordner mit Markdown-Notizen als Baum und stellt jede Notiz schön dar – mit Tabellen, Aufgabenlisten, Code und Bildern. Links zwischen Notizen funktionieren, auch Wiki-Links. Die App liest nur und verändert nie eine Datei. Kein Konto, kein Server.
```

**Beta App Description, English:**

```text
Sola Reader shows a folder of Markdown notes as a tree and renders every note nicely – with tables, task lists, code and images. Links between notes work, including wiki links. The app only reads and never changes a file. No account, no server.
```

| Field | Value |
| --- | --- |
| Feedback Email | `support@fiddlehead.eu` |
| Marketing URL | `https://fiddlehead.eu/sola-reader/` |
| Privacy Policy URL | `https://fiddlehead.eu/sola-reader/privacy/` |
| Beta App Review contact | your first and last name, phone and email (only Apple sees these) |
| Sign-in required | **No** |

**Review Notes:**

```text
No account or sign-in. The quickest way to test: tap "Try the sample notes" on the first screen. This opens a small built-in folder of notes with links, wiki links, a table, a task list and an image. Alternatively, tap "Choose folder" and pick any folder that contains .md files (for example in iCloud Drive or On My iPhone). The app only reads files and never changes them. It makes no network requests of its own; web links open in Safari.
```

### 8.3 Create the group and submit

1. **TestFlight** → **External Testing** → **+** → create a group, for
   example "Beta".
2. **Builds** → **+** → choose the build and paste a *What to Test* text.
3. Submit for review. The first build of a version needs **Beta App Review**,
   usually less than a day.
4. When approved, add testers by email or turn on the **Public Link**.

**What to Test, German:**

```text
Danke fürs Testen! Bitte probiere vor allem:
• Deinen eigenen Notizen-Ordner wählen (iCloud Drive, „Auf meinem iPhone“).
• Ordner auf- und zuklappen, Notizen anheften, „Zuletzt geöffnet“.
• Links zwischen Notizen, Wiki-Links [[…]], Sprungmarken und Bilder.
• Die Suche nach Dateinamen und im Inhalt.
• Schriftgröße, Quelltext-Ansicht, Dark Mode, iPad quer.
Fehler bitte mit einem Screenshot melden: im TestFlight-Screenshot-Menü auf „Feedback senden“ tippen.
```

**What to Test, English:**

```text
Thanks for testing! Please try in particular:
• Choose your own notes folder (iCloud Drive, On My iPhone).
• Expand and collapse folders, pin notes, "Recently opened".
• Links between notes, wiki links [[…]], anchors and images.
• Searching file names and contents.
• Font size, source view, dark mode, iPad in landscape.
Please report bugs with a screenshot: take a screenshot and tap "Send Feedback" in the TestFlight menu.
```

Testers need **iOS 17** or later.

## Step 9: Read the feedback

**TestFlight** → **Feedback** shows screenshots with comments and crashes.
Crash logs open in Xcode under **Window** → **Organizer** → **Crashes**.

## Step 10: Next builds

1. Fix, commit, then run `./build.sh --testflight` again. The build number
   increases by itself.
2. For a new **version** (for example `1.1`), change `MARKETING_VERSION` in
   `SolaReader.xcodeproj/project.pbxproj`, in both project configurations.
3. TestFlight builds expire after **90 days**.

## Step 11: Submit to the App Store

1. App Store Connect → your app → **App Store** → version **1.0**.
2. Paste the texts from [`appstore/metadata.md`](../appstore/metadata.md) for
   German and English: name, subtitle, promotional text, description,
   keywords, support and marketing URL.
3. Upload the screenshots from `appstore/screenshots/de/` and `.../en/`:
   `iphone-*.png` under *iPhone 6.9″ Display*, `ipad-*.png` under *iPad 13″
   Display*.
4. **App Privacy** → *Data Not Collected*.
5. **Age Rating** → answer every question with *No / None* (4+).
6. **Pricing and Availability** → Free, all countries.
7. **App Review Information** → no sign-in, contact details, and the review
   notes from section 8.2.
8. **Build** → pick the TestFlight build, then **Add for Review** → **Submit**.
   Review usually takes a day or two. Choose *Automatically release* or
   release it by hand after approval.

---

## Troubleshooting

| Message | Cause and fix |
| --- | --- |
| `No Account for Team "Z4Z62632W2"` / `No signing certificate "iOS Distribution" found` | Xcode isn't signed in with an account of that team, or your role is too low. Repeat step 2. |
| `No profiles for 'eu.fiddlehead.sola.reader' were found` | The bundle ID is registered in another team. Register it in this team (step 4.3). |
| `No suitable application records were found` | The App Store Connect app (step 4) is missing or has a different bundle ID. |
| `The bundle version must be higher than the previously uploaded version` | You set `BUILD_NUMBER` by hand to a number already used. Leave it unset. |
| `ITMS-91053: Missing API declaration` | The app now uses another "required reason" API. Add it to `SolaReader/PrivacyInfo.xcprivacy`. |
| `ITMS-90717: Invalid large app icon` | The icon got an alpha channel. Regenerate it with `python3 tools/make_icon.py`. |
| Rejected under Guideline 2.1 (couldn't test) | Point the reviewer to "Try the sample notes" in the review notes. |
