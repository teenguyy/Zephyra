import { site, verified } from "./site";
import { isDownloadAvailable } from "./release";

/**
 * FAQ content. Answers only state what is verified; anything unconfirmed says so.
 * Edit freely as the app team confirms details.
 */
export const faq: { q: string; a: string }[] = [
  {
    q: `What is ${site.name}?`,
    a: `${site.name} is a smart wearable personal air purifier with wireless air-quality monitoring. The wearable (the ${verified.deviceName}) purifies and measures the air around you, and a companion Android app shows what it measures.`,
  },
  {
    q: "What does the application do?",
    a: `The app shows a dust index on a gauge with a plain-language level, plus temperature, humidity, feels-like temperature and dew point. It has four tabs: ${verified.appTabs.join(", ")}, for live readings, past readings, connecting your device and settings.`,
  },
  {
    q: "How does the wearable device work?",
    a: `The ${verified.deviceName} carries a ${verified.dustSensor} optical dust sensor and a ${verified.envSensor} temperature-and-humidity sensor, together with a personal purification unit. It takes a reading every ${verified.readIntervalSeconds} seconds.`,
  },
  {
    q: "How does wireless monitoring work?",
    a: `The ${verified.deviceName} sends its readings wirelessly to your phone. You pair it in the app's Devices tab, which uses ${verified.wirelessLink}. The app shows when the last reading arrived, and you can tap "Read now" for a fresh one.`,
  },
  {
    q: "What is the dust index?",
    a: `A single number that summarises how much dust the ${verified.dustSensor} sensor detects, shown with a level such as "Moderate". The app also shows the sensor's raw output in millivolts. The exact scale and level thresholds are defined by the app.`,
  },
  {
    q: "Can I view previous readings?",
    a: "Yes. The app has a dedicated History tab for past readings.",
  },
  {
    q: "How can I download the application?",
    a: isDownloadAvailable
      ? `Go to the Download section on this page and tap "Download ${site.name} APK".`
      : "The Android APK will be available in the Download section on this page as soon as the first public version is released.",
  },
  {
    q: "How do I install the APK?",
    a: "Open the downloaded file on your Android phone. If Android asks, allow installs from your browser for this install, then tap Install and open the app. Step-by-step instructions are in the Download section.",
  },
  {
    q: "Is ZEPHYRA available on Google Play Store?",
    a: `Not at the moment. ${site.name} is distributed as an Android APK from this official website only. It is not on Google Play, the App Store or the Microsoft Store.`,
  },
  {
    q: "Does the application require internet connectivity?",
    a: `You need internet to download the APK. Readings travel from the ${verified.deviceName} to your phone over a direct wireless link. Whether any app feature needs an internet connection hasn't been confirmed yet; this answer will be updated once it is.`,
  },
  {
    q: "How can I report a bug?",
    a: 'Use the Feedback form below and choose "Bug Report". Tell us what you did, what you expected and what happened. No account is needed.',
  },
  {
    q: "How can I contact the development team?",
    a: site.contactEmail
      ? `Email us at ${site.contactEmail}, or use the Feedback form below.`
      : "Use the Feedback form below. Add your email if you'd like a reply (it's optional).",
  },
];
