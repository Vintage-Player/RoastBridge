# RoastBridge for Mac

See your Skywalker Delta’s temperatures in Artisan and reconnect between batches without pairing your roaster again.

<!-- mac-downloads -->
[![Download RoastBridge for Mac](docs/download-mac.svg)](https://github.com/Vintage-Player/RoastBridge/releases/download/v0.1.8-alpha/RoastBridge-0.1.8-alpha-universal.dmg)

[Download for Mac (.dmg)](https://github.com/Vintage-Player/RoastBridge/releases/download/v0.1.8-alpha/RoastBridge-0.1.8-alpha-universal.dmg) · [ZIP](https://github.com/Vintage-Player/RoastBridge/releases/download/v0.1.8-alpha/RoastBridge-0.1.8-alpha-universal.zip) · [What’s new in v0.1.8-alpha](https://github.com/Vintage-Player/RoastBridge/releases/tag/v0.1.8-alpha)
<!-- /mac-downloads -->

**macOS 12 Monterey or newer from version 0.1.9** · One download works on both Apple Silicon and Intel Macs.

On Monterey, the test build opened successfully. Artisan and Bluetooth on Monterey still need testing. Earlier builds require macOS 14.

**To install**, open the downloaded DMG and drag **RoastBridge** into **Applications**. Open it from there. This is a test version. Apple hasn’t notarized it, so your Mac may block it.

## User guide

**New to RoastBridge?** Start with the short practice run below. If you already set it up, skip to [your next roast](#your-next-roast).

> [!WARNING]
> **On a real Delta, pressing ON in Artisan can start the heater and drum immediately.** Stay with the roaster. Disconnecting the app does not switch off the heat. Follow the [Delta manual](https://www.topcoffee.net/media/coffee/datasheets/SKYWALKER-Delta-Coffee-Roaster_Manual_topcoffee.pdf#page=13) for preheating, shutdown and cooling.

### Practice with the roaster switched off

You’ll need two apps open on your Mac. **RoastBridge** supplies the readings. **Artisan** shows them on your roast chart. No beans or Bluetooth connection needed for this step.

1. In **RoastBridge**, choose **Simulator** and click **Start simulator**. When you see **Waiting for Artisan**, click **Copy path**.
2. In **Artisan**, keep your usual Delta settings. If you’re starting from scratch, select **Arduino TC4** under **Config → Device** for this practice run.
3. Go to **Config → Port → ET/BT**. Make a note of your old **Comm Port** setting. Click inside that box, press **⌘A** and then **⌘V**. Click **OK**. You can paste even if the name isn’t in the list.
4. Click **ON** in Artisan. Look for two changing numbers near room temperature. **BT** means bean temperature and **ET** means air temperature. These readings come from the simulator.
5. Click **OFF** in Artisan, then **Stop simulator** in RoastBridge.

### Connect your Delta for the first time

Use your usual Delta settings in Artisan. If all you’ve done is the practice run, set up the manufacturer’s Artisan profile before using the real roaster.

1. **Pair once.** Enable Bluetooth on the Delta. On your Mac, open **System Settings → Bluetooth** and pair **AKROASTER** if needed. Keep the Mac close to the roaster.
2. **Choose the roaster.** In RoastBridge select **Bluetooth · Experimental**. Allow Bluetooth access if prompted. Click **Refresh** and select your Delta. Close any other app that connects to the roaster.
3. **Prepare the connection.** When you’re ready to preheat, click **Connect… → Arm port**, then **Copy path**. You have 90 seconds to connect. If the time runs out, repeat this step.
4. **Switch Artisan to real temperatures.** Go back to **Config → Port → ET/BT**. Paste into **Comm Port** with **⌘A**, **⌘V**. The name must end in **/Roaster**. If it says **/Simulator**, you’re still seeing practice data. Click **OK**.
5. **Start only when ready to heat.** Stay at the controls and press **ON** in Artisan. Look for **Bluetooth connected** in RoastBridge. Compare BT and ET with the roaster’s display before relying on them.

### Your next roast

If you haven’t changed the **Comm Port** setting, leave it as it is. Check that it ends in **/Roaster**.

| What RoastBridge shows | What to do |
| --- | --- |
| **Waiting for Artisan** in Bluetooth mode | When you’re ready to preheat, press **ON** in Artisan. |
| **Stopped** or **Ready** | Select your Delta and click **Connect… → Arm port** first. |
| **Check connection** | Check the roaster at its panel. Read **Activity** before trying again. |

After Artisan closes the connection, RoastBridge waits **90 seconds** for the next one. When you’re finished, follow the roaster’s cooling and shutdown procedure. Click **Disconnect** in RoastBridge to prevent another connection.

### If something goes wrong

- **Can’t find AKROASTER?** Move your Mac closer, check pairing in System Settings and click **Refresh**.
- **“Unable to open serial port”?** Check that RoastBridge is waiting. Click **Copy path** and paste again into **Comm Port**.
- **Temperatures look wrong?** Check the roaster’s own display first. Verify that Artisan’s setting ends in **/Roaster**. If readings disagree, stop relying on the app.
- **Still stuck?** [Ask for help](https://github.com/Vintage-Player/RoastBridge/issues). Include your Mac model, macOS version, Artisan version and what you saw in **Activity**. Hide personal details in screenshots.

### Get updates

From version 0.1.8, choose **RoastBridge → Check for Updates…** in the Mac menu bar. **About RoastBridge** also links to this guide. Earlier versions can use the [download button at the top](#roastbridge-for-mac). After shutdown and cooling, quit RoastBridge before replacing it in Applications.

### Enjoying RoastBridge?

[Buy me a coffee](https://buymeacoffee.com/lukis) ☕ If you’ve already contributed, choose **I donated** in the reminder. From the second reminder, **Don’t show again** turns reminders off on this Mac.

RoastBridge is an independent experimental project. [Technical details and build instructions](docs/development.md)
