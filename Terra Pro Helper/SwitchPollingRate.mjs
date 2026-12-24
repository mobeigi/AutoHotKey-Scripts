import { writeFile } from "node:fs/promises";
import { createRequire } from "node:module";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const [bridgeDir, resultPath, action, requestedRate] = process.argv.slice(2);

try {
    const response = await accessPollingRate(bridgeDir, action, Number(requestedRate));
    await writeFile(resultPath, String(response ?? ""));
} catch (error) {
    process.exitCode = 1;
    await writeFile(resultPath, error.message);
}

async function accessPollingRate(bridgeDir, action, requestedRate) {
    const presets = [250, 1000, 8000];
    const wiredProductId = 0xf522;
    const receiverProductId = 0xf523;
    const require = createRequire(join(bridgeDir, "package.json"));
    const { devices } = require("node-hid");

    // Prefer the wired mouse when its RapidSync receiver is also plugged in.
    const interfaces = devices().filter(device =>
        device.vendorId === 0x3554 && device.interface === 1 && device.usagePage === 0xff02 && device.usage === 2
    );
    let candidates = interfaces.filter(device => device.productId === wiredProductId);
    if (candidates.length === 0)
        candidates = interfaces.filter(device => device.productId === receiverProductId);
    if (candidates.length !== 1)
        throw new Error("Expected exactly one wired Terra Pro or RapidSync configuration interface.");

    // The upstream driver uses browser timers even when run through node-hid.
    globalThis.window = globalThis;
    const { HidDeviceAdapter } = await import(pathToFileURL(join(bridgeDir, "src", "hid-device-adapter.mjs")));
    const { TeevolutionHidClient } = await import(pathToFileURL(join(
        bridgeDir, "node_modules", "@openmouse", "protocol", "dist", "drivers", "teevolution", "hid.js"
    )));

    // Use the one configuration collection that worked on both connections.
    const client = new TeevolutionHidClient(new HidDeviceAdapter(candidates));
    try {
        const status = await client.readStatus();
        const current = status.pollingRateHz;
        const supported = status.supportedPollingRates;
        if (action === "status")
            return `${current}|${supported.join(",")}`;

        if (action === "set") {
            if (!supported.includes(requestedRate))
                throw new Error(`${requestedRate} Hz is not supported by the current connection.`);
            return requestedRate === current ? null : await client.setPollingRate(requestedRate);
        }

        if (action !== "next")
            throw new Error(`Unknown polling rate action: ${action}`);

        const availablePresets = presets.filter(rate => supported.includes(rate));
        const next = availablePresets.find(rate => rate > current) ?? availablePresets[0];
        if (next === undefined || next === current)
            return null;

        return await client.setPollingRate(next);
    } finally {
        await client.close();
    }
}
