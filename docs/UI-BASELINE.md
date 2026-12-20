# UI baseline for new web products

Template: `templates/web-app/` (Next 16, React 19, Tailwind 4, pnpm). CI job `web-template` scaffolds and builds it on every PR.

## What is included
| Piece | Where | Licence |
|---|---|---|
| shadcn/ui config (`components.json`, `cn()` in `src/lib/utils.ts`), `Button`, `Card` | `src/components/ui/` | MIT |
| Radix (`@radix-ui/react-slot`; other primitives arrive with `shadcn add`) | dependency | MIT |
| lucide-react icons | dependency | ISC |
| `motion` (Framer Motion) | dependency | MIT |
| `Marquee`, `BlurFade`, `GradientText` motion blocks (adapted from Magic UI free components) | `src/components/motion/` | MIT |

Why: shadcn gives owned, accessible functional UI; the motion blocks cover the usual hero polish without a heavy kit. The set is deliberately small. Add more with `pnpm dlx shadcn@latest add <name>`.

## Start a new product
1. `cp -r templates/web-app <new-repo>` and `git init`.
2. Edit the tokens in `src/app/globals.css` (`:root` and `.dark`) to the product's own palette. Change name/metadata.
3. `pnpm install && pnpm dev`. Replace `page.tsx`.
4. Run the sign-off checklist in the `tvc-ui-kits` skill (360 px, 200% text, dark mode, reduced motion) before shipping.

## Rules
- At most 2 motion effects per page; none on checkout, pay or form surfaces. All blocks honour `prefers-reduced-motion`.
- No Magic UI Pro / Aceternity Pro. Aceternity free components: usable, never redistributed as a kit; re-check their licence page before adding.
- **Do not share between products:** design tokens (colours, radius, fonts) and the `components/ui` copies. Each app keeps its own `globals.css` and owns its component code. Share only via the template, by copying.

## Agent skills
No separate shadcn skill exists in the skill library (searched). The company skill **`tvc-ui-kits`** (Paperclip company skills; also `~/.claude/skills/tvc-ui-kits`) covers shadcn, Magic UI/Aceternity, licences and the sign-off gate; pair it with `frontend-design`. New-product agents get it by assignment of `tvc-ui-kits`.
