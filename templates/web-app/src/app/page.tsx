import { ArrowRight } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { BlurFade } from "@/components/motion/blur-fade";
import { Marquee } from "@/components/motion/marquee";
import { GradientText } from "@/components/motion/gradient-text";

export default function Home() {
  return (
    <main className="mx-auto max-w-3xl space-y-8 p-6">
      <BlurFade>
        <h1 className="text-4xl font-semibold"><GradientText>New TVC product</GradientText></h1>
        <p className="mt-2 text-muted-foreground">Replace this page. Keep at most 2 motion effects per page.</p>
      </BlurFade>
      <Card className="p-6">
        <Button>Get started <ArrowRight className="size-4" /></Button>
      </Card>
      <Marquee>
        {["Fast", "Simple", "Private"].map((t) => <span key={t} className="px-4 text-muted-foreground">{t}</span>)}
      </Marquee>
    </main>
  );
}
