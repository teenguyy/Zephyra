import { getSupabase } from "./supabase";
import { integrations } from "@/config/integrations";

export const FEEDBACK_CATEGORIES = [
  { value: "general", label: "General Feedback" },
  { value: "bug", label: "Bug Report" },
  { value: "feature", label: "Feature Request" },
  { value: "ux", label: "User Experience" },
  { value: "suggestion", label: "Suggestions" },
] as const;

export type FeedbackCategory = (typeof FEEDBACK_CATEGORIES)[number]["value"];

/** Must match the CHECK constraints in supabase/zephyra-database.sql. */
export const LIMITS = {
  name: 80,
  email: 254,
  messageMin: 10,
  messageMax: 2000,
} as const;

export type FeedbackInput = {
  name: string;
  email: string;
  category: FeedbackCategory | "";
  message: string;
  rating: number | null;
};

export type FeedbackErrors = Partial<Record<keyof FeedbackInput, string>>;

const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

export function validateFeedback(input: FeedbackInput): FeedbackErrors {
  const errors: FeedbackErrors = {};
  const name = input.name.trim();
  const email = input.email.trim();
  const message = input.message.trim();

  if (name.length > LIMITS.name) errors.name = `Keep it under ${LIMITS.name} characters.`;
  if (email && (email.length > LIMITS.email || !EMAIL_RE.test(email)))
    errors.email = "Enter a valid email, or leave it empty.";
  if (!FEEDBACK_CATEGORIES.some((c) => c.value === input.category))
    errors.category = "Choose a category.";
  if (message.length < LIMITS.messageMin)
    errors.message = `Tell us a little more (at least ${LIMITS.messageMin} characters).`;
  else if (message.length > LIMITS.messageMax)
    errors.message = `Keep it under ${LIMITS.messageMax} characters.`;
  if (input.rating !== null && !(input.rating >= 1 && input.rating <= 5))
    errors.rating = "Rating must be 1 to 5.";
  return errors;
}

export type SubmitResult =
  | { ok: true }
  | { ok: false; reason: "not_configured" | "rate_limited" | "duplicate" | "invalid" | "network" | "unknown"; message: string };

export async function submitFeedback(input: FeedbackInput): Promise<SubmitResult> {
  const supabase = getSupabase();
  if (!supabase) {
    return {
      ok: false,
      reason: "not_configured",
      message: "Feedback isn't connected yet. Please try again later.",
    };
  }

  try {
    // No .select(): the public role can insert but never read feedback back.
    const { error } = await supabase.from(integrations.supabase.feedbackTable).insert({
      name: input.name.trim() || null,
      email: input.email.trim() || null,
      category: input.category,
      message: input.message.trim(),
      rating: input.rating,
    });

    if (!error) return { ok: true };

    const text = `${error.message} ${error.hint ?? ""}`;
    if (text.includes("rate_limited"))
      return { ok: false, reason: "rate_limited", message: error.hint || "Too many submissions. Try again in a few minutes." };
    if (text.includes("duplicate_feedback"))
      return { ok: false, reason: "duplicate", message: "We've already received this feedback. Thank you!" };
    if (error.code === "23514" || error.code === "22P02")
      return { ok: false, reason: "invalid", message: "Something in the form isn't valid. Please check and try again." };
    return { ok: false, reason: "unknown", message: "We couldn't save your feedback. Please try again." };
  } catch {
    return { ok: false, reason: "network", message: "Network error. Check your connection and try again." };
  }
}
