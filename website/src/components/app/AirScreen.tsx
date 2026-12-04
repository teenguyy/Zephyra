import { Activity, Bluetooth, Clock, Droplet, SlidersHorizontal, Thermometer, Wind, CircleDot, Sparkles } from "lucide-react";
import { DustGauge } from "./DustGauge";
import { DemoBadge } from "@/components/ui/DemoBadge";
import { demoReading as d, site, verified } from "@/config/site";

/**
 * Faithful HTML recreation of the ZEPHYRA app's "Air" screen, using the
 * app's own demo values. Rendered in code so it stays sharp at any size.
 */
export function AirScreen() {
  return (
    <div className="relative flex h-full flex-col bg-[#0b0c0d] text-ink">
      {/* status bar */}
      <div className="flex items-center justify-between px-5 pt-3 text-[0.62rem] text-mute">
        <span>{d.updatedAt}</span>
        <span className="flex items-center gap-1" aria-hidden>
          <span className="h-1.5 w-3 rounded-sm bg-mute/60" />
          <span className="h-1.5 w-4 rounded-sm bg-mute/60" />
        </span>
      </div>

      <div className="flex-1 space-y-3 overflow-hidden px-4 pt-3 pb-24">
        {/* header */}
        <div className="flex items-start justify-between">
          <div>
            <p className="text-[0.7rem] text-mute">Good evening</p>
            <p className="font-display text-xl font-bold tracking-[0.28em]">{site.name}</p>
          </div>
          <DemoBadge className="mt-1 !text-[0.6rem]" />
        </div>

        {/* gauge card */}
        <div className="relative overflow-hidden rounded-2xl border border-line bg-[#141617] px-6 pt-4 pb-3">
          <div aria-hidden className="absolute inset-x-0 top-6 mx-auto h-40 w-40 rounded-full bg-amber/20 blur-3xl" />
          <div className="relative mx-auto w-[78%]">
            <DustGauge value={d.dustIndex} max={d.gaugeMax} label={d.dustLabel} size="sm" />
          </div>
          <p className="relative mt-1 text-center text-[0.58rem] text-mute">
            {verified.dustSensor} · {d.sensorMillivolts} mV · updated {d.updatedAt}
          </p>
        </div>

        {/* last reading */}
        <div className="flex items-center gap-3 rounded-2xl border border-line bg-[#141617] px-3.5 py-3">
          <Clock className="size-4 shrink-0 text-teal" aria-hidden />
          <div className="min-w-0 flex-1">
            <p className="text-[0.75rem] font-semibold">Last reading: {d.lastReadingSecondsAgo} s ago</p>
            <p className="text-[0.6rem] text-mute">{verified.deviceName} reads every {verified.readIntervalSeconds} s</p>
          </div>
          <span className="rounded-full bg-teal/15 px-3 py-1.5 text-[0.65rem] font-semibold text-teal">Read now</span>
        </div>

        <p className="pt-1 text-[0.6rem] font-semibold tracking-[0.18em] text-mute uppercase">
          Environment · {verified.envSensor}
        </p>

        <div className="grid grid-cols-2 gap-2.5">
          <EnvTile icon={<Thermometer className="size-3 text-[#1a1206]" />} tone="bg-amber" label="Temperature" value={d.temperatureC.toFixed(1)} unit="°C" />
          <EnvTile icon={<Droplet className="size-3 text-white" />} tone="bg-[#3d7be0]" label="Humidity" value={String(d.humidityPct)} unit="%" />
          <EnvTile icon={<CircleDot className="size-3 text-[#1a1206]" />} tone="bg-amber/80" label="Feels like" value={d.feelsLikeC.toFixed(1)} unit="°C" />
          <EnvTile icon={<Sparkles className="size-3 text-teal" />} tone="bg-teal/20" label="Dew point" value={d.dewPointC.toFixed(1)} unit="°C" />
        </div>
      </div>

      {/* bottom tab bar */}
      <nav aria-label="App tabs (preview)" className="absolute inset-x-3 bottom-3 grid grid-cols-4 rounded-2xl border border-line bg-[#141617]/95 px-1 py-2 backdrop-blur">
        {[
          { l: verified.appTabs[0], I: Wind, active: true },
          { l: verified.appTabs[1], I: Activity },
          { l: verified.appTabs[2], I: Bluetooth },
          { l: verified.appTabs[3], I: SlidersHorizontal },
        ].map(({ l, I, active }) => (
          <span key={l} className="flex flex-col items-center gap-1">
            <span className={`grid h-6 w-10 place-items-center rounded-full ${active ? "bg-teal/20 text-teal" : "text-mute"}`}>
              <I className="size-3.5" aria-hidden />
            </span>
            <span className={`text-[0.55rem] ${active ? "font-semibold text-ink" : "text-mute"}`}>{l}</span>
          </span>
        ))}
      </nav>
    </div>
  );
}

function EnvTile({ icon, tone, label, value, unit }: { icon: React.ReactNode; tone: string; label: string; value: string; unit: string }) {
  return (
    <div className="rounded-2xl border border-line bg-[#141617] p-3">
      <div className="flex items-center gap-2">
        <span className={`grid size-5 place-items-center rounded-md ${tone}`} aria-hidden>{icon}</span>
        <span className="text-[0.65rem] text-ink/90">{label}</span>
      </div>
      <p className="mt-3 font-display text-xl font-bold">
        {value} <span className="text-[0.6rem] font-normal text-mute">{unit}</span>
      </p>
    </div>
  );
}
