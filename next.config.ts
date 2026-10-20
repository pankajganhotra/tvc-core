import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Registry JSON is read with fs; ship it with server functions for any on-demand render.
  outputFileTracingIncludes: { "/**": ["./apps/**/*", "./shared/**/*"] },
  async rewrites() {
    return [{ source: "/.well-known/assetlinks.json", destination: "/assetlinks" }];
  },
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
