import { AlertTriangle, Bike, Building2, Cpu, GraduationCap, Lightbulb, Radio, Smartphone, Target } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { verified } from "@/config/site";

export function Summary() {
  return (
    <section id="summary" aria-labelledby="summary-title" className="section bg-[linear-gradient(180deg,transparent,var(--color-bg-2)_20%,var(--color-bg-2)_80%,transparent)]">
      <div className="container-z">
        <SectionHeading
          id="summary-title"
          index="02"
          eyebrow="Project summary"
          title={<>One system, <span className="text-mute">end to end.</span></>}
          intro="ZEPHYRA is a smart wearable personal air purifier with wireless air-quality monitoring. Here is the whole idea on one page."
        />

        <div className="grid auto-rows-[minmax(0,auto)] gap-4 md:grid-cols-6">
          <Card className="md:col-span-3" icon={<AlertTriangle />} k="Problem">
            Air quality is usually reported for a whole city, from fixed stations. It says little about the air
            around one person: on a dusty road, in a crowded room or near construction.
          </Card>
          <Card className="md:col-span-3" icon={<Lightbulb />} k="Proposed solution" accent>
            Put purification and sensing on the person. A wearable cleans the air close to the wearer and measures it,
            and a phone app makes the readings clear and keeps a history.
          </Card>

          <Card className="md:col-span-2" icon={<Cpu />} k="The device">
            The wearable <b className="text-ink">{verified.deviceName}</b> carries a{" "}
            <b className="text-ink">{verified.dustSensor}</b> optical dust sensor and an{" "}
            <b className="text-ink">{verified.envSensor}</b> temperature-and-humidity sensor, alongside the
            personal purification unit.
          </Card>
          <Card className="md:col-span-2" icon={<Radio />} k="Wireless link">
            The {verified.deviceName} takes a reading every {verified.readIntervalSeconds} seconds and sends it
            wirelessly to the phone. You can also ask for a fresh reading at any time with <b className="text-ink">Read now</b>.
          </Card>
          <Card className="md:col-span-2" icon={<Smartphone />} k="The app">
            Four tabs: <b className="text-ink">{verified.appTabs.join(", ")}</b>. A dust-index gauge, environment
            readings, past readings and device management.
          </Card>

          <Reveal className="glass relative overflow-hidden rounded-[var(--radius-card)] p-7 sm:p-9 md:col-span-6">
            <div className="flex items-center gap-3">
              <span className="grid size-10 place-items-center rounded-xl bg-teal/15 text-teal"><Target className="size-5" aria-hidden /></span>
              <h3 className="text-xl font-semibold">Where it could help</h3>
            </div>
            <p className="mt-3 max-w-2xl text-mute">Situations where personal air awareness may be useful. These are intended uses, not tested results.</p>
            <ul className="mt-7 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
              {[
                { I: Bike, t: "Commuting", b: "Walking or cycling along busy, dusty roads." },
                { I: Building2, t: "Near construction", b: "Living or working close to building sites." },
                { I: GraduationCap, t: "Campus & classrooms", b: "Knowing the air in shared indoor spaces." },
                { I: Smartphone, t: "Everyday awareness", b: "Checking your surroundings at a glance." },
              ].map(({ I, t, b }) => (
                <li key={t} className="rounded-2xl border border-line bg-white/[0.02] p-5 transition-colors hover:border-teal/30 hover:bg-teal/[0.04]">
                  <I className="size-5 text-teal" aria-hidden />
                  <p className="mt-4 font-display font-semibold">{t}</p>
                  <p className="mt-1 text-sm text-mute">{b}</p>
                </li>
              ))}
            </ul>
          </Reveal>
        </div>
      </div>
    </section>
  );
}

function Card({ icon, k, children, className = "", accent }: { icon: React.ReactElement<{ className?: string }>; k: string; children: React.ReactNode; className?: string; accent?: boolean }) {
  return (
    <Reveal as="article" className={`glass group relative overflow-hidden rounded-[var(--radius-card)] p-7 sm:p-8 ${className}`}>
      {accent && <div aria-hidden className="absolute -right-20 -bottom-20 size-64 rounded-full bg-amber/15 blur-3xl" />}
      <div className="relative">
        <span className={`grid size-10 place-items-center rounded-xl ${accent ? "bg-amber text-[#1a1206]" : "bg-white/[0.06] text-amber"} [&>svg]:size-5`} aria-hidden>
          {icon}
        </span>
        <h3 className="mt-6 eyebrow !text-ink">{k}</h3>
        <p className="mt-3 leading-relaxed text-mute">{children}</p>
      </div>
    </Reveal>
  );
}
