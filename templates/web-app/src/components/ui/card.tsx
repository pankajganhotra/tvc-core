import * as React from "react";
import { cn } from "@/lib/utils";

// shadcn/ui card (MIT).
export function Card({ className, ...props }: React.ComponentProps<"div">) {
  return <div className={cn("rounded-lg border bg-card text-card-foreground shadow-sm", className)} {...props} />;
}
