import { SmoothScroll } from "@/components/ui/SmoothScroll";
import { Nav } from "@/components/sections/Nav";
import { Hero } from "@/components/sections/Hero";
import { About } from "@/components/sections/About";
import { Summary } from "@/components/sections/Summary";
import { Features } from "@/components/sections/Features";
import { HowItWorks } from "@/components/sections/HowItWorks";
import { AppPreview } from "@/components/sections/AppPreview";
import { Download } from "@/components/sections/Download";
import { Versions } from "@/components/sections/Versions";
import { Faq } from "@/components/sections/Faq";
import { Feedback } from "@/components/sections/Feedback";
import { Footer } from "@/components/sections/Footer";
import { faq } from "@/config/faq";
import { site } from "@/config/site";

export default function Home() {
  const jsonLd = {
    "@context": "https://schema.org",
    "@graph": [
      { "@type": "WebSite", name: site.name, url: site.url, description: site.description },
      {
        "@type": "FAQPage",
        mainEntity: faq.map((f) => ({ "@type": "Question", name: f.q, acceptedAnswer: { "@type": "Answer", text: f.a } })),
      },
    ],
  };

  return (
    <>
      <a href="#main" className="sr-only z-[100] rounded-full bg-amber px-4 py-2 text-[#1a1206] focus:not-sr-only focus:fixed focus:top-4 focus:left-4">
        Skip to content
      </a>
      <SmoothScroll />
      <Nav />
      <main id="main">
        <Hero />
        <About />
        <Summary />
        <Features />
        <HowItWorks />
        <AppPreview />
        <Download />
        <Versions />
        <Faq />
        <Feedback />
      </main>
      <Footer />
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, "\\u003c") }} />
    </>
  );
}
