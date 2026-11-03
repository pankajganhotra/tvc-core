// Real pictures and footage of our own apps (exported from store and Instagram assets into public/studio).

export type Media = { kind: "image" | "video"; src: string; poster?: string; alt: string };
export type Screen = { src: string; alt: string; caption: string };

/** The one picture or clip that stands for each app, where we have one. */
export const appMedia: Record<string, Media> = {
  "kafila-run": {
    kind: "video",
    src: "/studio/kr-reel.mp4",
    poster: "/studio/kr-reel.jpg",
    alt: "Kafila Run gameplay: the march swipes between lanes and hops a barricade",
  },
  brickblocker: { kind: "image", src: "/studio/bb-play.jpg", alt: "Brick Blocker gameplay: glossy bricks, the ball and the paddle" },
};

/** Gameplay screens per app. */
export const appScreens: Record<string, Screen[]> = {
  "kafila-run": [
    { src: "/studio/kr-hop.jpg", alt: "Kafila Run: the leader hops a striped barricade while the march follows", caption: "Hopping a barricade" },
    { src: "/studio/kr-barricades.jpg", alt: "Kafila Run: the march walks up a three-lane street towards barricades", caption: "Three lanes" },
    { src: "/studio/kr-officer.jpg", alt: "Kafila Run: an officer with a shield blocks the march's lane", caption: "An officer ahead" },
  ],
  brickblocker: [
    { src: "/studio/bb-menu.jpg", alt: "Brick Blocker start screen with the play button over the brick wall", caption: "Start screen" },
    { src: "/studio/bb-play.jpg", alt: "Brick Blocker gameplay: rows of glossy bricks, the ball in flight and the paddle", caption: "A level in play" },
  ],
};
