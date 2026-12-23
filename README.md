# Bongo Cat - Typing Companion (for Mac)
Inspired by the Steam game Bongo Cat: https://store.steampowered.com/app/3419430/Bongo_Cat/

But it only supports Windows 😭

So I made my own (ﾉ>ω<)ﾉ
## Features: A cute cat that types with you!
<img width="498" height="306" alt="LeftHandDown" src="https://github.com/user-attachments/assets/eeec1031-8ebc-4c9f-88e8-43ff73663785" />

## Download
You need macOS 15.3 or later.

1. Download [BongoCatTyping.zip](https://github.com/yukicoder0509/BongoCat/releases/latest/download/BongoCatTyping.zip) and unzip it.
2. Move `BongoCatTyping.app` to your `Applications` folder and open it.
3. macOS will block the app the first time, because it isn't notarized by Apple. Close the warning, go to `System Settings` -> `Privacy & Security`, scroll down, and click `Open Anyway`.
4. When macOS asks for **Input Monitoring** access, turn on `BongoCatTyping` in `System Settings` -> `Privacy & Security` -> `Input Monitoring`. If macOS offers to quit and reopen the app, accept.

After an update, you may need to allow Input Monitoring again. If the cat doesn't react, see [Troubleshooting](#troubleshooting).

## Settings
Drag the cat to put it anywhere on your screen. To open Settings, click the cat, then press `⌘,`.

- **Size**: make the cat smaller or bigger, from 0.5x to 2x.
- **Character**: switch between Bongo Cat and your own characters.

<img width="400" alt="Settings window with a size slider and a character menu" src="docs/settings.png" />

### Make your own character
1. In Settings, click `Add…` and enter a name.
2. Click `Add Images or GIF…`, or drop your files into the image row. A GIF is split into its frames. A character can have 2 to 60 images.
3. Drag the images into order, and click `×` to remove the ones you don't need.
4. Set `Images per key press`, and click `Test Key Press` to try it.
5. Click `Save`.

<img width="520" alt="Character editor with a preview and a row of four Bongo Cat images" src="docs/character-editor.png" />

Each key press plays the next few images and then stops. After the last image, it starts again from the first. For example, Bongo Cat has 4 images and plays 2 per key press:

| Image | Picture |
|---|---|
| 1 | Both hands up |
| 2 | Left hand down |
| 3 | Both hands up |
| 4 | Right hand down |

The first key press plays 1-2-3, and the second plays 3-4-1.

Images with the same size and a transparent background look best.

## How to build the project
1. Download the source code from this repository.
2. Install Xcode if you don't have it yet.
3. Open the project in Xcode (select the folder in Xcode, or double-click `BongoCatTyping.xcodeproj`).
4. Build the project.
   - Find the `Product` menu in the top bar of Xcode. <img width="727" height="35" alt="圖片" src="https://github.com/user-attachments/assets/f99a7c86-6c3e-42cf-b09c-a0c21239122d" />
   - Click `Build` in the `Product` menu to build the app.

      <img width="295" height="627" alt="圖片" src="https://github.com/user-attachments/assets/56d7a8bd-1854-444e-847f-a508bc4cdd0c" />
5. You can find the app in the files on the left side of the window! Right-click on `BongoCatTyping.app` -> select `Show in Finder`.

   <img width="305" height="304" alt="圖片" src="https://github.com/user-attachments/assets/89cc7bea-8586-43d8-b1c6-505bfeacca81" />

6. Copy the app to your `Applications` folder and open it from there.
7. When macOS asks for **Input Monitoring** access, turn on `BongoCatTyping` in `System Settings` -> `Privacy & Security` -> `Input Monitoring`. If macOS offers to quit and reopen the app, accept.

Now type in any app, and the cat will type with you!

## Sign with your own Apple ID (optional)
You can build the app without an Apple developer account. However, macOS may then ask for Input Monitoring access again each time you rebuild. Signing with your own team avoids this, and a free Apple ID is enough.

1. In Xcode, go to `Settings` -> `Accounts` and add your Apple ID.
2. Select your team, click `Manage Certificates...`, then click `+` -> `Apple Development`.
3. Find your team ID by running this command. It is the 10-character value after `OU`.
   ```shell
   security find-certificate -c "Apple Development" -p | openssl x509 -noout -subject
   ```
4. Create a file named `Config/Local.xcconfig` with your team ID:
   ```
   DEVELOPMENT_TEAM = YOURTEAMID
   ```
5. Build the app again. If Xcode says the bundle identifier is not available, change it to something unique in the target's `Signing & Capabilities` tab.

`Config/Local.xcconfig` is ignored by git, so your team ID stays on your Mac. Don't choose a team in the `Signing & Capabilities` tab, because Xcode would save it in the project file, which git tracks.

## Troubleshooting
If the cat doesn't react to your typing, remove `BongoCatTyping` from the `Input Monitoring` list with the `-` button. Then reopen the app and allow access again.
