# Running Nether from the MacBook

For the 2018 Intel MacBook Pro with macOS Sequoia, Xcode 26.3 and a free Apple account. You need about 40 GB of free
disk space.

What works where:

| | On this MacBook |
| --- | --- |
| Real Apple TV, iPad, iPhone | The full app |
| iPad and iPhone Simulator | The full app |
| Apple TV Simulator | `Nether TV Preview` only: the interface, no video. Two engine libraries have no Intel version for the Apple TV Simulator |

## 1. Prepare Xcode (once)

1. Open **Xcode**. If it asks to install components, click **Install**.
2. Open **Xcode > Settings** (⌘,) and choose **Components**.
3. Click **Get** next to **iOS** and next to **tvOS**. Each is a download of several GB. Wait for both.
4. In the same window choose **Accounts** (called **Apple Accounts** in some versions).
5. Click **+**, choose **Apple Account**, and sign in with your normal Apple Account.
6. Select your account, then click **Manage Certificates…**.
7. Click **+** at the bottom left and choose **Apple Development**. A line appears in the list. Click **Done**.

## 2. Get the code (once)

The repository is private, and GitHub Desktop is the simplest way to sign in.

1. Install **GitHub Desktop** from <https://desktop.github.com>. Open it and sign in to GitHub.
2. Choose **File > Clone Repository**, pick **Nether**, and click **Clone**. Note the folder, normally
   `Documents/GitHub/Nether`.
3. At the top, click **Current Branch** and choose the branch you were told to use. Once the work is merged that is
   `main`.

Later, to get new changes: open GitHub Desktop and click **Fetch origin**, then **Pull origin**.

## 3. Tell Xcode who you are (once)

1. In GitHub Desktop, choose **Repository > Open in Terminal**.
2. Paste this and press Return:

   ```bash
   bash Scripts/setup-signing.sh
   ```

3. When it asks for a **Bundle ID**, type something only you would use, such as `com.yourname.nether`. No spaces.
4. If macOS asks to allow access to your keychain, click **Allow**.

This writes `Config/Local.xcconfig`, which git ignores. In Xcode, do **not** pick a team under
**Signing & Capabilities**: that would write your team into the shared project.

## 4. First run in the Simulator

1. In GitHub Desktop, choose **Repository > Show in Finder**, then double-click **Nether.xcodeproj**.
2. If Xcode asks whether you trust the project, click **Trust and Open**.
3. Wait for the package list at the bottom of the left sidebar to finish loading. The first time downloads about 1 GB.
4. At the top centre are two menus: the **scheme** (what to run) and the **destination** (where to run it).
   Choose the scheme **Nether** and any **iPad Pro** under *iOS Simulators*.
5. Press **⌘R**. The first build compiles the whole player engine and is slow on this Mac. Later builds are much
   faster.
6. For the TV interface, choose the scheme **Nether TV Preview**, an **Apple TV 4K** Simulator, and press **⌘R**. Use
   the arrow keys, Return and Esc as the remote.

You should see invented films and shows. That is sample data, switched on for runs from Xcode.

## 5. Run on the Apple TV

Keep the MacBook and the Apple TV on the same network.

1. On the Apple TV, open **Settings > Remotes and Devices > Remote App and Devices** and leave that screen open.
2. In Xcode, choose **Window > Devices and Simulators** and click **Devices**.
3. The Apple TV appears on the left. Select it, click **Pair**, and type the code shown on the TV. If macOS asks
   whether Xcode may find devices on your local network, click **Allow**.
4. On the Apple TV, open **Settings > Privacy & Security > Developer Mode**, turn it on, and let it restart.
5. In Xcode, choose the scheme **Nether TV** (not Preview) and your Apple TV as the destination.
6. Press **⌘R**. If macOS asks for your keychain password, that is your Mac login password. Click **Always Allow**.
7. If the TV says the developer is not trusted, look in **Settings > General** on the Apple TV for the entry with your
   Apple Account, choose **Trust**, and press **⌘R** again.
8. Open **Settings** in Nether. It should list `DualLayerDolbyVision` and `TrueHDObjectAudio` as
   **Built In**, except `DTSXObjectAudio`, which Xcode 26.3 cannot compile. DTS:X plays without its height channels in
   builds from this MacBook; builds made with Xcode 27 have them.

## 6. Run on the iPad or iPhone

1. Connect it with a cable, unlock it, and tap **Trust**.
2. In Xcode, choose the scheme **Nether** and your device, and press **⌘R**. The first try stops and asks for Developer
   Mode.
3. On the device, open **Settings > Privacy & Security > Developer Mode**, turn it on, and restart.
4. Press **⌘R** again. If the app will not open, go to **Settings > General > VPN & Device Management**, tap your
   account, and tap **Trust**.

## Things to know

- **The app stops opening after 7 days.** That is Apple's limit for free accounts. Press **⌘R** again to renew it.
- A free account can have three of its apps on a device at a time.
- **Installing may fail on devices with version 27.** Apple lists Xcode 26.3 for devices up to 26.2. Try it once. If
  Xcode says it does not support the device's version, stop and send the exact message. TestFlight is the way round.

## If something fails

| Message | What to do |
| --- | --- |
| *Signing for "Nether" requires a development team* | Repeat step 3, then close and reopen the project |
| *Failed to register bundle identifier* | Someone uses that name. Delete `Config/Local.xcconfig` and repeat step 3 with another |
| *No Apple Development certificate found* | Repeat step 1, points 6 and 7 |
| The Apple TV does not appear | Check that both are on the same network, then reopen the Remote App and Devices screen |
| Package errors | **File > Packages > Reset Package Caches** and wait |
| Anything else | Open the Report navigator (⌘9), click the failed build, and copy the red text |
