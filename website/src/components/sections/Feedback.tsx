"use client";

import { useEffect, useRef, useState } from "react";
import { AnimatePresence, motion } from "motion/react";
import { AlertCircle, CheckCircle2, Loader2, Lock, Send, Star, X } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { isSupabaseConfigured } from "@/config/integrations";
import { site } from "@/config/site";
import {
  FEEDBACK_CATEGORIES,
  LIMITS,
  submitFeedback,
  validateFeedback,
  type FeedbackErrors,
  type FeedbackInput,
} from "@/lib/feedback";

const EMPTY: FeedbackInput = { name: "", email: "", category: "", message: "", rating: null };
const MIN_FILL_MS = 3000; // bots submit instantly
const COOLDOWN_MS = 60_000; // after a successful send, per browser
const COOLDOWN_KEY = "zephyra-feedback-last";

type Status = "idle" | "submitting" | "success" | "error";

export function Feedback() {
  const [data, setData] = useState<FeedbackInput>(EMPTY);
  const [errors, setErrors] = useState<FeedbackErrors>({});
  const [status, setStatus] = useState<Status>("idle");
  const [serverMsg, setServerMsg] = useState("");
  const [honey, setHoney] = useState("");
  const startedAt = useRef<number>(0);
  const formRef = useRef<HTMLFormElement>(null);
  const successRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    startedAt.current = Date.now();
  }, []);
  useEffect(() => {
    if (status === "success") successRef.current?.focus();
  }, [status]);

  const set = <K extends keyof FeedbackInput>(k: K, v: FeedbackInput[K]) => {
    setData((d) => ({ ...d, [k]: v }));
    if (errors[k]) setErrors((e) => ({ ...e, [k]: undefined }));
  };

  async function onSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (status === "submitting") return;

    const errs = validateFeedback(data);
    setErrors(errs);
    if (Object.keys(errs).length) {
      const first = Object.keys(errs)[0];
      formRef.current?.querySelector<HTMLElement>(`[data-field="${first}"]`)?.focus();
      return;
    }

    // Honeypot filled: pretend nothing happened, send nothing.
    if (honey) return;

    if (Date.now() - startedAt.current < MIN_FILL_MS) {
      setStatus("error");
      setServerMsg("That was quick! Please take a moment to review your message, then send it again.");
      return;
    }
    try {
      const last = Number(localStorage.getItem(COOLDOWN_KEY) || 0);
      if (Date.now() - last < COOLDOWN_MS) {
        setStatus("error");
        setServerMsg("You just sent feedback. Please wait a minute before sending more.");
        return;
      }
    } catch {
      /* storage unavailable: rely on the server-side limit */
    }

    setStatus("submitting");
    setServerMsg("");
    const result = await submitFeedback(data);
    if (result.ok) {
      try {
        localStorage.setItem(COOLDOWN_KEY, String(Date.now()));
      } catch {}
      setStatus("success");
      setData(EMPTY);
    } else {
      setStatus("error");
      setServerMsg(result.message);
    }
  }

  const remaining = LIMITS.messageMax - data.message.length;

  return (
    <section id="feedback" aria-labelledby="feedback-title" className="section">
      <div aria-hidden className="pointer-events-none absolute inset-x-0 bottom-0 -z-10 h-2/3 bg-[radial-gradient(60%_60%_at_50%_100%,rgba(38,184,169,.1),transparent)]" />
      <div className="container-z grid gap-12 lg:grid-cols-[0.85fr_1.15fr]">
        <div>
          <SectionHeading
            id="feedback-title"
            index="09"
            eyebrow="Feedback"
            title={<>Help us <span className="text-gradient">breathe better.</span></>}
            intro={`Bugs, ideas or first impressions: tell us anything about ${site.name}. No account, no login. Name and email are optional.`}
          />
          <Reveal className="space-y-3 text-sm text-mute">
            <p className="flex items-center gap-2"><Lock className="size-4 text-teal" aria-hidden />Your feedback is only visible to the {site.name} team.</p>
            <p className="flex items-center gap-2"><CheckCircle2 className="size-4 text-teal" aria-hidden />Add an email only if you&apos;d like a reply.</p>
          </Reveal>
        </div>

        <Reveal className="glass relative overflow-hidden rounded-[2rem] p-6 sm:p-9">
          <AnimatePresence mode="wait" initial={false}>
            {status === "success" ? (
              <motion.div
                key="ok"
                ref={successRef}
                tabIndex={-1}
                role="status"
                initial={{ opacity: 0, scale: 0.96 }}
                animate={{ opacity: 1, scale: 1 }}
                exit={{ opacity: 0 }}
                transition={{ duration: 0.5, ease: [0.16, 1, 0.3, 1] }}
                className="flex min-h-[28rem] flex-col items-center justify-center text-center outline-none"
              >
                <motion.span
                  initial={{ scale: 0 }}
                  animate={{ scale: 1 }}
                  transition={{ type: "spring", stiffness: 260, damping: 16, delay: 0.1 }}
                  className="grid size-20 place-items-center rounded-full bg-teal/15 text-teal shadow-[0_0_60px_rgba(38,184,169,.35)]"
                >
                  <CheckCircle2 className="size-10" aria-hidden />
                </motion.span>
                <p className="mt-8 max-w-sm font-display text-2xl font-semibold text-balance">
                  Thank you for helping us make {site.name} better.
                </p>
                <button type="button" onClick={() => { setStatus("idle"); startedAt.current = Date.now(); }} className="mt-8 rounded-full border border-line-strong px-5 py-2.5 text-sm hover:bg-white/[0.05]">
                  Send more feedback
                </button>
              </motion.div>
            ) : (
              <motion.form
                key="form"
                ref={formRef}
                onSubmit={onSubmit}
                noValidate
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                className="space-y-6"
                aria-describedby={!isSupabaseConfigured ? "fb-offline" : undefined}
              >
                {!isSupabaseConfigured && (
                  <p id="fb-offline" className="flex items-start gap-2 rounded-2xl border border-amber/25 bg-amber/[0.06] p-4 text-sm text-mute">
                    <AlertCircle className="mt-0.5 size-4 shrink-0 text-amber" aria-hidden />
                    Feedback isn&apos;t connected yet, so messages can&apos;t be sent right now.
                  </p>
                )}

                {/* Honeypot: hidden from people, tempting to bots */}
                <div aria-hidden className="absolute left-[-9999px] h-px w-px overflow-hidden">
                  <label>Website<input tabIndex={-1} autoComplete="off" value={honey} onChange={(e) => setHoney(e.target.value)} name="website" /></label>
                </div>

                <div className="grid gap-5 sm:grid-cols-2">
                  <Field label="Name" optional error={errors.name} htmlFor="fb-name">
                    <input id="fb-name" data-field="name" value={data.name} maxLength={LIMITS.name} autoComplete="name"
                      onChange={(e) => set("name", e.target.value)} className={inputCls(!!errors.name)} placeholder="Your name"
                      aria-invalid={!!errors.name} aria-describedby={errors.name ? "fb-name-err" : undefined} />
                  </Field>
                  <Field label="Email" optional error={errors.email} htmlFor="fb-email">
                    <input id="fb-email" data-field="email" type="email" inputMode="email" value={data.email} maxLength={LIMITS.email} autoComplete="email"
                      onChange={(e) => set("email", e.target.value)} className={inputCls(!!errors.email)} placeholder="you@example.com"
                      aria-invalid={!!errors.email} aria-describedby={errors.email ? "fb-email-err" : undefined} />
                  </Field>
                </div>

                <fieldset>
                  <legend className="mb-2.5 text-sm font-medium">Category</legend>
                  <div className="flex flex-wrap gap-2" role="radiogroup" aria-invalid={!!errors.category} aria-describedby={errors.category ? "fb-category-err" : undefined}>
                    {FEEDBACK_CATEGORIES.map((c, i) => {
                      const on = data.category === c.value;
                      return (
                        <label key={c.value} className={`relative cursor-pointer rounded-full border px-4 py-2.5 text-sm transition-all has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-teal ${
                          on ? "border-amber/50 bg-amber/15 text-amber" : "border-line bg-white/[0.02] text-mute hover:border-line-strong hover:text-ink"
                        }`}>
                          <input type="radio" name="category" value={c.value} checked={on} onChange={() => set("category", c.value)}
                            className="sr-only" data-field={i === 0 ? "category" : undefined} />
                          {c.label}
                        </label>
                      );
                    })}
                  </div>
                  {errors.category && <ErrorText id="fb-category-err">{errors.category}</ErrorText>}
                </fieldset>

                <Field label="Message" error={errors.message} htmlFor="fb-message"
                  hint={<span className={remaining < 0 ? "text-danger" : remaining < 150 ? "text-amber" : ""}>{data.message.length}/{LIMITS.messageMax}</span>}>
                  <textarea id="fb-message" data-field="message" rows={6} value={data.message}
                    onChange={(e) => set("message", e.target.value)} className={`${inputCls(!!errors.message)} resize-y`}
                    placeholder="What's on your mind?" aria-invalid={!!errors.message}
                    aria-describedby={errors.message ? "fb-message-err" : undefined} />
                </Field>

                <fieldset>
                  <legend className="mb-2.5 text-sm font-medium">Rating <span className="font-normal text-mute">(optional)</span></legend>
                  <div className="flex items-center gap-1">
                    {[1, 2, 3, 4, 5].map((n) => {
                      const on = (data.rating ?? 0) >= n;
                      return (
                        <label key={n} className="cursor-pointer rounded-lg p-1.5 has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-teal">
                          <input type="radio" name="rating" value={n} checked={data.rating === n} onChange={() => set("rating", n)} className="sr-only" />
                          <Star className={`size-7 transition-all duration-200 ${on ? "scale-110 fill-amber text-amber" : "text-mute/50 hover:text-mute"}`} aria-hidden />
                          <span className="sr-only">{n} star{n > 1 ? "s" : ""}</span>
                        </label>
                      );
                    })}
                    {data.rating !== null && (
                      <button type="button" onClick={() => set("rating", null)} className="ml-2 inline-flex items-center gap-1 rounded-full px-2 py-1 text-xs text-mute hover:text-ink">
                        <X className="size-3" aria-hidden />Clear
                      </button>
                    )}
                  </div>
                </fieldset>

                <AnimatePresence>
                  {status === "error" && serverMsg && (
                    <motion.p role="alert" initial={{ opacity: 0, y: -6 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0 }}
                      className="flex items-start gap-2 rounded-2xl border border-danger/30 bg-danger/10 p-4 text-sm text-ink">
                      <AlertCircle className="mt-0.5 size-4 shrink-0 text-danger" aria-hidden />{serverMsg}
                    </motion.p>
                  )}
                </AnimatePresence>

                <button
                  type="submit"
                  disabled={status === "submitting" || !isSupabaseConfigured}
                  className="group inline-flex min-h-13 w-full items-center justify-center gap-2.5 rounded-full bg-amber px-6 py-3.5 font-display font-semibold text-[#1a1206] shadow-[0_10px_40px_-12px_rgba(233,175,69,.7)] transition-all hover:shadow-[0_14px_50px_-10px_rgba(233,175,69,.9)] disabled:cursor-not-allowed disabled:opacity-50 sm:w-auto"
                >
                  {status === "submitting" ? (
                    <><Loader2 className="size-5 animate-spin" aria-hidden />Sending…</>
                  ) : (
                    <><Send className="size-[18px] transition-transform group-hover:translate-x-0.5 group-hover:-translate-y-0.5" aria-hidden />Send feedback</>
                  )}
                </button>
                <p className="sr-only" aria-live="polite">{status === "submitting" ? "Sending feedback" : ""}</p>
              </motion.form>
            )}
          </AnimatePresence>
        </Reveal>
      </div>
    </section>
  );
}

function inputCls(err: boolean) {
  return `w-full rounded-2xl border bg-black/30 px-4 py-3.5 text-base text-ink placeholder:text-mute/50 transition-[border,box-shadow] outline-none focus:shadow-[0_0_0_4px_rgba(38,184,169,.12)] ${
    err ? "border-danger/60 focus:border-danger" : "border-line focus:border-teal/60"
  }`;
}

function Field({ label, optional, error, htmlFor, hint, children }: { label: string; optional?: boolean; error?: string; htmlFor: string; hint?: React.ReactNode; children: React.ReactNode }) {
  return (
    <div>
      <div className="mb-2 flex items-baseline justify-between">
        <label htmlFor={htmlFor} className="text-sm font-medium">
          {label} {optional && <span className="font-normal text-mute">(optional)</span>}
        </label>
        {hint && <span className="text-xs text-mute tabular-nums">{hint}</span>}
      </div>
      {children}
      {error && <ErrorText id={`${htmlFor}-err`}>{error}</ErrorText>}
    </div>
  );
}

function ErrorText({ id, children }: { id: string; children: React.ReactNode }) {
  return (
    <p id={id} className="mt-2 flex items-center gap-1.5 text-sm text-danger">
      <AlertCircle className="size-3.5" aria-hidden />{children}
    </p>
  );
}
